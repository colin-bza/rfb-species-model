#!/bin/bash
# estudio_perfiles_porosidad.sh v5 (nombres anteriores: estudio.sh y su copia estudio7.sh) - estudio parametrico del perfil de porosidad e(x) (v3 + ESP con etiqueta e<ESP>_, nx=40*ESP, fase espesor)
# Uso:  ./estudio_perfiles_porosidad.sh perfiles | mallas | caudal | valida | espesor | dp | resumen
#   perfiles: barre (eps_canal, nExp) con porosidad MEDIA fija; elige el de mayor X_A
#   mallas  : repite uniforme y mejor perfil con mallas mas finas
#   caudal  : repite uniforme, mejor e intermedio con varios caudales (TEND crece al bajar U)
#   valida  : repite el mejor perfil a otro caudal con dt de etapa 2 mas chico
#   dp      : rellena la caida de presion (NA) del CSV (solo sin simulaciones corriendo)
#   espesor : a ESP dado, corre uniforme, mejor-por-X_A(1 mm) y sentido Gao (ej.: ESP=5 TEND=80 WI1=0.1 ./estudio_perfiles_porosidad.sh espesor)
# Historial: v3 -> v5 agrego ESP (espesor; etiqueta e<ESP>_ en los nombres de caso y nx = NXMM*ESP) y la fase "espesor". En la version actual se
#   agregaron MEJOR_N / GAO_N (exponente n del perfil en la fase espesor) y la fase "extra" (casos arbitrarios: verificaciones de malla y de dt).
# Cada caso = etapa 1 (brinkmanPisoFoam, flujo hasta t=0.1 s con dt adaptativo) + etapa 2 (soloSpeciesFoam, especies con flujo congelado hasta TEND con dt=DT2).
# Resultado de cada caso: una fila en estudio_resultados.csv con X_A(TEND) = 1 - fluxOut/fluxIn, X_A(TEND-10 s), cambio % y caida de presion.
# Requiere crear_caso_estudio.sh (ex makeStudy.sh) en la misma carpeta (crea el caso a partir de la plantilla); MOCK=1 simula sin OpenFOAM (pruebas); DRY=1 solo lista.
# Variables editables (ej.:  MEDIA=0.75 ./estudio_perfiles_porosidad.sh perfiles)
cd "$(dirname "$0")" || exit 1
MEDIA=${MEDIA:-0.65}       # porosidad media fija entre perfiles
EPS_MIN=${EPS_MIN:-0.50}   # limites de porosidad del fieltro de carbono (dato del usuario)
EPS_MAX=${EPS_MAX:-0.98}
ESP=${ESP:-1.0}            # espesor del electrodo [mm]
U0=${U0:-0.25}             # caudal base [m/s]
TEND=${TEND:-40}; TEND0=$TEND   # tiempo final etapa 2 [s] a U0
NP=${NP:-8}                # procesos MPI (decomposeParDict usa 8)
TOL=${TOL:-0.5}            # convergencia: cambio < TOL % en los ultimos 10 s
DT2=${DT2:-1e-2}           # paso de tiempo etapa 2
WI1=${WI1:-0.01}           # writeInterval etapa 1 (0.1 ahorra disco en mallas finas)
EPSC_LIST=${EPSC_LIST:-"0.75 0.8 0.85 0.9 0.95 0.98"}
N_LIST=${N_LIST:-"0.25 0.4 0.5 1 1.5 2"}
MALLAS=${MALLAS:-"80:1 80:2"}   # nx:factor; factor 2 = doble de celdas en x,y,z
U_LIST=${U_LIST:-"0.125 0.5"}
VAL_U=${VAL_U:-0.5}        # caudal de la fase valida
DT2_VAL=${DT2_VAL:-5e-3}   # dt de la fase valida
CSV=estudio_resultados.csv
TAG=""; awk -v m="$MEDIA" 'BEGIN{exit !(m+0==0.65)}' || TAG="m${MEDIA}_"
MEJORF=mejor_perfil.txt; INTERF=intermedio_perfil.txt
[ -n "$TAG" ] && { MEJORF=mejor_perfil_m${MEDIA}.txt; INTERF=intermedio_perfil_m${MEDIA}.txt; }
NXMM=${NXMM:-40}           # celdas en x por mm de electrodo (1 mm -> 40; 3.2 mm usaba 128)
NX0=$(awk -v e="$ESP" -v k="$NXMM" 'BEGIN{printf "%d", k*e+0.5}')
ETAG=""; awk -v e="$ESP" 'BEGIN{exit !(e+0==1.0)}' || { ETAG="e${ESP}_"; TAG="${ETAG}${TAG}"; MEJORF="${ETAG}${MEJORF}"; INTERF="${ETAG}${INTERF}"; }
UTAG=""; awk -v u="$U0" 'BEGIN{exit !(u+0==0.25)}' || { UTAG="u${U0}_"; TAG="${TAG}${UTAG}"; }   # caudal distinto de 0.25 -> etiqueta en el nombre
PERF=${PERF:-"uni mejor gao"}   # perfiles de la fase espesor
[ -f $CSV ] || echo "caso,fase,epsC,epsM,n,esp_mm,nx,fz,U,XA_final,XA_10s_antes,cambio_pct,dP_Pa" > $CSV
say(){ echo "[$(date +%H:%M:%S)] $*"; }

# epsm epsC n -> eps en la membrana que mantiene fija la porosidad MEDIA: media = epsC + (epsM-epsC)/(n+1)  =>  epsM = epsC - (epsC-media)(n+1)
epsm(){ awk -v c="$1" -v n="$2" -v m="$MEDIA" 'BEGIN{printf "%.4f", c-(c-m)*(n+1)}'; }
dentro(){ awk -v x="$1" -v lo="$EPS_MIN" -v hi="$EPS_MAX" 'BEGIN{exit !(x>=lo && x<=hi)}'; }
# xa_at ARCHIVO t -> X_A = 1 - sum(fluxOut)/sum(fluxIn) en el tiempo t (suma las filas de todos los procesadores; columnas 3 y 4 de XA_vs_time.dat)
xa_at(){ awk -v t="$2" 'BEGIN{k=sprintf("%.4f",t)} {kk=sprintf("%.4f",$1); if(kk==k){fi+=$3; fo+=$4}} END{if(fi>0) printf "%.6f", 1-fo/fi}' "$1"; }

RHO=${RHO:-1350}   # kg/m3 (constant/transportProperties: mu 0.0036 Pa s, rho 1350); p del solver es cinematica
pval(){ # caso inlet|outlet -> areaAverage(p) a t=0.1 (final de la etapa 1)
  local f; f=$(find "$1/postProcessing" -path "*name=$2,p)/*" -name surfaceFieldValue.dat 2>/dev/null | head -n 1)
  [ -n "$f" ] && awk '$1=="0.1"{v=$2} END{if(v!="") print v}' "$f"; }
dp(){ # caso -> caida de presion inlet-outlet [Pa] = (p_in - p_out)*RHO
  local c=$1 w a b
  [ -n "$MOCK" ] && { echo "1924.4"; return; }
  for w in inlet outlet; do
    [ -n "$(pval "$c" $w)" ] || ( cd "$c" 2>/dev/null && mpirun --use-hwthread-cpus -np $NP postProcess -parallel -func "patchAverage(name=$w,p)" -time 0.1 > log.p_$w 2>&1 < /dev/null )
  done
  a=$(pval "$c" inlet); b=$(pval "$c" outlet)
  if [ -n "$a" ] && [ -n "$b" ]; then awk -v a="$a" -v b="$b" -v r="$RHO" 'BEGIN{printf "%.1f", (a-b)*r}'; else echo NA; fi; }
dpfill(){ # rellena dP_Pa = NA en el CSV (no usar con simulaciones corriendo)
  if pgrep -f "brinkmanPisoFoam|soloSpeciesFoam" > /dev/null; then echo "hay simulaciones corriendo; espera a que terminen"; exit 1; fi
  local tmp=$CSV.tmp l c v; head -n 1 $CSV > $tmp
  while IFS= read -r l; do
    c=${l%%,*}; v=${l##*,}
    if [ "$v" = "NA" ]; then v=$(dp "$c"); l="${l%,*},$v"; fi
    echo "$l" >> $tmp
  done < <(tail -n +2 $CSV)
  mv $tmp $CSV; say "dP_Pa rellenado"; }

# crear: llama a crear_caso_estudio.sh (plantilla + perfil), fija nExp en constant/microstructureProperties y, si fz=2, duplica celdas en y, z y canal editando blockMeshDict
crear(){ # caso gradType epsC epsM nx U nExp factor
  local c=$1 g=$2 ec=$3 em=$4 nx=$5 U=$6 n=$7 fz=${8:-1}
  [ -d "$c" ] && return 0
  if [ -n "$MOCK" ]; then mkdir -p "$c"; return 0; fi
  ./crear_caso_estudio.sh "$c" "$g" "$ec" "$em" "$ESP" "$nx" "$U" "$MEDIA" > /dev/null || return 1
  sed -i -E "s/^nExp\s+[^;]*;/nExp        $n;/" "$c/constant/microstructureProperties"
  if [ "$fz" != "1" ]; then   # refinamiento global x2 en y,z y canal (solo factor 2 implementado)
    local B="$c/system/blockMeshDict"
    sed -i -E "s/\) \(12 10 250\)/) (24 20 500)/" "$B"
    sed -i -E "s/\) \(([0-9]+) 10 250\)/) (\1 20 500)/" "$B"
    sed -i -E "s/\) \(([0-9]+) 5 250\)/) (\1 10 500)/" "$B"
  fi
}

# correr: etapa 1 (setcd 0.1 s, dt adaptativo con maxCo 0.25) y etapa 2 (setcd TEND s, dt fijo DT2); setcd edita system/controlDict con sed
correr(){ # caso
  local c=$1
  if [ -n "$MOCK" ]; then
    [ -n "$MOCKFAIL" ] && [[ "$c" == *"$MOCKFAIL"* ]] && return 1
    awk -v c="$c" -v T="$TEND" 'BEGIN{h=0; for(i=1;i<=length(c);i++) h+=index("abcdefghijklmnopqrstuvwxyz0123456789",substr(c,i,1))*i;
       xa=0.0080+0.00001*(h%97); for(t=0;t<=T;t+=10){ printf "%g 0 1 %g\n", t, 1-xa*(1+ (t<T-10?0.01:0)) } }' > "$c/XA_vs_time.dat"; return 0
  fi
  ( cd "$c" || exit 1
    CD=system/controlDict
    setcd(){ sed -i -E "s/^\s*endTime\s+.*;/    endTime        $1;/" $CD
             sed -i -E "s/^\s*deltaT\s+.*;/    deltaT          $2;/" $CD
             sed -i -E "s/^\s*adjustTimeStep\s+.*;/    adjustTimeStep $3;/" $CD
             sed -i -E "s/^\s*maxCo\s+.*;/    maxCo           $4;/" $CD
             sed -i -E "s/^\s*maxDeltaT\s+.*;/    maxDeltaT       $5;/" $CD
             sed -i -E "s/^\s*writeInterval\s+.*;/    writeInterval   $6;/" $CD; }
    if [ ! -d processor0 ]; then blockMesh > log.blockMesh 2>&1; topoSet > log.topoSet 2>&1; decomposePar > log.decomposePar 2>&1; fi
    setcd 0.1 1e-8 yes 0.25 1e-4 $WI1
    mpirun --use-hwthread-cpus -np $NP brinkmanPisoFoam -parallel > log.brinkmanPisoFoam 2>&1 < /dev/null || exit 2
    [ -f XA_vs_time.dat ] && mv XA_vs_time.dat XA_vs_time_etapa1.dat
    setcd $TEND $DT2 no 0.5 1 10
    mpirun --use-hwthread-cpus -np $NP soloSpeciesFoam -parallel > log.soloSpeciesFoam 2>&1 < /dev/null || exit 3 )
}

hecho(){ grep -q "^$1," $CSV; }
# registrar: agrega la fila del caso al CSV (X_A en TEND y en TEND-10 s, cambio relativo como criterio de convergencia, dP)
registrar(){ # caso fase epsC epsM n nx fz U
  local c=$1 f=$2 ec=$3 em=$4 n=$5 nx=$6 fz=$7 U=$8
  local a b ch
  a=$(xa_at "$c/XA_vs_time.dat" $TEND); b=$(xa_at "$c/XA_vs_time.dat" $((TEND-10)))
  [ -z "$a" ] && { say "SIN RESULTADO en $c"; return 1; }
  ch=$(awk -v a="$a" -v b="$b" 'BEGIN{if(b>0) printf "%.3f", 100*(b>a?b-a:a-b)/a; else print "NA"}')
  echo "$c,$f,$ec,$em,$n,$ESP,$nx,$fz,$U,$a,$b,$ch,$(dp "$c")" >> $CSV
  say "$c: X_A=$a (cambio ultimos 10 s: $ch %)"
}
ejecutar(){ # caso fase gradType epsC epsM n nx fz U
  local c=$1 f=$2 g=$3 ec=$4 em=$5 n=$6 nx=$7 fz=$8 U=$9
  hecho "$c" && { say "$c ya esta en $CSV; se omite"; return 0; }
  if [ -n "$DRY" ]; then say "(DRY) $c: $g eps $ec->$em n=$n nx=$nx fz=$fz U=$U TEND=$TEND dt2=$DT2"; return 0; fi
  crear "$c" "$g" "$ec" "$em" "$nx" "$U" "$n" "$fz" || { say "FALLO crear $c"; return 1; }
  say "corriendo $c"
  correr "$c" || { local fd="FALLO_${c}_$(date +%H%M%S)"; say "FALLO correr $c (carpeta movida a $fd)"; mv "$c" "$fd"; return 1; }
  registrar "$c" "$f" "$ec" "$em" "$n" "$nx" "$fz" "$U"
}
# FILTRO: perfiles de la fase 'perfiles' convergidos (cambio <= TOL %), dentro de [EPS_MIN, EPS_MAX] y con la porosidad media pedida (tolerancia 0.005)
FILTRO='NR>1 && $2=="perfiles" && $3!=$4 && $12!="NA" && $12+0<=tol+0 && $3+0>=lo+0 && $3+0<=hi+0 && $4+0>=lo+0 && $4+0<=hi+0 && ($3+($4-$3)/($5+1)-me)^2<0.000025'
mejor(){ # imprime "caso epsC epsM n" del mayor X_A entre perfiles convergidos, dentro de limites y de la MEDIA actual
  awk -F, -v tol="$TOL" -v lo="$EPS_MIN" -v hi="$EPS_MAX" -v me="$MEDIA" "$FILTRO"' && $10+0>m {m=$10+0; l=$1" "$3" "$4" "$5} END{print l}' $CSV
}
resumen(){   # la ganancia se calcula contra el uniforme de la MISMA media, malla y caudal
  echo "caso,epsC,epsM,n,esp_mm,nx,fz,U,XA_final,vs_uniforme_%,cambio_pct,dP_Pa,dP*U_W/m2,media"
  awk -F, 'NR==FNR{ if(FNR>1 && $3==$4) r[sprintf("%.2f",$3)","$6","$7","$8","$9]=$10; next }
           FNR>1{me=sprintf("%.2f",$3+($4-$3)/($5+1)); k=me","$6","$7","$8","$9; g=((k in r) && r[k]>0)?100*($10-r[k])/r[k]:0;
                 w=($13 ~ /^[0-9.]+$/)?sprintf("%.1f",$13*$9):"NA";
                 printf "%s,%s,%s,%s,%s,%s,%s,%s,%.6f,%+.1f,%s,%s,%s,%s\n",$1,$3,$4,$5,$6,$7,$8,$9,$10,g,$12,$13,w,me}' $CSV $CSV \
   | sort -t, -k14,14n -k5,5n -k6,6n -k7,7n -k8,8n -k9,9nr | (column -s, -t 2>/dev/null || cat)
}

fase=${1:-resumen}
case "$fase" in
perfiles)
  ejecutar "${TAG}p_uni" perfiles uniform $MEDIA $MEDIA 1.0 $NX0 1 "$U0"
  for n in $N_LIST; do for ec in $EPSC_LIST; do
    if ! awk -v c="$ec" -v m="$MEDIA" 'BEGIN{exit !(c>m+0.0001)}'; then say "omitido: eps_canal=$ec <= media $MEDIA"; continue; fi
    em=$(epsm $ec $n)
    if ! dentro $em; then say "omitido: eps_canal=$ec n=$n da eps_membrana=$em fuera de [$EPS_MIN,$EPS_MAX]"; continue; fi
    ejecutar "${TAG}p_c${ec}_n${n}" perfiles linear $ec $em $n $NX0 1 "$U0"
  done; done
  m=$(mejor); echo "$m" > $MEJORF; say "MEJOR (media $MEDIA; caso epsC epsM n): $m"; resumen ;;
mallas)
  read -r mc mec mem mn < $MEJORF || { echo "falta $MEJORF: corre antes 'perfiles'"; exit 1; }
  for m in $MALLAS; do nx=${m%%:*}; fz=${m##*:}
    ejecutar "${TAG}m${nx}f${fz}_uni" mallas uniform $MEDIA $MEDIA 1.0 $nx $fz "$U0"
    ejecutar "${TAG}m${nx}f${fz}_mejor" mallas linear $mec $mem $mn $nx $fz "$U0"
  done; resumen ;;
caudal)
  read -r mc mec mem mn < $MEJORF || { echo "falta $MEJORF"; exit 1; }
  # intermedio = perfil cuyo X_A esta en la mediana de los perfiles convergidos (misma media, dentro de limites)
  inter=$(awk -F, -v tol="$TOL" -v lo="$EPS_MIN" -v hi="$EPS_MAX" -v me="$MEDIA" "$FILTRO"' {print $10, $1, $3, $4, $5}' $CSV | sort -n | awk '{l[NR]=$2" "$3" "$4" "$5} END{if(NR>0) print l[int((NR+1)/2)]}')
  echo "$inter" > $INTERF; say "perfil INTERMEDIO (caso epsC epsM n): $inter"
  read -r ic iec iem inn < $INTERF
  for U in $U_LIST; do
    TEND=$(awk -v u="$U" -v u0="$U0" -v t0="$TEND0" 'BEGIN{t=t0*u0/u; if(t<t0)t=t0; printf "%d", int(t/10+0.5)*10}')
    say "U=$U: TEND=$TEND s"
    ejecutar "${TAG}q${U}_uni" caudal uniform $MEDIA $MEDIA 1.0 $NX0 1 $U
    ejecutar "${TAG}q${U}_mejor" caudal linear $mec $mem $mn $NX0 1 $U
    ejecutar "${TAG}q${U}_inter" caudal linear $iec $iem $inn $NX0 1 $U
  done; TEND=$TEND0; resumen ;;
valida)
  read -r mc mec mem mn < $MEJORF || { echo "falta $MEJORF"; exit 1; }
  DT2=$DT2_VAL
  ejecutar "v_dt${DT2}_${TAG}q${VAL_U}_mejor" valida linear $mec $mem $mn $NX0 1 $VAL_U
  awk -F, -v a="${TAG}q${VAL_U}_mejor" -v b="v_dt${DT2}_${TAG}q${VAL_U}_mejor" -v d="$DT2" '$1==a{x=$10} $1==b{y=$10} END{if(x>0&&y>0) printf "U=%s: dt=1e-2 -> %.6f ; dt=%s -> %.6f ; diferencia %+.3f %%\n","'$VAL_U'",x,d,y,100*(y-x)/x; else print "faltan casos para comparar (corre antes la fase caudal con ese U)"}' $CSV ;;
espesor)
  # 3 perfiles fijos a este ESP (media MEDIA): uniforme, mejor por X_A en 1 mm (poroso en canal 0.98 -> 0.50 en membrana, n=0.45) y sentido Gao (denso en canal/colector, poroso en membrana, n=2.2)
  [[ " $PERF " == *" uni "* ]] && ejecutar "${TAG}t_uni" espesor uniform $MEDIA $MEDIA 1.0 $NX0 1 "$U0"
  [[ " $PERF " == *" mejor "* ]] && ejecutar "${TAG}t_mejor${MEJOR_N:+_n$MEJOR_N}" espesor linear 0.98 $(epsm 0.98 ${MEJOR_N:-0.45}) ${MEJOR_N:-0.45} $NX0 1 "$U0"
  [[ " $PERF " == *" gao "* ]] && ejecutar "${TAG}t_gao" espesor linear 0.50 $(epsm 0.50 ${GAO_N:-2.2}) ${GAO_N:-2.2} $NX0 1 "$U0"
  resumen ;;
extra)
  # casos arbitrarios: EXTRA="caso:fase:gradType:epsC:epsM:n:nx:fz:U[:dt2] ..." (sin resumen al final)
  DT20=$DT2
  for s in $EXTRA; do
    IFS=: read -r c f g ec em n nx fz u d2 <<< "$s"
    DT2=${d2:-$DT20}
    ejecutar "$c" "$f" "$g" "$ec" "$em" "$n" "$nx" "$fz" "$u"
  done; DT2=$DT20 ;;
dp) dpfill ;;
resumen) resumen ;;
*) echo "uso: $0 perfiles|mallas|caudal|valida|espesor|dp|resumen"; exit 1 ;;
esac
