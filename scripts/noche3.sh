#!/bin/bash
# noche3.sh - cola 3: lo que falta de 3/4/5 mm (caudal en 4 mm, porosidad media en 3 y 5 mm, media 0.50)
cd "$(dirname "$0")" || exit 1
L=noche3_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio.sh|noche2.sh" > /dev/null; do sleep 60; done
fi
export TEND=80 WI1=0.1
f "1/9 4 mm, media 0.50 (solo uniforme)";  espacio; ESP=4 MEDIA=0.50 EPSC_LIST=0.5 N_LIST=1 ./estudio.sh perfiles >> "$L" 2>&1
f "2/9 4 mm, U=1.0 (uniforme + mejor)";    espacio; ESP=4 U0=1.0 PERF="uni mejor" ./estudio.sh espesor >> "$L" 2>&1
f "3/9 4 mm, U=0.5 (uniforme + mejor)";    espacio; ESP=4 U0=0.5 PERF="uni mejor" ./estudio.sh espesor >> "$L" 2>&1
f "4/9 3 mm, media 0.55";                  espacio; ESP=3 MEDIA=0.55 EPSC_LIST=0.98 N_LIST=0.1 ./estudio.sh perfiles >> "$L" 2>&1
f "5/9 3 mm, media 0.60";                  espacio; ESP=3 MEDIA=0.60 EPSC_LIST=0.98 N_LIST=0.2 ./estudio.sh perfiles >> "$L" 2>&1
f "6/9 3 mm, media 0.50 (solo uniforme)";  espacio; ESP=3 MEDIA=0.50 EPSC_LIST=0.5 N_LIST=1 ./estudio.sh perfiles >> "$L" 2>&1
f "7/9 5 mm, media 0.55";                  espacio; ESP=5 MEDIA=0.55 EPSC_LIST=0.98 N_LIST=0.1 ./estudio.sh perfiles >> "$L" 2>&1
f "8/9 5 mm, media 0.60";                  espacio; ESP=5 MEDIA=0.60 EPSC_LIST=0.98 N_LIST=0.2 ./estudio.sh perfiles >> "$L" 2>&1
f "9/9 5 mm, media 0.50 (solo uniforme)";  espacio; ESP=5 MEDIA=0.50 EPSC_LIST=0.5 N_LIST=1 ./estudio.sh perfiles >> "$L" 2>&1
f "resumen final"; ./estudio.sh resumen >> "$L" 2>&1
f "FIN"
