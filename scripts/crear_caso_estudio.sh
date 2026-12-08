#!/bin/bash
# crear_caso_estudio.sh   (nombre anterior: makeStudy.sh; antes solo existia en cases/, que git ignora; la logica NO se modifico)
# Que hace : crea la carpeta de un caso nuevo copiando la plantilla cases/GradCase/{0,constant,system} y editandola con sed:
#            tipo de perfil (gradType), epsCanal, epsMembrana, posicion de la membrana (xMembrana), caja de la zona porosa (topoSetDict),
#            extension en x de la malla (blockMeshDict: celdas nx) y caudal de entrada U (0/U).
# Uso      : ./crear_caso_estudio.sh NOMBRE gradType epsCanal epsMembrana espesor_mm nx U [MEDIA]
#              gradType : uniform | linear      (lo interpreta solvers/*/createPorousMedia.H)
#              espesor  : espesor del electrodo [mm]; el canal mide 0.8 mm, por eso xMembrana = (0.8 + espesor) mm
#              MEDIA    : porosidad media; fija "eps" del diccionario (por defecto 0.65)
# Supuesto : los patrones de sed asumen la plantilla de 1 mm (caja topoSet con x = 0.0018 m; bloque de blockMesh con x = 1.8 mm y 40 celdas en x;
#            U = (0 0 0.25)). Si la plantilla cambia, estos patrones dejan de coincidir y los valores NO se sustituyen (sed no avisa).
# Salidas  : carpeta NOMBRE/ con 0, constant, system y parametros.txt. Si NOMBRE ya existe, no se toca.
# Lo llama estudio_perfiles_porosidad.sh (funcion crear). Debe estar en cases/ junto a GradCase/ (instalar_en_cases.sh lo copia).
cd "$(dirname "$0")" || exit 1
n=$1; g=$2; ec=$3; em=$4; th=$5; nx=$6; U=$7
xm=$(awk -v t="$th" 'BEGIN{printf "%.4f", 0.8+t}')          # x membrana [mm]
xmm=$(awk -v t="$th" 'BEGIN{printf "%.6f", (0.8+t)/1000}')  # x membrana [m]
[ -e "$n" ] && { echo "$n ya existe; no se toca"; exit 1; }
mkdir "$n" && cp -r GradCase/0 GradCase/constant GradCase/system "$n"/
f=$n/constant/microstructureProperties
sed -i -E "s/^gradType\s+[^;]*;/gradType    $g;/" $f
sed -i -E "s/^epsCanal\s+[^;]*;/epsCanal    $ec;/" $f
sed -i -E "s/^epsMembrana\s+[^;]*;/epsMembrana $em;/" $f
sed -i -E "s/^xMembrana\s+[^;]*;/xMembrana   $xmm;/" $f
sed -i -E "s/(^eps\s+eps \[0 0 0 0 0 0 0\]\s+)[0-9.]+;/\1${8:-0.65};/" $f
sed -i -E "s|\(0\.0018 0\.015 0\.050\)|($xmm 0.015 0.050)|" $n/system/topoSetDict
sed -i -E "s/\(1\.8 /($xm /" $n/system/blockMeshDict
sed -i -E "s/\) \(40 /) ($nx /" $n/system/blockMeshDict
sed -i -E "s/uniform \(0 0 0\.25\)/uniform (0 0 $U)/" $n/0/U
echo "$n: $g eps $ec->$em espesor ${th}mm nx=$nx U=$U" | tee $n/parametros.txt
