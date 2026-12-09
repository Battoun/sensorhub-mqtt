#!/usr/bin/env bash
# Ecoute toutes les mesures et affiche une alerte au-dessus du seuil : ./superviseur.sh 24

seuil=$1
if [ -z "$seuil" ]; then
  echo "usage : $0 <seuil-temperature>" >&2
  exit 1
fi

# sans -t, Ctrl+C ne coupe pas l'abonne dans le conteneur : on le fait a la sortie
client="superviseur-$$"
trap 'docker exec mosquitto pkill -f "$client" 2>/dev/null' EXIT

# pas de -t avec docker exec : sinon \r en fin de ligne
docker exec -i mosquitto mosquitto_sub -i "$client" -t 'sensorhub/+/telemetry' -F '%t %p' |
while read -r topic payload; do
  id=$(echo "$topic" | cut -d/ -f2)

  # payload conforme au contrat : JSON avec une temperature numerique
  temp=$(echo "$payload" | jq -e '.temperature | numbers' 2>/dev/null) || {
    echo "[$id] message invalide ignore : $payload"
    continue
  }

  ts=$(echo "$payload" | jq -r '.ts // "?"')

  if echo "$temp $seuil" | awk '{ exit !($1 > $2) }'; then
    echo "ALERTE [$id] $ts $temp °C > $seuil °C"
  else
    echo "[$id] $ts $temp °C"
  fi
done
