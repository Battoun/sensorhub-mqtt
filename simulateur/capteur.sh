#!/usr/bin/env bash
# Simule un capteur SensorHub : ./capteur.sh thermo-01

mq_pub() { docker exec -i mosquitto mosquitto_pub "$@"; }

id=$1
if [ -z "$id" ]; then
  echo "usage : $0 <id-capteur>" >&2
  exit 1
fi

# statut online, retenu
mq_pub -t "sensorhub/$id/status" -m online -q 1 -r

# une seule connexion : chaque ligne de la boucle est publiee par le meme mosquitto_pub (-l)
while true; do
  ts=$(date -u +%FT%TZ)
  temp="$((18 + RANDOM % 8)).$((RANDOM % 10))"
  hum=$((40 + RANDOM % 20))
  echo "{\"v\":1,\"ts\":\"$ts\",\"temperature\":$temp,\"humidity\":$hum,\"location\":\"serre\"}"
  sleep 5
done | mq_pub -i "$id" -t "sensorhub/$id/telemetry" -l \
  --will-topic "sensorhub/$id/status" --will-payload offline --will-qos 1 --will-retain
