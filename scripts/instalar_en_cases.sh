#!/bin/bash
# instalar_en_cases.sh - copia el motor de estudios y las campanas desde scripts/ a cases/ (nuevo; no existia en la version anterior)
# Por que: el motor y las campanas hacen cd a su propia carpeta y crean/leen los casos ahi, asi que deben ejecutarse desde cases/.
#          cases/* esta en .gitignore (salvo BaseCase), por eso las copias de cases/ no se versionan: la fuente es scripts/.
# Uso    : ./scripts/instalar_en_cases.sh        (RFB=<ruta> si el repo no esta en ~/rfb-openfoam)
RFB=${RFB:-$HOME/rfb-openfoam}
[ -d "$RFB/cases" ] || { echo "no existe $RFB/cases"; exit 1; }
for f in estudio_perfiles_porosidad.sh campana_*.sh; do
  cp -f "$RFB/scripts/$f" "$RFB/cases/$f" && chmod +x "$RFB/cases/$f" && echo "copiado $f"
done
[ -f "$RFB/cases/makeStudy.sh" ] || echo "AVISO: falta cases/makeStudy.sh (lo llama el motor para crear cada caso); ver docs/CAMBIOS_CODIGO.md"
command -v pvpython > /dev/null || echo "AVISO: pvpython no esta en el PATH (lo usan extraer_perfil_xz.py y balance_masa_especie_A.py)"
