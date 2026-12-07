#!/bin/bash
# noche4.sh - cola 4: sentido Gao (denso en colector, poroso en membrana) con media 0.55 y 0.60 en 4/3/5 mm + validacion de dt a U=1.0 (1 mm)
cd "$(dirname "$0")" || exit 1
L=noche4_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
rotos(){ local d; for d in $(find . -maxdepth 3 -path "./*/system/controlDict" -size 0 -not -path "./FALLO_*" -not -path "./PARCIAL_*" 2>/dev/null | sed 's|/system/controlDict$||'); do f "caso roto $d -> PARCIAL_"; mv "$d" "PARCIAL_$(basename "$d")_$(date +%H%M%S)"; done; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio.sh|noche[23].sh" > /dev/null; do sleep 60; done
fi
G="TEND=80 WI1=0.1"
f "1/7 4 mm, Gao media 0.55";  espacio; rotos; env $G ESP=4 MEDIA=0.55 PERF=gao ./estudio.sh espesor >> "$L" 2>&1
f "2/7 4 mm, Gao media 0.60";  espacio; rotos; env $G ESP=4 MEDIA=0.60 PERF=gao ./estudio.sh espesor >> "$L" 2>&1
f "3/7 validacion dt, 1 mm, U=1.0"
if grep -q "^q1.0_mejor," estudio_resultados.csv 2>/dev/null && [ -f mejor_perfil.txt ]; then espacio; rotos; VAL_U=1.0 ./estudio.sh valida >> "$L" 2>&1
else f "omitida: falta el caso de referencia q1.0_mejor en estudio_resultados.csv"; fi
f "4/7 3 mm, Gao media 0.55";  espacio; rotos; env $G ESP=3 MEDIA=0.55 PERF=gao ./estudio.sh espesor >> "$L" 2>&1
f "5/7 3 mm, Gao media 0.60";  espacio; rotos; env $G ESP=3 MEDIA=0.60 PERF=gao ./estudio.sh espesor >> "$L" 2>&1
f "6/7 5 mm, Gao media 0.55";  espacio; rotos; env $G ESP=5 MEDIA=0.55 PERF=gao ./estudio.sh espesor >> "$L" 2>&1
f "7/7 5 mm, Gao media 0.60";  espacio; rotos; env $G ESP=5 MEDIA=0.60 PERF=gao ./estudio.sh espesor >> "$L" 2>&1
f "resumen final"; ./estudio.sh resumen >> "$L" 2>&1
f "FIN"
