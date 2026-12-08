#!/bin/bash
# noche7.sh - cola 7: caso base (eps 0.94) y gradientes con media 0.94 a 3.22 mm (espesor del BaseCase)
cd "$(dirname "$0")" || exit 1
L=noche7_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
rotos(){ local d; for d in $(find . -maxdepth 3 -path "./*/system/controlDict" -size 0 -not -path "./FALLO_*" -not -path "./PARCIAL_*" 2>/dev/null | sed 's|/system/controlDict$||'); do f "caso roto $d -> PARCIAL_"; mv "$d" "PARCIAL_$(basename "$d")_$(date +%H%M%S)"; done; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio.sh|estudio7.sh|noche[2-6].sh" > /dev/null; do sleep 60; done
fi
G="TEND=80 WI1=0.1 ESP=3.22 MEDIA=0.94"
f "1/4 base: uniforme eps 0.94";            espacio; rotos; env $G PERF=uni ./estudio7.sh espesor >> "$L" 2>&1
f "2/4 gradiente suave 0.98->0.922 n=0.45"; espacio; rotos; env $G PERF=mejor ./estudio7.sh espesor >> "$L" 2>&1
f "3/4 gradiente fuerte 0.98->0.50 n=11";   espacio; rotos; env $G PERF=mejor MEJOR_N=11 ./estudio7.sh espesor >> "$L" 2>&1
f "4/4 sentido Gao 0.50->0.98 n=0.09";      espacio; rotos; env $G PERF=gao GAO_N=0.09 ./estudio7.sh espesor >> "$L" 2>&1
f "resumen CFD"; ./estudio7.sh resumen >> "$L" 2>&1
f "perfiles c(x)"; [ -x ~/extraer_todos.sh ] && ~/extraer_todos.sh >> "$L" 2>&1
f "modelo electroquimico"; [ -f ~/modelo_electro.py ] && python3 ~/modelo_electro.py > electro_noche7.txt 2>&1
f "FIN"
