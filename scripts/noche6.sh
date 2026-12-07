#!/bin/bash
# noche6.sh - cola 6: sentido Gao con media 0.70 (n=1.4) y 0.75 (n=0.9) en 4/3/5 mm
cd "$(dirname "$0")" || exit 1
L=noche6_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
rotos(){ local d; for d in $(find . -maxdepth 3 -path "./*/system/controlDict" -size 0 -not -path "./FALLO_*" -not -path "./PARCIAL_*" 2>/dev/null | sed 's|/system/controlDict$||'); do f "caso roto $d -> PARCIAL_"; mv "$d" "PARCIAL_$(basename "$d")_$(date +%H%M%S)"; done; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio.sh|noche[2-5].sh" > /dev/null; do sleep 60; done
fi
G="TEND=80 WI1=0.1 PERF=gao"
f "1/6 4 mm, Gao media 0.70";  espacio; rotos; env $G GAO_N=1.4 ESP=4 MEDIA=0.70 ./estudio.sh espesor >> "$L" 2>&1
f "2/6 4 mm, Gao media 0.75";  espacio; rotos; env $G GAO_N=0.9 ESP=4 MEDIA=0.75 ./estudio.sh espesor >> "$L" 2>&1
f "3/6 3 mm, Gao media 0.70";  espacio; rotos; env $G GAO_N=1.4 ESP=3 MEDIA=0.70 ./estudio.sh espesor >> "$L" 2>&1
f "4/6 3 mm, Gao media 0.75";  espacio; rotos; env $G GAO_N=0.9 ESP=3 MEDIA=0.75 ./estudio.sh espesor >> "$L" 2>&1
f "5/6 5 mm, Gao media 0.70";  espacio; rotos; env $G GAO_N=1.4 ESP=5 MEDIA=0.70 ./estudio.sh espesor >> "$L" 2>&1
f "6/6 5 mm, Gao media 0.75";  espacio; rotos; env $G GAO_N=0.9 ESP=5 MEDIA=0.75 ./estudio.sh espesor >> "$L" 2>&1
f "resumen CFD"; ./estudio.sh resumen >> "$L" 2>&1
f "perfiles c(x)"; [ -x ~/extraer_todos.sh ] && ~/extraer_todos.sh >> "$L" 2>&1
f "modelo electroquimico"; [ -f ~/modelo_electro.py ] && python3 ~/modelo_electro.py > electro_noche6.txt 2>&1
f "FIN"
