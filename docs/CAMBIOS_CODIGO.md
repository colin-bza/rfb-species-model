# Cambios en el código y documentación técnica

Documento de **documentación del código** (redactado con asistencia de IA, que la rúbrica permite para código y su documentación).
No contiene resultados ni conclusiones del estudio. Todo lo que se afirma aquí se verificó leyendo el código del repositorio;
lo que no se pudo verificar está marcado como *pendiente*.

## 1. Convención de nombres de scripts (renombre del 2026-12-08)

Los scripts de campañas se llamaban `noche3.sh … noche8.sh` y las figuras `figuras*.py`. Ahora el nombre dice qué hacen.
Se renombró con `git mv` (se conserva el historial) y se actualizaron todas las referencias cruzadas (nombres de logs, de archivos de salida, rutas y las listas de `pgrep`).
**La lógica de simulación no cambió.** Verificación: se ejecutaron las 6 campañas antiguas y las 6 nuevas con `DRY=1` (solo listan los casos) y la salida normalizada
fue idéntica (105 líneas distintas, mismos casos y mismos mensajes). Las figuras 1–4 y 6 se regeneraron desde `resultados/` con los scripts renombrados.

| Nombre anterior | Nombre actual | Función |
|---|---|---|
| `estudio.sh` / `estudio7.sh` (copias idénticas) | `estudio_perfiles_porosidad.sh` | Motor: crea casos, corre etapa 1 + etapa 2, registra X_A en `estudio_resultados.csv` |
| `noche3.sh` | `campana_espesor_media_caudal.sh` | 3/4/5 mm: caudal en 4 mm, porosidades medias 0.50–0.60 |
| `noche4.sh` | `campana_perfil_gao_media055_060.sh` | Perfil sentido Gao, medias 0.55 y 0.60, 3/4/5 mm (+ validación de dt) |
| `noche5.sh` | `campana_perfiles_media070_075.sh` | Medias altas 0.70 y 0.75, uniforme + perfil alta→baja |
| `noche6.sh` | `campana_perfil_gao_media070_075.sh` | Perfil sentido Gao, medias 0.70 y 0.75 |
| `noche7.sh` | `campana_caso_base_vs_gradientes_3.22mm.sh` | Caso base (ε = 0.94, 3.22 mm) y 3 gradientes de igual media |
| `noche8.sh` | `campana_verificacion_compromiso_3.22mm.sh` | Malla, dt, curva de compromiso en n, sensibilidad electroquímica, balance de masa |
| `makeStudy.sh` (solo existía en `cases/`, no versionado) | `crear_caso_estudio.sh` | Crea un caso desde la plantilla `cases/GradCase` y edita con `sed` el perfil, la posición de la membrana, la malla en x y el caudal |
| `extraer_todos.sh` | `extraer_perfiles_todos_los_casos.sh` | Genera `perfil_xz.csv` de cada caso |
| `perfil_xz.py` | `extraer_perfil_xz.py` | (pvpython) promedio en z de los campos a lo largo de x |
| `modelo_electro.py` | `modelo_electroquimico_1d.py` | Postproceso electroquímico 1D desacoplado |
| `balance_masa.py` | `balance_masa_especie_A.py` | (pvpython) balance de masa de la especie A |
| `figuras.py` … `figuras6.py` | `fig1_XA_vs_Vtotal.py`, `fig2_gradiente_vs_uniforme.py`, `fig3_desglose_Vtotal.py`, `fig4_base_vs_nuevo.py`, `fig5_perfiles.py`, `fig6_metricas_XA.py` | Figuras 1 a 6 |
| `resultados/balance_noche8.txt` | `resultados/balance_masa_3.22mm.txt` | Salida del balance (lo lee `fig6`) |
| *(nuevo)* | `instalar_en_cases.sh` | Copia motor y campañas a `cases/` |

Otros cambios de rutas: los scripts ya no llaman a copias en `~` (`~/modelo_electro.py`, `~/extraer_todos.sh`, `~/balance_masa.py`, `~/perfil_xz.py`);
llaman a `$RFB/scripts/…`, con `RFB` = raíz del repositorio (por defecto `~/rfb-openfoam`). Las listas de `pgrep` enumeran las campañas anteriores por nombre
(un patrón genérico `campana_*` haría que cada cola se esperara a sí misma).

## 2. Flujo de trabajo (orden de ejecución)

1. `scripts/instalar_en_cases.sh` copia el motor y las campañas a `cases/` (esa carpeta está en `.gitignore`, salvo `BaseCase`).
2. Desde `cases/`: `nohup ./campana_<nombre>.sh > campana.out 2>&1 &`. Cada campaña llama al motor con variables (`ESP`, `MEDIA`, `PERF`, `TEND`, …).
3. El motor, por caso: `crear_caso_estudio.sh` crea la carpeta (copia `cases/GradCase/{0,constant,system}`) → etapa 1 (`brinkmanPisoFoam`, flujo hasta t = 0.1 s) → etapa 2 (`soloSpeciesFoam`, especies con flujo congelado hasta `TEND`) → fila en `estudio_resultados.csv`.
4. `extraer_perfiles_todos_los_casos.sh` → `perfil_xz.csv` por caso → `modelo_electroquimico_1d.py` → `electro_resultados.csv`.
5. `balance_masa_especie_A.py` (dentro de cada caso) verifica el balance de A. `fig1…fig6` leen `resultados/`.

## 3. Modificaciones al repositorio original (`mrlucx/rfb-species-model`)

### `cases/BaseCase/Allrun` y `cases/BaseCase/system/decomposeParDict` (commit 1725f5d)
Adaptación a un PC de 8 procesos; la física del caso no se toca.

| Archivo | Original | Modificado |
|---|---|---|
| `Allrun` | `mpirun -np 12 brinkmanPisoFoam -parallel` | `mpirun --use-hwthread-cpus -np 8 …` (igual para `soloSpeciesFoam`) |
| `Allrun` | `reconstructPar -constant` y `rm -rf processor*` | `reconstructPar -latestTime`; `rm -rf processor*` comentado (se conservan los procesadores, que lee el postproceso) |
| `decomposeParDict` | `numberOfSubdomains 12`, `n (1 1 12)` | `numberOfSubdomains 8`, `n (1 1 8)` |

`system/controlDict` **no** se modificó (una edición de prueba, `endTime 3`, se revirtió antes del commit).

### Perfil de porosidad ε(x): `solvers/*/createPorousMedia.H`
El bloque `gradType` está en `brinkmanPisoFoam` y en `soloSpeciesFoam` (el archivo tiene 293 líneas en ambos).
- `gradType uniform` (por defecto): comportamiento original, ε constante en la zona porosa.
- `gradType linear`: ε(x) = ε_canal + (ε_membrana − ε_canal)·sⁿ, con s = (x − xCanal)/(xMembrana − xCanal) acotado a [0, 1] y n = `nExp` (por defecto 1).
  Parámetros leídos de `constant/microstructureProperties`: `epsCanal`, `epsMembrana`, `xCanal`, `xMembrana`, `nExp`.
- Por celda se calculan porosidad, tortuosidad (1/√ε si `tau` = 0), `Feff = ε/τ`, permeabilidad de Kozeny–Carman
  `κ = d_f² ε³ / (16 k_CK (1−ε)²)` (si `kappa` = 0) y el coeficiente de Forchheimer (constante `beta`).
- Validaciones con `FatalError`: `xMembrana > xCanal`; ε entre 0 y 1 (excluidos); sin celdas porosas fuera de `[xCanal, xMembrana]`; `gradType` desconocido.
- Se imprime en el log el rango de x y de ε de las celdas (con `reduce` para casos en paralelo).

### Otros cambios en solvers (commit 609fff7, comparado con el commit inicial 25cd2f7 del repositorio)
`git diff 25cd2f7 609fff7 --stat -- solvers` lista solo 5 archivos modificados: `Make/files` y `createPorousMedia.H` de `brinkmanPisoFoam` y de `soloSpeciesFoam`, y `brinkmanPisoFoam/UEqn.H`.

- **`brinkmanPisoFoam/UEqn.H`: términos de Darcy y Forchheimer semi-implícitos.**
  Antes eran fuentes explícitas: `poreIdx * nu * (1/permeability) * U` y `poreIdx * forchheimerCoeff * mag(U) * U`.
  Ahora son `fvm::Sp(poreIdx * nu / permeability, U)` y `fvm::Sp(poreIdx * forchheimerCoeff * mag(U), U)`:
  el coeficiente entra en la diagonal de la matriz en vez de evaluarse con la velocidad anterior. El comentario del código dice que es "para estabilidad con K pequeño".
  *No existe una comparación medida de estabilidad antes/después* (no se corrió el solver original): el motivo es el declarado en el código, no un resultado verificado.
- **`Make/files` (ambos solvers):** `EXE = $(FOAM_APPBIN)/…` pasa a `$(FOAM_USER_APPBIN)/…` (el ejecutable se instala en el directorio de binarios del usuario).
- **`createPorousMedia.H` (ambos, mismo cambio):** 143 líneas modificadas; incluye el bloque `gradType` descrito arriba y la reestructuración de la asignación por celdas en dos ramas (`uniform` conserva el comportamiento original).
- **No modificados** respecto al commit inicial: `YEqn.H`, `pEqn.H`, `createFields.H`, `soloSpeciesFoam/UEqn.H` y los `.C`. Es decir, la ecuación de especies (acumulación con ε, difusión con factor de ε^1.5, reacción superficial)
  y el `functionObject` que calcula X_A **no son cambios de este estudio**. Que el commit inicial coincida con `mrlucx/rfb-species-model` no se pudo comprobar desde la sesión de IA (no se pudo comparar contra el repositorio original); *conviene confirmarlo con `git diff` local*.

### `.gitignore`
`cases/*` excepto `BaseCase/` y la plantilla `cases/GradCase/` (solo `0`, `constant`, `system` y `Allrun_grad`, sin resultados); `*.orig`; se versionan `figuras/*.png` y `resultados/*.csv` (excepción `!resultados/*.csv` después de la regla `*.csv`).

## 4. Supuestos y límites del código conocidos (para declarar en el informe)

- **Modelo electroquímico desacoplado:** no retroalimenta al CFD. `V_total` es un promedio ponderado por corriente de η_act + caída iónica + caída electrónica, no un voltaje de celda.
- **Geometría electroquímica supuesta:** colector de corriente en el lado del canal (x = X0), membrana en el extremo opuesto. Es una suposición del postproceso, no un dato del caso.
- **σ_ele = 500 (1−ε)^1.5 S/m** (extrapolación tipo Bruggeman a todo el rango de ε del perfil); la sensibilidad a σ_ele, `k_pos` y `CB_MIN` está en `resultados/electro_sens_*.csv`.
- **`I_cfd`** usa una concentración de referencia fija `c0 = 1000 mol/m³` escrita en el script.
- **Dos definiciones de X_A.** El motor calcula X_A = 1 − fluxOut/fluxIn (por flujos). `balance_masa_especie_A.py` calcula además X_A por reacción + acumulación.
  A ε = 0.94 ambas difieren (ver `resultados/balance_masa_3.22mm.txt`); la elección de la métrica para las conclusiones debe justificarse.
- **Plantilla `GradCase` y `crear_caso_estudio.sh`:** los patrones de `sed` asumen una plantilla de 1 mm (caja topoSet en x = 0.0018 m, bloque de malla con x = 1.8 mm y 40 celdas, `U = (0 0 0.25)`). Si no coinciden, `sed` no sustituye ni avisa.
- **Versión de OpenFOAM:** el README original indica OpenFOAM-v2312; las corridas de este estudio se hicieron con v2512.

## 5. Errores encontrados y corregidos durante el desarrollo (para la reflexión sobre uso de IA)

- `balance_masa`: la primera versión tomaba una fila de flujos de un solo procesador y daba un error de balance de 97 %. Se corrigió buscando por separado las filas de `fluxIn` y `fluxOut`.
- Hipótesis refutadas con datos: (1) que la diferencia entre `I_línea` e `I_cfd` se debiera a la línea elegida (venía del sesgo de X_A por flujos a ε = 0.94); (2) que η_act dependiera del piso `CB_MIN` (no depende entre 0.1 y 10 mol/m³).
- Cifras de tiempo de cola estimadas por la IA resultaron subestimadas en las primeras campañas (41 vs 48 min por caso).
