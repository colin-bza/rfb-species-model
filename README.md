### RFB-species-model implementado con gradiente de porosidad

RFB-species-model implementado con gradiente de porosidad

Chile es uno de los países con mayor potencial para el desarrollo de energías renovables, particularmente la solar en el norte y la eólica en el sur. Esto representa una gran ventaja para la transición energética y ha permitido desarrollar una importante capacidad solar en los últimos años. Sin embargo, este crecimiento no es sostenible sin resolver el principal inconveniente de estas energías: su variabilidad. El recurso solar solo puede aprovecharse durante el día, mientras que el eólico es intermitente; por lo tanto, se requieren otras fuentes o sistemas complementarios que aseguren un suministro continuo a la red.

En esta línea, las baterías surgen como una opción prometedora, ya que permiten almacenar el excedente de energía en los momentos de máxima producción y entregarlo cuando no hay generación. Actualmente esta tecnología se está integrando en proyectos, principalmente mediante baterías de litio; sin embargo, su alto costo incrementa considerablemente el costo total de cualquier proyecto.

Las baterías de litio cuentan con un gran desarrollo y destacan por su alta densidad energética. No obstante, tienden a perder capacidad con el tiempo, por lo que deben reemplazarse, y requieren un manejo cuidadoso dada su potencial inflamabilidad bajo ciertas condiciones. Por ello, la investigación se ha enfocado en el desarrollo de nuevas alternativas, como las baterías de flujo redox. Las más desarrolladas son las de vanadio, que aprovechan los distintos estados de oxidación de este elemento para almacenar la electricidad como energía química. Tienen la ventaja de ser fácilmente escalables, ya que al aumentar el volumen de los tanques la capacidad aumenta en la misma proporción, y poseen una larga vida útil. Sin embargo, enfrentan desafíos importantes, como su baja densidad energética.

Las baterías de flujo redox tienen una arquitectura sencilla y modular. Constan de dos tanques externos que almacenan el anolito y el catolito, los cuales se bombean hacia el ánodo y el cátodo, respectivamente. Ambos compartimentos están separados por una membrana de intercambio iónico. El flujo continuo renueva el electrolito en la superficie de los electrodos, donde ocurren las reacciones redox responsables del almacenamiento de energía. Normalmente se usan electrodos porosos de fibra de carbono, y su porosidad es un parámetro clave en el desempeño de la batería, porque obliga a elegir entre transporte de masa y cinética. Con una porosidad mayor, el electrolito atraviesa el electrodo con más facilidad y la caída de presión baja; a cambio, el área superficial específica es menor, lo que reduce los sitios activos para la transferencia de carga. Con una porosidad menor ocurre lo contrario: hay más área activa y mejor conductividad electrónica, pero el electrolito penetra con más dificultad hacia las zonas cercanas a la membrana y aumenta la caída de presión.

Además, como se mencionó anteriormente, el electrolito se bombea desde los tanques hacia los electrodos, por lo que la forma en que fluye a través del electrodo poroso es determinante. Al atravesarlo, el electrolito experimenta una caída de presión que depende principalmente de la permeabilidad del electrodo, del caudal, del espesor, de la porosidad y de la viscosidad del electrolito. Según la ley de Darcy, para una permeabilidad dada, la caída de presión crece linealmente con el caudal; a su vez, la permeabilidad disminuye al reducirse la porosidad, como describe la relación de Kozeny–Carman. Si bien un caudal alto mejora la distribución del electrolito, también aumenta la caída de presión y, con ella, la potencia de bombeo, lo que disminuye la eficiencia global del sistema. En cambio, un caudal bajo reduce el consumo de las bombas, pero puede dejar zonas del electrodo con poco reactivo, sobre todo cerca de la membrana.

Por lo tanto, este trabajo busca estudiar el efecto de un gradiente de porosidad sobre la conversión de especies, la caída de presión y algunos aspectos electroquímicos mediante un modelo no acoplado, con el fin de encontrar el gradiente de porosidad óptimo que maximice la conversión y permita disminuir la caída de presión.

Modelo

Como base para esta investigación se utiliza el modelo "RFB-species-model" de Ortiz et al (2026). En este caso, se propone el modelo representado por:

## Modelo

Se utiliza como base el modelo base para esta investigación, el modelo de Pino, Huerta y Ortiz denominado "RFB-species-model" que se puede acceder en: https://zenodo.org/records/8003399.
En este caso, se propone un modelo representado por:

<img width="3000" height="1680" alt="esquema_fisico" src="https://github.com/user-attachments/assets/cbbbab91-46ee-4dda-81f5-07e821ddb1fb" />

Las ecuaciones que rigen el modelo son las sigientes:


1. Flujo:
```bash
(1/ε) ∂U/∂t + ∇·( U U / ε² ) − (1/ε) ∇·(ν_eff ∇U + términos desviadores)
      + poreIdx·( ν/K(ε) + β|U| ) U  =  −∇p

∇·U = 0     (resuelto con PISO: ∇·(rAU ∇p) = ∇·φ_HbyA)
```

2. Cierres del medio poroso (createPorousMedia.H)
```bash
ε(x)   = ε_C + (ε_M − ε_C)·sⁿ ,   s = (x − x_C)/(x_M − x_C) ∈ [0,1]
K(ε)   = d_f² ε³ / [16 k_CK (1 − ε)²]        (k_CK = 4.28, d_f = 9 µm)
τ(ε)   = ε^(−1/2)                              (Bruggeman)
F_eff  = ε / τ = ε^(3/2)
a(ε)   = 4(1 − ε) / d_f                        (fibras cilíndricas)
β      = 2e6 m⁻¹ (coeficiente de Forchheimer)
```
3. Especies (soloSpeciesFoam/YEqn.H)
   
```bash
ε ∂(ρ Y_A)/∂t + ∇·(ρ φ Y_A) − ∇·( ρ F_eff D ∇Y_A ) = a(ε) · R(Y_A)
```
4. Condiciones de borde (0/U, 0/A)
Entrada: U = (0, 0, U_in) y Y_A = 0.0496 (fracción másica de V(IV)).
Salida: ∂U/∂z = 0, Y_A tipo inletOutlet.
Paredes, membrana y extremos del electrodo (e_in_wall, e_out_wall): no deslizamiento y ∂Y/∂n = 0.

5. Métricas
```bash
X_A      = 1 − |φ_out| / |φ_in|                 (flujos, functionObject conversionXA)
X_A,rx   = ( ∫ reacción + d(acumulación)/dt ) / φ_in   (balance_masa_especie_A.py)
```

6. Postproceso electroquímico (modelo_electroquimico_1d.py)
```bash
c_A = ρ Y_A / M      (ρ = 1350 kg/m³, M = 0.06694 kg/mol)
j_v = F · a(ε) · k'' · c_A
I   = ∫ j_v dx ;  i_l(x) = ∫ₓ_C^x j_v dx' ;  i_s = I − i_l

σ_ion = ε^1.5 F² D_H c_H / (R T)
σ_ele = σ_s (1 − ε)^1.5          (σ_s = 500 S/m)

ΔV_ele(x) = ∫ₓ_C^x i_s/σ_ele dx'     ΔV_ion(x) = ∫ₓ^{x_M} i_l/σ_ion dx'

η = asinh[ (j_v/a) / (2 i₀) ] / (α f) ,  i₀ = F k_pos √(c_A c_B) ,  f = F/(RT), α = 0.5

V_total = ∫ j_v (η + ΔV_ion + ΔV_ele) dx / I
```

## Reproducibilidad

Requisitos
- OpenFOAM v2512 (versión con la que se hicieron las corridas; el repositorio original indica v2312, no probada aquí) y `mpirun`.
- ParaView con `pvpython` en el PATH (lo usan `extraer_perfil_xz.py` y `balance_masa_especie_A.py`).
- Python 3 con `numpy` y `matplotlib`.
- 8 procesos MPI (`NP=8`, igual que `decomposePar`) y al menos 15 GB de disco libre (umbral de las campañas).
- El repositorio se espera en `~/rfb-openfoam` (otra ruta: `RFB=<ruta>`).

Pasos
```bash
# 1. Obtener el código
git clone https://github.com/colin-bza/rfb-species-model ~/rfb-openfoam
cd ~/rfb-openfoam && git checkout gradiente-porosidad

# 2. Compilar los solvers (con el entorno de OpenFOAM cargado: source <ruta>/etc/bashrc)
(cd solvers/brinkmanPisoFoam && wmake)
(cd solvers/soloSpeciesFoam  && wmake)

# 3. Copiar motor y campañas a cases/ (cases/* está en .gitignore, la fuente es scripts/)
./scripts/instalar_en_cases.sh

# 4. Campaña principal: caso base (uniforme 0.94) y 3 gradientes, 3.22 mm, U = 0.25 m/s
cd cases
DRY=1 ./campana_caso_base_vs_gradientes_3.22mm.sh        # solo lista los casos
nohup ./campana_caso_base_vs_gradientes_3.22mm.sh > campana.out 2>&1 &
```
La campaña ejecuta, por caso, la etapa 1 (`brinkmanPisoFoam`, t = 0.1 s) y la etapa 2 (`soloSpeciesFoam`, t = 80 s), y al final extrae los perfiles ε(x), c(x) y corre `modelo_electroquimico_1d.py`.
Salidas en `cases/`: `estudio_resultados.csv`, `electro_resultados.csv`, `electro_campana_caso_base_vs_gradientes_3.22mm.txt` y el registro `campana_*.log`.

Verificación (balance de masa)
```bash
cd cases/<caso> && touch caso.foam
pvpython ../../scripts/balance_masa_especie_A.py
```
Imprime fluxIn, fluxOut, reacción, acumulación, residuo (relativo a fluxIn) y X_A por flujos y por reacción + acumulación. Se evalúa en el último tiempo escrito (t = 70.1 s, con `endTime = 80` y `writeInterval = 10`) frente al anterior (60.1 s).
Resultado de referencia incluido en `resultados/balance_masa_3.22mm.txt`.

Regenerar figuras sin simular
Los datos cuantitativos están versionados en `resultados/*.csv`. Ejemplo:
```bash
python3 scripts/fig4_base_vs_nuevo.py resultados/electro_resultados.csv figuras
```
(`fig1`–`fig6` aceptan CSV y carpeta de salida como argumentos; ver la cabecera de cada script.)

Notas
- Las carpetas de simulación (`cases/*`, salvo `BaseCase` y la plantilla `GradCase`) no se versionan; se regeneran con los pasos anteriores.
- `crear_caso_estudio.sh` asume la plantilla de 1 mm (ver `docs/CAMBIOS_CODIGO.md`, sección 2).

Brecha, modificación y resultado principal

Esta investigación tiene como finalidad implementar un gradiente de porosidad a través del eje x e investigar su efecto en la caída de presión y la conversión de especies junto con su consecuente efecto en la electroquímica de sistema. Si bien, este tema ha sido ampliamente estudiado, el modelo es una variable clave para este tipo de estudios, en este caso, se utiliza el modelo “rfb-species-model”, desarrollado por Ortiz et al (2026). Este modelo, está basado en el software de código libre OpenFoam y por lo tanto puede ser utilizado por cualquier investigador, por lo que es posible tomarlo como base y realizar modificaciones requeridas según la investigación.


En este caso, se realizaron algunas modificaciones al modelo que contemplan:
- El valor de la porosidad que era un valor fijo fue definido como un gradiente a través del espesor del electrodo poroso.
- El término de Darcy y Forchheimer que era explícito se cambió a semi-implícito para evitar la divergencia del modelo.
- Se agrega un modelo electroquímico simple (no acoplado), que toma los valores a lo largo de x y calcula la corriente, conductividad efectiva y el sobrepotencial usando los valores de porosidad local, valores posteriormente que se integran a lo largo del espesor para obtener un valor por caso.


A partir de esto, se obtiene los siguientes principales:
- El gradiente de porosidad tiene un efecto mínimo en la conversión de especies, más aún al incrementar el espesor del electrodo.
- Con el modelo “flow-by” implementado, no es posible apreciar el efecto de la porosidad en la caída de presión.
- La configuración que aumenta la porosidad en las cercanías en el canal y la disminuye cerca de la membrana genera un aumento de la caída de potencial electrónico asociado a la menor cantidad de material conductor.

Análisis e interpretación de resultados 

Dentro de los principales hallazgos, se determina que:
El gradiente de porosidad tiene un efecto mínimo en la conversión de especies, ya que en general la conversión varía hasta un máximo de 5.7% en las simulaciones realizadas. Inicialmente, se realizan simulaciones con electrodos de 1mm donde se puede ver el efecto máximo en la conversión de especie, sin embargo, a medida que se incrementa el espesor a 3, 5 y 7 mm, la conversión pasa de 3,2, 1,9 a un mínimo de 0,7%, lo que podría estar dado principalmente por la dificultad de la difusión del electrolito y la especie electroactiva en el espesor del electrodo, perdiendo una parte importante de la superficie electroactiva por el agotamiento de las especies.


Respecto a la caída de presión, en todos los perfiles analizados (3, 5 y 7 mm con 3 perfiles de porosidad) las diferencias son prácticamente despreciables, por lo que no es posible establecer un espesor o porosidad óptima usando la caída de presión como criterio en este modelo. Esto, en parte podría ser causa de la configuración del flujo, que en este caso es “flow by”, y, por lo tanto, el electrolito pasa por el lado del electrodo, donde la especie entra a este por difusión y la mayoría de la reacción ocurre cerca del canal, limitando la llegada de la especie. En otros estudios, como el de Gao et al. la configuración es “flow-through” y por lo tanto el electrolito atraviesa el electrodo, facilitando el transporte de más especie desde el canal hasta la membrana. Si bien, en ambos casos el gradiente de porosidad cumple con ser perpendicular a la membrana, en el caso de Gao hay mayor disponibilidad de especie en todo el electrodo.


 Respecto a la electroquímica obtenida, los resultados preliminares muestran que al aumentar el espesor del electrodo con gradiente de porosidad aumenta la caída potencial electrónica como tendencia general. Además, si bien el caso modelado en este proyecto no posee la misma configuración de Gao y por lo tanto no es directamente comparable, vale la pena mencionar que cuando la porosidad es más alta cerca del canal, la caída de potencial óhmica se incrementa considerablemente dado que a mayor porosidad hay menos material conductor, justamente en las cercanías del colector que es donde están todos los electrones deben llegar, generando pérdida de en la conducción. En cambio, en el caso con porosidad contante la pérdida que domina es la iónica, congruente con que en esta configuración los electrones salen casi de inmediato por el colector, mientras los iones deben cruzar todo el espesor hasta la membrana, haciendo que la caída iónica domine y crezca con el espesor.

 <img width="944" height="485" alt="image" src="https://github.com/user-attachments/assets/b2dedd59-28c9-4096-a285-da39bf308e86" />

Finalmente, y respecto al efecto de la porosidad en la conversión de especies, los resultados muestran dos efectos opuestos, por un lado, una porosidad menor aumenta el área superficial específica disponible para la reacción, por otro lado, se reduce la difusividad efectiva y la permeabilidad del medio, lo que dificulta que la especie electroactiva penetre en el electrodo. Considerando la configuración flow-by este equilibrio es especialmente relevante en la zona cercana al canal, donde se concentra la mayor parte de la reacción. Por lo tanto, la forma en que se distribuye la porosidad a lo largo del espesor puede favorecer el área activa o el transporte, según la porosidad media del electrodo.

La Figura muestra este efecto para un electrodo de 4 mm y U = 0,25 m/s, donde se compara la conversión de dos gradientes de porosidad con la de un electrodo uniforme de igual porosidad media, cuando la porosidad es alta cerca del canal, la conversión aumenta en todo el rango estudiado, entre 1,5 y 3,3 %, mientras que cuando la porosidad es baja cerca del canal, la conversión disminuye en cerca de 2 % para porosidades medias de entre 0,55–0,60, no varía en 0,65 y aumenta hasta 4,4 % en 0,75, esto sugiere que a porosidades bajas dominan las limitaciones por transporte de masa hacia el electrodo, mientras que a porosidades altas, donde el transporte deja de ser una limitante, domina el área activa disponible cerca del canal. De igual forma, en todos los casos las variaciones son menores al 5 %, lo que confirma el pequeño efecto del gradiente sobre la conversión de la esopecies.

<img width="2200" height="840" alt="image" src="https://github.com/user-attachments/assets/3ec558c8-2d86-453f-acdd-0b864a6733ec" />


Conclusiones

El modelo desarrollado permite determinar el efecto de la porosidad en la conversión de especies y la caída de presión para un electrodo poroso con una configuración “flow by”, donde se observa que la gradiente de porosidad tiene un efecto mínimo en la conversión, y a medida que incrementa el espesor del electrodo el efecto es prácticamente nulo, con valores que alcanzan un máximo de 5,7% a 1 mm y llegan a 0,7% a 7mm. Respecto a la caída de presión en todos los casos estudiados, no se observa un efecto considerable con variaciones menores al 1,5%.


Respecto a la caída de potencial, cuando la porosidad es más alta cerca del colector aumentan las perdidas electrónicas asociada a la falta de material conductor para transportar los electrones, mientras que con porosidad constante, las pérdidas de potencial iónicas se incrementan ante la dificultade los iones de atravesar el electrodo hacía la membrana de intercambio iónico. 

Bibliografía

1-	Redacción PortalPortuario. (28 de marzo de 2024). Jan De Nul, Engie y Equans lanzan proyecto piloto centrado en uso de baterías de Vanadio Redox Flow. PortalPortuario. https://portalportuario.cl/jan-de-nul-engie-y-equans-lanzan-proyecto-piloto-centrado-en-uso-de-baterias-de-vanadio-redox-flow/
2-	Skyllas-Kazacos, M. (2010). Electro-chemical energy storage technologies for wind energy systems. En J. K. Kaldellis (Ed.), Stand-alone and hybrid wind energy systems (pp. 323–365). Woodhead Publishing. https://doi.org/10.1533/9781845699628.2.323
3-	Santana O., C., Falvey, M., Ibarra L., M., & García H., M. (2014). Energías renovables en Chile: El potencial eólico, solar e hidroeléctrico de Arica a Chiloé. Ministerio de Energía / Deutsche Gesellschaft für Internationale Zusammenarbeit (GIZ) GmbH. ISBN 978-956-8066-15-4.
4-	Gao, Q., Bao, Z., Li, W., Gong, Z., Fan, L., & Jiao, K. (2024). Performance analysis and gradient-porosity electrode design of vanadium redox flow batteries based on CFD simulations under open-source environment. Energy, 289, 129995. https://doi.org/10.1016/j.energy.2023.129995
5- Arenas, L.F.; Ponce de León, C.; Walsh, F.C. (2017). Engineering aspects of the design, construction and performance of modular redox flow batteries for energy storage. Journal of Energy Storage, 11, 119–153. DOI: 10.1016/j.est.2017.02.007
6- Brown, L.D.; Neville, T.P.; Jervis, R.; Mason, T.J.; Shearing, P.R.; Brett, D.J.L. (2016). The effect of felt compression on the performance and pressure drop of all-vanadium redox flow batteries. Journal of Energy Storage, 8, 91–98. DOI: 10.1016/j.est.2016.10.003
7- Ortiz-Alfaro, L. J., Pino-Muñoz, C. A., Pérez-Correa, J. R., Brandon, N. P., & Huerta, F. (2026). Optimising conversion and pressure drop in a porous flow-by reactor relevant to redox flow batteries. Chemical Engineering Science. DOI: 10.1016/j.ces.2026.124746

Declaración uso de IA

Para el desarrollo de este trabajo se utilizó exclusivamente la herramienta de IA de Anthropic Claude Sonet modelo 5.5, que fue utilizada para:
-	Desarrollar el código del modelo en OpenFOAM siguiendo los lineamientos e indicaciones entregadas
-	Comentar los códigos generados
-	Soporte en la instalación y uso de la herramienta OpenFOAM y entorno Linux
-	Soporte en el uso de Github
La verificación del resultado en su mayoría se realizó probando con varios inputs diferentes el código y analizando si los resultados eran consistentes, además de revisar los archivos generados y los comentarios realizados.
Finalmente, la herramienta de IA resultó muy útil en mi caso que desconozco C++, y, por lo tanto, me ayudó a entender el código y llevar a la práctica mis ideas sin este conocimiento, de igual forma que con el manejo de la interfaz y los comandos de Ubuntu, obteniendo en general buenos resultados considerando que no siempre los prompts eran tan detallados. Ahora bien, en un par de ocasiones hubo errores en los códigos que al notarlos fueron resueltos con un par de iteraciones con la misma IA al tratarse de situaciones muy específicas.

