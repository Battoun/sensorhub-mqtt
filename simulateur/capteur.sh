#!/usr/bin/env bash
# Simule un capteur SensorHub : ./capteur.sh thermo-01

mq_pub() { docker exec -i mosquitto mosquitto_pub "$@"; }

id=$1
if [ -z "$id" ]; then
  echo "usage : $0 <id-capteur>" >&2
  exit 1
fi

# periode de mesure en secondes, modifiable par une commande (palier D)
etat=$(mktemp)
echo 5 > "$etat"

# a l'arret : on coupe aussi l'ecoute des commandes
trap 'docker exec mosquitto pkill -f "$id-cmd" 2>/dev/null; rm -f "$etat"' EXIT

# ecoute des commandes, sur une autre connexion (autre identifiant client)
docker exec -i mosquitto mosquitto_sub -i "$id-cmd" -t "sensorhub/$id/cmd" -q 1 |
while read -r cmd; do
  period=$(echo "$cmd" | jq -e '.period | numbers | select(. > 0)' 2>/dev/null) || {
    echo "[$id] commande invalide ignoree : $cmd" >&2
    continue
  }
  cmd_id=$(echo "$cmd" | jq -r '.cmd_id // ""')
  echo "$period" > "$etat"   # "regler a N" : la meme commande deux fois donne le meme etat
  ack="{\"v\":1,\"ts\":\"$(date -u +%FT%TZ)\",\"cmd_id\":\"$cmd_id\",\"period\":$period}"
  mq_pub -t "sensorhub/$id/ack" -m "$ack" -q 1 < /dev/null
  echo "[$id] commande appliquee : period=$period" >&2
done &

# statut online, retenu
mq_pub -t "sensorhub/$id/status" -m online -q 1 -r

# une seule connexion : chaque ligne de la boucle est publiee par le meme mosquitto_pub (-l)
while true; do
  ts=$(date -u +%FT%TZ)
  temp="$((18 + RANDOM % 8)).$((RANDOM % 10))"
  hum=$((40 + RANDOM % 20))
  echo "{\"v\":1,\"ts\":\"$ts\",\"temperature\":$temp,\"humidity\":$hum,\"location\":\"serre\"}"
  sleep "$(cat "$etat")"
done | mq_pub -i "$id" -t "sensorhub/$id/telemetry" -l \
  --will-topic "sensorhub/$id/status" --will-payload offline --will-qos 1 --will-retain
