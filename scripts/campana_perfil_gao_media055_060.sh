#!/bin/bash
# ==================================================================================================
# campana_perfil_gao_media055_060.sh   (nombre anterior: noche4.sh)
# Que hace   : campana 4: perfil en sentido Gao (denso junto al colector/canal, poroso junto a la membrana) con media 0.55 y 0.60 en 4, 3 y 5 mm, mas validacion de dt a U=1.0 (1 mm).
#              (la validacion de dt se omite si falta el caso de referencia q1.0_mejor en estudio_resultados.csv)
#              Variables fijas: TEND=80 s, WI1=0.1. Cierra con la fase "resumen" del motor.
# Uso        : copiar a cases/ con scripts/instalar_en_cases.sh y lanzar DESDE cases/:  nohup ./campana_perfil_gao_media055_060.sh > campana.out 2>&1 &
#              DRY=1 solo lista los casos (no simula). Los casos ya presentes en estudio_resultados.csv se omiten.
# Requiere   : estudio_perfiles_porosidad.sh y crear_caso_estudio.sh en cases/; OpenFOAM con brinkmanPisoFoam y soloSpeciesFoam compilados (solvers/).
# Salidas    : filas nuevas en cases/estudio_resultados.csv; registro campana_perfil_gao_media055_060_MMDD_HHMM.log
# Funciones : f() escribe con hora en pantalla y en el log; espacio() detiene la cola si quedan menos de MINGB GB libres (15 por defecto);
#             rotos() mueve a PARCIAL_* los casos con controlDict vacio (corte de energia a mitad de escritura).
# Espera     : sin DRY, la cola espera a que terminen el motor y las campanas anteriores (pgrep) y luego sigue sola.
# Cambios respecto a la version original (noche*.sh): solo nombres de archivos y rutas; la logica de simulacion no se modifico.
# ==================================================================================================
cd "$(dirname "$0")" || exit 1
RFB=${RFB:-$HOME/rfb-openfoam}   # raiz del repositorio (de aqui se llaman scripts/ y se copian resultados/)
L=campana_perfil_gao_media055_060_$(date +%m%d_%H%M).log
f(){ echo "[$(date +%H:%M:%S)] ==== $*" | tee -a "$L"; }
espacio(){ local g; g=$(df -BG --output=avail . | tail -n 1 | tr -dc '0-9'); [ -n "$g" ] && [ "$g" -ge "${MINGB:-15}" ] || { f "DISCO BAJO (${g:-?} GB libres < ${MINGB:-15}); se detiene la cola"; exit 1; }; }
rotos(){ local d; for d in $(find . -maxdepth 3 -path "./*/system/controlDict" -size 0 -not -path "./FALLO_*" -not -path "./PARCIAL_*" 2>/dev/null | sed 's|/system/controlDict$||'); do f "caso roto $d -> PARCIAL_"; mv "$d" "PARCIAL_$(basename "$d")_$(date +%H%M%S)"; done; }
if [ -z "$DRY" ]; then
  f "esperando a que termine cualquier estudio en curso"
  while pgrep -f "estudio_perfiles_porosidad.sh|campana_espesor_media_caudal.sh" > /dev/null; do sleep 60; done
fi
G="TEND=80 WI1=0.1"
f "1/7 4 mm, Gao media 0.55";  espacio; rotos; env $G ESP=4 MEDIA=0.55 PERF=gao ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "2/7 4 mm, Gao media 0.60";  espacio; rotos; env $G ESP=4 MEDIA=0.60 PERF=gao ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "3/7 validacion dt, 1 mm, U=1.0"
if grep -q "^q1.0_mejor," estudio_resultados.csv 2>/dev/null && [ -f mejor_perfil.txt ]; then espacio; rotos; VAL_U=1.0 ./estudio_perfiles_porosidad.sh valida >> "$L" 2>&1
else f "omitida: falta el caso de referencia q1.0_mejor en estudio_resultados.csv"; fi
f "4/7 3 mm, Gao media 0.55";  espacio; rotos; env $G ESP=3 MEDIA=0.55 PERF=gao ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "5/7 3 mm, Gao media 0.60";  espacio; rotos; env $G ESP=3 MEDIA=0.60 PERF=gao ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "6/7 5 mm, Gao media 0.55";  espacio; rotos; env $G ESP=5 MEDIA=0.55 PERF=gao ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "7/7 5 mm, Gao media 0.60";  espacio; rotos; env $G ESP=5 MEDIA=0.60 PERF=gao ./estudio_perfiles_porosidad.sh espesor >> "$L" 2>&1
f "resumen final"; ./estudio_perfiles_porosidad.sh resumen >> "$L" 2>&1
f "FIN"
