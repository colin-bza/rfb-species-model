#!/bin/bash
# ==================================================================================================
# campana_caso_base_vs_gradientes_3.22mm.sh   (nombre anterior: noche7.sh)
# Que hace   : campana 7: CASO BASE del repositorio original (porosidad uniforme 0.94, espesor 3.22 mm) y tres gradientes con la MISMA porosidad media 0.94, U=0.25 m/s.
#              Pasos: (1) uniforme 0.94 = caso base; (2) alta->baja suave 0.98->0.922 (n=0.45); (3) alta->baja fuerte 0.98->0.50 (n=11); (4) sentido Gao 0.50->0.98 (n=0.09).
#              Variables fijas: TEND=80 s, WI1=0.1, ESP=3.22 mm, MEDIA=0.94. Despues: resumen, perfiles c(x) y modelo electroquimico.
# Uso        : copiar a cases/ con scripts/instalar_en_cases.sh y lanzar DESDE cases/:  nohup ./campana_caso_base_vs_gradientes_3.22mm.sh > campana.out 2>&1 &
#              DRY=1 solo lista los casos (no simula). Los casos ya presentes en estudio_resultados.csv se omiten.
# Requiere   : estudio_perfiles_porosidad.sh y crear_caso_estudio.sh en cases/; OpenFOAM con brinkmanPisoFoam y soloSpeciesFoam compilados (solvers/).
# Salidas    : filas nuevas en cases/estudio_resultados.csv; registro campana_caso_base_vs_gradientes_3.22mm_MMDD_HHMM.log y electro_campana_caso_base_vs_gradientes_3.22mm.txt
# Funciones : f() escribe con hora en pantalla y en el log; espacio() detiene la cola si quedan menos de MINGB GB libres (15 por defecto);
#             rotos() mueve a PARCIAL_* los casos con controlDict vacio (corte de energia a mitad de escritura).
# Espera     : sin DRY, la cola espera a que terminen el motor y las campanas anteriores (pgrep) y luego sigue sola.
# Cambios respecto a la version original (noche*.sh): solo nombres de archivos y rutas; la logica de simulacion no se modifico.
# ==================================================================================================
cd "$(dirname "$0")" || exit 1
RFB=${RFB:-$HOME/rfb-openfoam}   # raiz del repositorio (de aqui se llaman scripts/ y se copian resultados/)
L=campana_caso_base_vs_gradientes_3.22mm_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
rotos(){ local d; for d in $(find . -maxdepth 3 -path "./*/system/controlDict" -size 0 -not -path "./FALLO_*" -not -path "./PARCIAL_*" 2>/dev/null | sed 's|/system/controlDict$||'); do f "caso roto $d -> PARCIAL_"; mv "$d" "PARCIAL_$(basename "$d")_$(date +%H%M%S)"; done; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio_perfiles_porosidad.sh|campana_espesor_media_caudal.sh|campana_perfil_gao_media055_060.sh|campana_perfiles_media070_075.sh|campana_perfil_gao_media070_075.sh" > /dev/null; do sleep 60; done
fi
G="TEND=80 WI1=0.1 ESP=3.22 MEDIA=0.94"
f "1/4 base: uniforme eps 0.94";            espacio; rotos; env $G PERF=uni ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "2/4 gradiente suave 0.98->0.922 n=0.45"; espacio; rotos; env $G PERF=mejor ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "3/4 gradiente fuerte 0.98->0.50 n=11";   espacio; rotos; env $G PERF=mejor MEJOR_N=11 ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "4/4 sentido Gao 0.50->0.98 n=0.09";      espacio; rotos; env $G PERF=gao GAO_N=0.09 ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "resumen CFD"; ./estudio_perfiles_porosidad.sh resumen >> "$L" 2>&1
f "perfiles c(x)"; [ -x "$RFB/scripts/extraer_perfiles_todos_los_casos.sh" ] && "$RFB/scripts/extraer_perfiles_todos_los_casos.sh" >> "$L" 2>&1
f "modelo electroquimico"; [ -f "$RFB/scripts/modelo_electroquimico_1d.py" ] && python3 "$RFB/scripts/modelo_electroquimico_1d.py" > electro_campana_caso_base_vs_gradientes_3.22mm.txt 2>&1
f "FIN"
