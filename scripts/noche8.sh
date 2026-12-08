#!/bin/bash
# noche8.sh - cola 8 (ultima noche): curva de compromiso del gradiente, independencia de malla y de dt,
# sensibilidad del modelo electroquimico, balance de masa, comparacion con el BaseCase original y figuras.
# ESP 3.22 mm, MEDIA 0.94, U 0.25. DRY=1 solo lista los casos; NOSIM=1 salta las simulaciones.
cd "$(dirname "$0")" || exit 1
L=noche8_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
rotos(){ local d; for d in $(find . -maxdepth 3 -path "./*/system/controlDict" -size 0 -not -path "./FALLO_*" -not -path "./PARCIAL_*" 2>/dev/null | sed 's|/system/controlDict$||'); do f "caso roto $d -> PARCIAL_"; mv "$d" "PARCIAL_$(basename "$d")_$(date +%H%M%S)"; done; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio.sh|estudio7.sh|noche[2-7].sh" > /dev/null; do sleep 60; done
fi
G="TEND=80 WI1=0.1 ESP=3.22 MEDIA=0.94"
B=e3.22_m0.94_
em(){ awk -v n="$1" 'BEGIN{printf "%.4f", 0.98-(0.98-0.94)*(n+1)}'; }
x(){ espacio; rotos; env $G EXTRA="$1" ./estudio7.sh extra >> "$L" 2>&1; }
sims(){
  f "1/8 malla x2 en x, uniforme (nx 258)";        x "${B}nx258_uni:malla:uniform:0.94:0.94:1.0:258:1:0.25"
  f "2/8 compromiso: alta->baja n=2";              x "${B}t_mejor_n2:compromiso:linear:0.98:$(em 2):2:129:1:0.25"
  f "3/8 compromiso: alta->baja n=5";              x "${B}t_mejor_n5:compromiso:linear:0.98:$(em 5):5:129:1:0.25"
  f "4/8 dt etapa 2 = 5e-3, uniforme";             x "${B}dt5e-3_uni:dt:uniform:0.94:0.94:1.0:129:1:0.25:5e-3"
  f "5/8 compromiso: alta->baja n=1";              x "${B}t_mejor_n1:compromiso:linear:0.98:$(em 1):1:129:1:0.25"
  f "6/8 compromiso: alta->baja n=8";              x "${B}t_mejor_n8:compromiso:linear:0.98:$(em 8):8:129:1:0.25"
  f "7/8 malla x2 en x, gradiente n=11 (nx 258)";  x "${B}nx258_mejor_n11:malla:linear:0.98:$(em 11):11:258:1:0.25"
  f "8/8 malla y,z x2, uniforme (fz 2)";           x "${B}f2_uni:malla:uniform:0.94:0.94:1.0:129:2:0.25"
  grep -h "hex" ${B}f2_uni/system/blockMeshDict >> "$L" 2>/dev/null
}
[ -n "$NOSIM" ] || sims
[ -n "$DRY" ] && { f "DRY terminado (no se simulo ni se postproceso)"; exit 0; }
f "resumen CFD"; ./estudio7.sh resumen >> "$L" 2>&1
f "perfiles c(x)"; [ -x ~/extraer_todos.sh ] && ~/extraer_todos.sh >> "$L" 2>&1
f "modelo electroquimico (todos los casos)"; python3 ~/modelo_electro.py > electro_noche8.txt 2>&1
f "sensibilidad del modelo electroquimico (casos t_* de 3.22 mm)"
for v in 0.1 1 10; do CB_MIN=$v OUT_CSV=electro_sens_cbmin_$v.csv python3 ~/modelo_electro.py "${B}t_*" > /dev/null 2>&1; done
for v in 250 500 1000; do SIG_S=$v OUT_CSV=electro_sens_sigs_$v.csv python3 ~/modelo_electro.py "${B}t_*" > /dev/null 2>&1; done
for v in 6.8e-8 6.8e-7 6.8e-6; do KPOS=$v OUT_CSV=electro_sens_kpos_$v.csv python3 ~/modelo_electro.py "${B}t_*" > /dev/null 2>&1; done
for fl in electro_sens_*.csv; do echo "== $fl"; cut -d, -f1,5,8,10,11,12 "$fl"; done > electro_sens_resumen.txt
f "balance de masa (casos de 3.22 mm)"; : > balance_noche8.txt
for c in ${B}*; do
  [ -f "$c/XA_vs_time.dat" ] || continue
  echo "== $c" >> balance_noche8.txt
  (cd "$c" && pvpython ~/balance_masa.py 2>&1 | grep -E "^t1|residuo|^X_A|Error|Traceback" | cut -c1-140) >> balance_noche8.txt
done
f "X_A del BaseCase original (XA_vs_time.dat del repositorio)"
awk '!/^#/ && $3!=0 {fi=$3; ti=$1} !/^#/ && $4!=0 {fo=$4; to=$1} END{printf "t_fluxIn=%s fluxIn=%s t_fluxOut=%s fluxOut=%s X_A=%.6f\n",ti,fi,to,fo,1-fo/fi}' BaseCase/XA_vs_time.dat > base_original_XA.txt 2>&1
cat base_original_XA.txt >> "$L"
f "copiando tablas a ~/rfb-openfoam/resultados"
RES=~/rfb-openfoam/resultados; mkdir -p "$RES"
cp -f estudio_resultados.csv electro_resultados.csv balance_noche8.txt base_original_XA.txt electro_sens_*.csv electro_sens_resumen.txt "$RES"/ 2>/dev/null
f "figuras"
for g in figuras figuras2 figuras3 figuras4 figuras5; do python3 ~/rfb-openfoam/scripts/$g.py >> "$L" 2>&1 || f "fallo $g.py"; done
f "FIN"
