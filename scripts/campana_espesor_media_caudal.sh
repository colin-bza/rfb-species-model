#!/bin/bash
# ==================================================================================================
# campana_espesor_media_caudal.sh   (nombre anterior: noche3.sh)
# Que hace   : campana 3: lo que faltaba de los espesores 3/4/5 mm: caudal en 4 mm (U=1.0 y 0.5), porosidad media en 3 y 5 mm (0.55, 0.60) y los uniformes de media 0.50.
#              Pasos: 4 mm media 0.50 (solo uniforme); 4 mm U=1.0 y U=0.5 (uniforme + mejor); 3 mm y 5 mm con media 0.55, 0.60 y 0.50 (solo uniforme).
#              Variables fijas: TEND=80 s (tiempo final de la etapa 2), WI1=0.1 (writeInterval de la etapa 1).
# Uso        : copiar a cases/ con scripts/instalar_en_cases.sh y lanzar DESDE cases/:  nohup ./campana_espesor_media_caudal.sh > campana.out 2>&1 &
#              DRY=1 solo lista los casos (no simula). Los casos ya presentes en estudio_resultados.csv se omiten.
# Requiere   : estudio_perfiles_porosidad.sh y crear_caso_estudio.sh en cases/; OpenFOAM con brinkmanPisoFoam y soloSpeciesFoam compilados (solvers/).
# Salidas    : filas nuevas en cases/estudio_resultados.csv; registro campana_espesor_media_caudal_MMDD_HHMM.log
# Funciones : f() escribe con hora en pantalla y en el log; espacio() detiene la cola si quedan menos de MINGB GB libres (15 por defecto).
# Espera     : sin DRY, la cola espera a que termine el motor (pgrep) y luego sigue sola.
# Cambios respecto a la version original (noche*.sh): solo nombres de archivos y rutas; la logica de simulacion no se modifico.
# ==================================================================================================
cd "$(dirname "$0")" || exit 1
RFB=${RFB:-$HOME/rfb-openfoam}   # raiz del repositorio (de aqui se llaman scripts/ y se copian resultados/)
L=campana_espesor_media_caudal_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio_perfiles_porosidad.sh" > /dev/null; do sleep 60; done
fi
export TEND=80 WI1=0.1
f "1/9 4 mm, media 0.50 (solo uniforme)";  espacio; ESP=4 MEDIA=0.50 EPSC_LIST=0.5 N_LIST=1 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "2/9 4 mm, U=1.0 (uniforme + mejor)";    espacio; ESP=4 U0=1.0 PERF="uni mejor" ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "3/9 4 mm, U=0.5 (uniforme + mejor)";    espacio; ESP=4 U0=0.5 PERF="uni mejor" ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "4/9 3 mm, media 0.55";                  espacio; ESP=3 MEDIA=0.55 EPSC_LIST=0.98 N_LIST=0.1 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "5/9 3 mm, media 0.60";                  espacio; ESP=3 MEDIA=0.60 EPSC_LIST=0.98 N_LIST=0.2 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "6/9 3 mm, media 0.50 (solo uniforme)";  espacio; ESP=3 MEDIA=0.50 EPSC_LIST=0.5 N_LIST=1 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "7/9 5 mm, media 0.55";                  espacio; ESP=5 MEDIA=0.55 EPSC_LIST=0.98 N_LIST=0.1 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "8/9 5 mm, media 0.60";                  espacio; ESP=5 MEDIA=0.60 EPSC_LIST=0.98 N_LIST=0.2 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "9/9 5 mm, media 0.50 (solo uniforme)";  espacio; ESP=5 MEDIA=0.50 EPSC_LIST=0.5 N_LIST=1 ./estudio_perfiles_porosidad.sh perfiles >> "$L" 2>&1
f "resumen final"; ./estudio_perfiles_porosidad.sh resumen >> "$L" 2>&1
f "FIN"
