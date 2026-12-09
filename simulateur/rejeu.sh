#!/usr/bin/env bash
# Simule une coupure reseau : 4 mesures gardees en memoire 20 s, puis envoyees d'un coup
# ./rejeu.sh thermo-04

id=$1
if [ -z "$id" ]; then
  echo "usage : $0 <id-capteur>" >&2
  exit 1
fi

mesures=()
for i in 1 2 3 4; do
  ts=$(date -u +%FT%TZ)
  temp="$((18 + RANDOM % 8)).$((RANDOM % 10))"
  hum=$((40 + RANDOM % 20))
  mesures+=("{\"v\":1,\"ts\":\"$ts\",\"temperature\":$temp,\"humidity\":$hum,\"location\":\"serre\"}")
  echo "[$id] reseau coupe, mesure $i gardee ($ts)"
  sleep 5
done

echo "[$id] reseau revenu, envoi des ${#mesures[@]} mesures"
printf '%s\n' "${mesures[@]}" | docker exec -i mosquitto mosquitto_pub -i "$id" -t "sensorhub/$id/telemetry" -l
