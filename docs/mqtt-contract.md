# Contrat MQTT SensorHub

Gabarit : `sensorhub/<id>/<type>` (ex : `sensorhub/thermo-01/telemetry`).

Le lieu est dans le payload, l'id seulement dans le topic. Toutes les mesures : `sensorhub/+/telemetry`.

| Topic | Sens | QoS | Retenu | Exemple de payload |
|---|---|---|---|---|
| `sensorhub/<id>/telemetry` | objet → app | 0 | non | `{"v":1,"ts":"2026-12-09T14:05:00Z","temperature":21.5,"humidity":48,"location":"serre nord"}` |
| `sensorhub/<id>/status` | objet → app | 1 | oui | `online` / `offline` |
| `sensorhub/<id>/cmd` | app → objet | 1 | non | `{"v":1,"ts":"2026-12-09T14:10:00Z","cmd_id":"c-07","period":10}` |
| `sensorhub/<id>/ack` | objet → app | 1 | non | `{"v":1,"ts":"2026-12-09T14:10:01Z","cmd_id":"c-07","period":10}` |

`ts` en ISO 8601 UTC, température en °C, humidité en %, `period` en secondes.

## Justifications

- telemetry : une mesure toutes les 5 s, si une se perd la suivante arrive vite, donc QoS 0 et pas retenu.
- status : retenu pour que l'app ait l'état (et la liste) des capteurs dès qu'elle s'abonne ; `offline` vient du testament, d'où le texte simple.
- cmd : QoS 1 pour ne pas perdre la commande, « régler à N » supporte les doublons ; pas retenu pour ne pas rejouer une vieille commande.
- ack : QoS 1 pour que l'app sache que la commande est appliquée, pas retenu car c'est un événement.

## Vérification

```bash
# statut retenu
mq mosquitto_pub -t sensorhub/thermo-01/status -m online -q 1 -r
mq mosquitto_sub -t 'sensorhub/+/status' -v

# testament
mq mosquitto_pub -i thermo-01 -t sensorhub/thermo-01/telemetry -l \
  --will-topic sensorhub/thermo-01/status --will-payload offline --will-qos 1 --will-retain
mq pkill -9 mosquitto_pub   # dans un autre terminal -> l'abonné affiche offline
```
