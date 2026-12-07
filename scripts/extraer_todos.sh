#!/bin/bash
cd ~/rfb-openfoam/cases || exit 1
for d in */; do d=${d%/}
  case "$d" in FALLO_*|PARCIAL_*) continue;; esac
  [ -d "$d/processor0" ] || continue
  [ -f "$d/perfil_xz.csv" ] && continue
  ( cd "$d" && touch caso.foam && pvpython ~/perfil_xz.py > log.perfil_xz 2>&1; rm -f perfil_tmp_*.csv )
  echo "$(date +%H:%M:%S) $d $(tail -n 1 $d/log.perfil_xz | cut -c1-60)"
done
echo FIN
