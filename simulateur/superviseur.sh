#!/usr/bin/env bash
# Ecoute toutes les mesures et affiche une alerte au-dessus du seuil : ./superviseur.sh 24

seuil=$1
if [ -z "$seuil" ]; then
  echo "usage : $0 <seuil-temperature>" >&2
  exit 1
fi

# pas de -t avec docker exec : sinon \r en fin de ligne
docker exec -i mosquitto mosquitto_sub -t 'sensorhub/+/telemetry' -F '%t %p' |
while read -r topic payload; do
  id=$(echo "$topic" | cut -d/ -f2)

  # payload conforme au contrat : JSON avec une temperature numerique
  temp=$(echo "$payload" | jq -e '.temperature | numbers' 2>/dev/null) || {
    echo "[$id] message invalide ignore : $payload"
    continue
  }

  if echo "$temp $seuil" | awk '{ exit !($1 > $2) }'; then
    echo "ALERTE [$id] $temp °C > $seuil °C"
  else
    echo "[$id] $temp °C"
  fi
done
