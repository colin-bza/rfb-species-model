#!/bin/bash
# ==================================================================================================
# campana_perfiles_media070_075.sh   (nombre anterior: noche5.sh)
# Que hace   : campana 5: porosidades medias altas (0.70 y 0.75) en 4, 3 y 5 mm: uniforme + barrido del perfil alta->baja; despues extrae perfiles c(x) y corre el modelo electroquimico.
#              Variables fijas: TEND=80 s, WI1=0.1, EPSC_LIST=0.98 (porosidad en el canal) con N_LIST distinto segun la media (0.7 -> n=0.7; 0.75 -> n=1.0).
# Uso        : copiar a cases/ con scripts/instalar_en_cases.sh y lanzar DESDE cases/:  nohup ./campana_perfiles_media070_075.sh > campana.out 2>&1 &
#              DRY=1 solo lista los casos (no simula). Los casos ya presentes en estudio_resultados.csv se omiten.
# Requiere   : estudio_perfiles_porosidad.sh y crear_caso_estudio.sh en cases/; OpenFOAM con brinkmanPisoFoam y soloSpeciesFoam compilados (solvers/).
# Salidas    : filas nuevas en cases/estudio_resultados.csv; registro campana_perfiles_media070_075_MMDD_HHMM.log y electro_campana_perfiles_media070_075.txt (salida del modelo electroquimico)
# Funciones : f() escribe con hora en pantalla y en el log; espacio() detiene la cola si quedan menos de MINGB GB libres (15 por defecto);
#             rotos() mueve a PARCIAL_* los casos con controlDict vacio (corte de energia a mitad de escritura).
# Espera     : sin DRY, la cola espera a que terminen el motor y las campanas anteriores (pgrep) y luego sigue sola.
# Cambios respecto a la version original (noche*.sh): solo nombres de archivos y rutas; la logica de simulacion no se modifico.
# ==================================================================================================
cd "$(dirname "$0")" || exit 1
RFB=${RFB:-$HOME/rfb-openfoam}   # raiz del repositorio (de aqui se llaman scripts/ y se copian resultados/)
L=campana_perfiles_media070_075_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
rotos(){ local d; for d in $(find . -maxdepth 3 -path "./*/system/controlDict" -size 0 -not -path "./FALLO_*" -not -path "./PARCIAL_*" 2>/dev/null | sed 's|/system/controlDict$||'); do f "caso roto $d -> PARCIAL_"; mv "$d" "PARCIAL_$(basename "$d")_$(date +%H%M%S)"; done; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio_perfiles_porosidad.sh|campana_espesor_media_caudal.sh|campana_perfil_gao_media055_060.sh" > /dev/null; do sleep 60; done
fi
G="TEND=80 WI1=0.1 EPSC_LIST=0.98"
f "1/6 4 mm, media 0.70";  espacio; rotos; env $G N_LIST=0.7 ESP=4 MEDIA=0.70 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "2/6 4 mm, media 0.75";  espacio; rotos; env $G N_LIST=1.0 ESP=4 MEDIA=0.75 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "3/6 3 mm, media 0.70";  espacio; rotos; env $G N_LIST=0.7 ESP=3 MEDIA=0.70 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "4/6 3 mm, media 0.75";  espacio; rotos; env $G N_LIST=1.0 ESP=3 MEDIA=0.75 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "5/6 5 mm, media 0.70";  espacio; rotos; env $G N_LIST=0.7 ESP=5 MEDIA=0.70 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "6/6 5 mm, media 0.75";  espacio; rotos; env $G N_LIST=1.0 ESP=5 MEDIA=0.75 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "resumen CFD"; ./estudio_perfiles_porosidad.sh resumen >> "$L" 2>&1
f "perfiles c(x)"; [ -x "$RFB/scripts/extraer_perfiles_todos_los_casos.sh" ] && "$RFB/scripts/extraer_perfiles_todos_los_casos.sh" >> "$L" 2>&1
f "modelo electroquimico"; [ -f "$RFB/scripts/modelo_electroquimico_1d.py" ] && python3 "$RFB/scripts/modelo_electroquimico_1d.py" > electro_campana_perfiles_media070_075.txt 2>&1
f "FIN"
