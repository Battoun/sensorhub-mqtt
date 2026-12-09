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

## Étape 5 — Mini-flotte simulée
