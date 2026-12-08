#!/bin/bash
# ==================================================================================================
# campana_verificacion_compromiso_3.22mm.sh   (nombre anterior: noche8.sh)
# Que hace   : campana 8: verificaciones y curva de compromiso a 3.22 mm, media 0.94, U=0.25: independencia de malla y de dt, barrido del exponente n del gradiente alta->baja (1, 2, 5, 8),
#              sensibilidad del modelo electroquimico (CB_MIN, SIG_S, KPOS), balance de masa, X_A del BaseCase original y regeneracion de figuras.
#              Casos simulados (8): malla x2 en x (uniforme y n=11), malla y,z x2 (uniforme), dt de etapa 2 = 5e-3 (uniforme), y n=1, 2, 5, 8.
#              NOSIM=1 salta las simulaciones y solo postprocesa. Copia las tablas a $RFB/resultados/ y llama a scripts/fig1..fig5 (fig6 se genera aparte).
# Uso        : copiar a cases/ con scripts/instalar_en_cases.sh y lanzar DESDE cases/:  nohup ./campana_verificacion_compromiso_3.22mm.sh > campana.out 2>&1 &
#              DRY=1 solo lista los casos (no simula). Los casos ya presentes en estudio_resultados.csv se omiten.
# Requiere   : estudio_perfiles_porosidad.sh y crear_caso_estudio.sh en cases/; OpenFOAM con brinkmanPisoFoam y soloSpeciesFoam compilados (solvers/).
# Salidas    : filas nuevas en cases/estudio_resultados.csv; registro campana_verificacion_compromiso_3.22mm_MMDD_HHMM.log; tablas balance_masa_3.22mm.txt, base_original_XA.txt, electro_sens_*.csv
# Funciones : f() escribe con hora en pantalla y en el log; espacio() detiene la cola si quedan menos de MINGB GB libres (15 por defecto);
#             rotos() mueve a PARCIAL_* los casos con controlDict vacio (corte de energia a mitad de escritura).
# Espera     : sin DRY, la cola espera a que terminen el motor y las campanas anteriores (pgrep) y luego sigue sola.
# Cambios respecto a la version original (noche*.sh): solo nombres de archivos y rutas; la logica de simulacion no se modifico.
# ==================================================================================================
cd "$(dirname "$0")" || exit 1
RFB=${RFB:-$HOME/rfb-openfoam}   # raiz del repositorio (de aqui se llaman scripts/ y se copian resultados/)
L=campana_verificacion_compromiso_3.22mm_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
rotos(){ local d; for d in $(find . -maxdepth 3 -path "./*/system/controlDict" -size 0 -not -path "./FALLO_*" -not -path "./PARCIAL_*" 2>/dev/null | sed 's|/system/controlDict$||'); do f "caso roto $d -> PARCIAL_"; mv "$d" "PARCIAL_$(basename "$d")_$(date +%H%M%S)"; done; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio_perfiles_porosidad.sh|campana_espesor_media_caudal.sh|campana_perfil_gao_media055_060.sh|campana_perfiles_media070_075.sh|campana_perfil_gao_media070_075.sh|campana_caso_base_vs_gradientes_3.22mm.sh" > /dev/null; do sleep 60; done
fi
G="TEND=80 WI1=0.1 ESP=3.22 MEDIA=0.94"
B=e3.22_m0.94_
em(){ awk -v n="$1" 'BEGIN{printf "%.4f", 0.98-(0.98-0.94)*(n+1)}'; }
x(){ espacio; rotos; env $G EXTRA="$1" ./estudio_perfiles_porosidad.sh extra >> "$L" 2>&1; }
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
f "resumen CFD"; ./estudio_perfiles_porosidad.sh resumen >> "$L" 2>&1
f "perfiles c(x)"; [ -x "$RFB/scripts/extraer_perfiles_todos_los_casos.sh" ] && "$RFB/scripts/extraer_perfiles_todos_los_casos.sh" >> "$L" 2>&1
f "modelo electroquimico (todos los casos)"; python3 "$RFB/scripts/modelo_electroquimico_1d.py" > electro_campana_verificacion_compromiso_3.22mm.txt 2>&1
f "sensibilidad del modelo electroquimico (casos t_* de 3.22 mm)"
for v in 0.1 1 10; do CB_MIN=$v OUT_CSV=electro_sens_cbmin_$v.csv python3 "$RFB/scripts/modelo_electroquimico_1d.py" "${B}t_*" > /dev/null 2>&1; done
for v in 250 500 1000; do SIG_S=$v OUT_CSV=electro_sens_sigs_$v.csv python3 "$RFB/scripts/modelo_electroquimico_1d.py" "${B}t_*" > /dev/null 2>&1; done
for v in 6.8e-8 6.8e-7 6.8e-6; do KPOS=$v OUT_CSV=electro_sens_kpos_$v.csv python3 "$RFB/scripts/modelo_electroquimico_1d.py" "${B}t_*" > /dev/null 2>&1; done
for fl in electro_sens_*.csv; do echo "== $fl"; cut -d, -f1,5,8,10,11,12 "$fl"; done > electro_sens_resumen.txt
f "balance de masa (casos de 3.22 mm)"; : > balance_masa_3.22mm.txt
for c in ${B}*; do
  [ -f "$c/XA_vs_time.dat" ] || continue
  echo "== $c" >> balance_masa_3.22mm.txt
  (cd "$c" && pvpython "$RFB/scripts/balance_masa_especie_A.py" 2>&1 | grep -E "^t1|residuo|^X_A|Error|Traceback" | cut -c1-140) >> balance_masa_3.22mm.txt
done
f "X_A del BaseCase original (XA_vs_time.dat del repositorio)"
awk '!/^#/ && $3!=0 {fi=$3; ti=$1} !/^#/ && $4!=0 {fo=$4; to=$1} END{printf "t_fluxIn=%s fluxIn=%s t_fluxOut=%s fluxOut=%s X_A=%.6f\n",ti,fi,to,fo,1-fo/fi}' BaseCase/XA_vs_time.dat > base_original_XA.txt 2>&1
cat base_original_XA.txt >> "$L"
f "copiando tablas a $RFB/resultados"
RES="$RFB/resultados"; mkdir -p "$RES"
cp -f estudio_resultados.csv electro_resultados.csv balance_masa_3.22mm.txt base_original_XA.txt electro_sens_*.csv electro_sens_resumen.txt "$RES"/ 2>/dev/null
f "figuras"
for g in fig1_XA_vs_Vtotal fig2_gradiente_vs_uniforme fig3_desglose_Vtotal fig4_base_vs_nuevo fig5_perfiles fig6_metricas_XA; do python3 "$RFB/scripts/$g.py" >> "$L" 2>&1 || f "fallo $g.py"; done
f "FIN"
