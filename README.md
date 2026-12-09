# SensorHub MQTT — Séance 07 

Organiser et fiabiliser les messages MQTT de SensorHub.

| Dossier | Contenu |
|---|---|
| [`docs/mqtt-contract.md`](docs/mqtt-contract.md) | Contrat MQTT : topics, sens, QoS, retenu, exemples de payload |
| [`simulateur/`](simulateur/) | Scripts shell : 3 capteurs et un superviseur |
| [`captures/`](captures/) | Preuves (captures d'écran) |

## Prérequis

Le broker Mosquitto de la séance 06 doit tourner (conteneur nommé `mosquitto`) :

```bash
cd ../sensorhub-broker
docker compose up -d
alias mq='DOCKER_CLI_HINTS=false docker exec -it mosquitto'
```

`jq` est utilisé par le superviseur (`jq --version`).

## Étape 1 — Concevoir les topics (07.A)

**1.** Le lieu d'un objet peut changer (on déplace le capteur), alors que son identifiant reste le même. Si le lieu était dans le topic, il faudrait changer le topic et tous les abonnements à chaque déplacement.

**2.** Le terminal 1 reçoit seulement les deux mesures (`serre/device-01/telemetry` et `serre/device-02/telemetry`). Le message `status` n'arrive pas car le filtre `serre/+/telemetry` impose `telemetry` en dernier niveau.

**3.** `cmd` sert à l'application pour envoyer des ordres à l'objet. Si l'objet publiait dessus, il recevrait ses propres messages et on ne saurait plus qui donne les ordres.

**4.** `+` remplace un seul niveau, `#` remplace tous les niveaux restants (et doit être à la fin). Exemples : `sensorhub/+/telemetry` pour les mesures de tous les capteurs, `sensorhub/thermo-01/#` pour tous les messages du capteur thermo-01.

## Étape 2 — Le contrat de messages (07.B)

**5.** Le champ s'appelle `t` au lieu de `temperature`, la valeur est une chaîne avec une virgule au lieu d'un nombre, et il manque `v` et `ts`. Le broker ne lit pas le contenu, c'est donc à l'application qui reçoit le message de le vérifier et de le rejeter.

**6.** Parce que la réception n'est pas le moment de la mesure : un message peut arriver en retard. Par exemple un capteur qui perd le Wi-Fi pendant 20 min garde ses 4 mesures et les envoie d'un coup au retour ; datées par l'application, elles auraient toutes la même heure.

**7.** `v` donne la version du format. On peut faire évoluer le payload (v2) sans casser les applications qui lisent encore la v1.

**8.** Binaire. Avec un réseau facturé à l'octet, passer d'environ 70 octets en JSON à environ 15 en binaire compte beaucoup, et la lisibilité n'a pas d'importance pour une mesure par heure.

## Étape 3 — Fiabiliser la livraison (07.C)

### 3.1 Message retenu

Avec `-r`, l'abonné qui arrive après reçoit tout de suite `serre/device-42/status online`. Sans `-r`, il ne reçoit rien : le message est perdu pour lui car personne n'était abonné au moment de la publication.

Preuve 1 :

![Preuve 1 - message retenu](captures/preuve1-retenu.png)

### 3.2 Testament

`online` apparaît à la connexion, `offline` apparaît juste après le `pkill -9`. Avec Ctrl+D rien ne s'affiche : la déconnexion est propre, donc le broker ne publie pas le testament.

Preuve 2 :

![Preuve 2 - testament](captures/preuve2-testament.png)

### 3.3 QoS

Avec `-q 1` des deux côtés : l'abonné reçoit `PUBLISH (d0, q1, ...)` et renvoie un `PUBACK`, le publieur reçoit aussi son `PUBACK`. Si l'abonné est lancé sans `-q 1`, la commande arrive en `q0` et l'abonné n'envoie plus de `PUBACK` (le publieur en reçoit quand même un du broker). La QoS est donc négociée séparément entre chaque client et le broker.

### Questions

**9.** En QoS 1, si l'accusé se perd, le message est renvoyé et peut arriver deux fois. « Régler à 20 °C » est tolérante : l'appliquer deux fois donne le même résultat, alors que « monter de 1 °C » deux fois ferait +2 °C.

**10.** Le statut est un état : une application qui démarre doit savoir tout de suite si l'objet est en ligne. Les mesures sont un flux qui se renouvelle toutes les quelques secondes, donc garder la dernière n'apporte pas grand-chose (et elle peut être vieille).

**11.** Non, le testament n'est envoyé que si la connexion est coupée brutalement. Pour une déconnexion propre, l'objet doit publier lui-même `offline` (en retenu) avant de se déconnecter.

**12.** Quand les mesures sont fréquentes et qu'une perte ne gêne pas, par exemple une température toutes les 5 s affichée sur un écran : si une mesure se perd, la suivante arrive juste après.

## Étape 4 — Contrat de SensorHub

Le contrat est dans [`docs/mqtt-contract.md`](docs/mqtt-contract.md).

## Étape 5 — Mini-flotte simulée

### Palier A — Trois capteurs

Lancer les 3 capteurs (un par terminal, ou en arrière-plan) :

```bash
./simulateur/capteur.sh thermo-01
./simulateur/capteur.sh thermo-02
./simulateur/capteur.sh thermo-03
```

Voir les mesures :

```bash
mq mosquitto_sub -t 'sensorhub/+/telemetry' -v
```

La boucle `while` ne lance pas `mosquitto_pub` à chaque mesure : elle écrit ses lignes dans un tuyau vers un seul `mosquitto_pub -l`, qui garde donc la même connexion (et le même testament) tant que le capteur tourne.

Preuve 3 :

![Preuve 3 - mesures des 3 capteurs](captures/preuve3-telemetry.png)

### Palier B — Détecter les pannes

Abonné sur les statuts (les 3 statuts s'affichent dès le démarrage car ils sont retenus) :

```bash
mq mosquitto_sub -t 'sensorhub/+/status' -v
```

Couper thermo-02 sans prévenir :

```bash
docker exec mosquitto pkill -9 -f thermo-02
```

L'abonné affiche `sensorhub/thermo-02/status offline`, puis `online` quand on relance `./simulateur/capteur.sh thermo-02`.

Avec Ctrl+C, `offline` n'apparaît pas : Ctrl+C ferme le tuyau, `mosquitto_pub` reçoit la fin de l'entrée et se déconnecte proprement, donc le broker n'envoie pas le testament (et le statut retenu reste `online` alors que le capteur est arrêté).

Preuve 4 :

![Preuve 4 - offline, online, puis Ctrl+C](captures/preuve4-pannes.png)

### Palier C — Alerte et message invalide

Lancer le superviseur avec un seuil en °C (les capteurs tournent à côté) :

```bash
./simulateur/superviseur.sh 23
```

Il lit chaque mesure avec `jq` et affiche `ALERTE` si la température dépasse le seuil (comparaison avec `awk` car bash ne compare pas les décimaux). Si le payload n'est pas du JSON ou n'a pas de `temperature` numérique, `jq` échoue et le message est ignoré avec `|| continue`.

Test du message invalide :

```bash
mq mosquitto_pub -t sensorhub/thermo-01/telemetry -m '{"t":"21,5"}'
```

Sortie obtenue :

![Superviseur - alerte et message invalide](captures/palier-c-superviseur.png)

Le réseau est une entrée non fiable : le broker accepte n'importe quel payload, et n'importe quel client peut publier sur nos topics (capteur bugué, mauvaise version, test à la main). L'application doit donc vérifier chaque message reçu et ne pas planter sur un message mal formé.

### Palier D (bonus) — Commande et accusé

`capteur.sh` écoute aussi `sensorhub/<id>/cmd` en QoS 1, sur une deuxième connexion avec l'identifiant `<id>-cmd` (deux connexions avec le même identifiant s'éjectent). Une commande règle la période de mesure, et le capteur répond sur `ack`.

```bash
# Terminal 1
mq mosquitto_sub -t 'sensorhub/thermo-01/#' -v
# Terminal 2 : envoyer deux fois la même commande
mq mosquitto_pub -t sensorhub/thermo-01/cmd -q 1 -m '{"v":1,"ts":"2026-12-09T15:00:00Z","cmd_id":"c-02","period":2}'
```

Chaque commande reçoit un `ack` et les mesures passent à une toutes les 2 s. La recevoir deux fois ne change rien puisque c'est « régler à 2 s » et pas « diminuer de 3 s ».

![Palier D - commande et ack](captures/palier-d-cmd-ack.png)

### Palier E (bonus) — Mesures rejouées

`simulateur/rejeu.sh` simule une coupure réseau : il garde 4 mesures (une toutes les 5 s) pendant 20 s, puis les envoie d'un coup.

```bash
# Terminal 1
./simulateur/superviseur.sh 30
# Terminal 2
./simulateur/rejeu.sh thermo-04
```

Le superviseur reçoit les 4 mesures en même temps, mais chacune garde son `ts` d'origine (5 s d'écart). Si l'application datait les mesures à la réception, elles auraient toutes la même heure.

![Palier E - mesures rejouées](captures/palier-e-rejeu.png)

## Étape 6

Paliers réalisés : A, B, C, et les bonus D et E.
