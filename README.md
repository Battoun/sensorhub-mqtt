# SensorHub MQTT — Séance 07 (distanciel)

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

## Étape 2 — Le contrat de messages (07.B)

## Étape 3 — Fiabiliser la livraison (07.C)

## Étape 5 — Mini-flotte simulée
