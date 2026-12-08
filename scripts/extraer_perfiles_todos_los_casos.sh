#!/bin/bash
# extraer_perfiles_todos_los_casos.sh   (nombre anterior: extraer_todos.sh)
# Que hace : en cada caso de cases/ que tenga processor0 y aun no tenga perfil_xz.csv, ejecuta extraer_perfil_xz.py con pvpython
#            (promedio en z de A, B, Feff, porosidad, permeabilidad, tortuosidad y U_z a lo largo de x). Omite FALLO_* y PARCIAL_*.
# Salidas  : cases/<caso>/perfil_xz.csv y log.perfil_xz. Entrada del modelo_electroquimico_1d.py.
# Cambios  : solo nombres/rutas (ahora llama al script desde $RFB/scripts/).
RFB=${RFB:-$HOME/rfb-openfoam}
cd "$RFB/cases" || exit 1
for d in */; do d=${d%/}
  case "$d" in FALLO_*|PARCIAL_*) continue;; esac
  [ -d "$d/processor0" ] || continue
  [ -f "$d/perfil_xz.csv" ] && continue
  ( cd "$d" && touch caso.foam && pvpython "$RFB/scripts/extraer_perfil_xz.py" > log.perfil_xz 2>&1; rm -f perfil_tmp_*.csv )
  echo "$(date +%H:%M:%S) $d $(tail -n 1 $d/log.perfil_xz | cut -c1-60)"
done
echo FIN
