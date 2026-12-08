# Cambios en el código y documentación técnica

## 1. Modificaciones al repositorio original (`mrlucx/rfb-species-model`)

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
