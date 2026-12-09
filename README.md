### RFB-species-model implementado con gradiente de porosidad

Chile es uno de los países que tiene uno de los mayores potenciales para el desarrollo de las energías renovables, particularmente la solar en el norte de chile y la eólica en el sur. Esto presenta grandes ventajas para la transición energética, lo que ha permitido desarrollar una gran matriz solar en los últimos años en el país, sin embargo, este crecimiento sostenido no es sustentable considerando el inconveniente de este tipo de energías: la variabilidad. El recurso solar sólo puede ser aprovechado durante el día, mientras que el eólico es intermitente, y, por lo tanto, se requiere de otras formas de obtener energía que puedas er complementarias de forma de asegurar un suministro continuo a la red.


Bajo esta línea, las baterías surgen como una opción prometedora, ya que estas permiten captar el exceso de energía en los momentos peaks de producción y entregarla en los momentos donde no se produce nada. Actualmente esta tecnología está siendo integrada en proyectos, principalmente las baterías basadas en litio, sin embargo, tienen el inconveniente de tener un alto costo y por lo tanto incrementar considerablemente el costo de cualquier proyecto.


Particularmente las baterías de litio cuentan con un gran desarrollo y destacan por la densidad de carga que permiten almacenar, sin embargo, estas tienen a perder su capacidad en el tiempo y deben ser reemplazadas, además, deben ser manejadas con precaución dada su potencia inflamabilidad bajo ciertas condiciones. Por lo tanto, la investigación e ha enfocado en el desarrollo de nuevas alternativas, como las baterías de flujo redox. Este tipo de baterías se basan en el uso de los diferentes estados de oxidación del vanadio, donde la electricidad se almacena como energía química. Tienen la ventaja que son alta y fácilmente escalables, ya que al incrementan el volumen del tanque la capacidad aumenta de igual forma, además de poseer una extensa vida útil y prácticamente no sufrir de degradación, sin embargo, enfrentan importantes desafíos como su baja densidad energética.


Por lo tanto, en los últimos años los esfuerzos se han concentrado en optimizar el funcionamiento de las baterías, incrementando su eficiencia y capacidad de carga y disminuyendo los problemas asociados a la caída de presión. 

## Modelo

Se propone un modelo con la siguientes características:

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

Brecha, modificación y resultado principal

Esta investigación tiene como finalidad implementar un gradiente de porosidad a través del eje x e investigar su efecto en la caída de presión y la conversión de especies junto con su consecuente efecto en la electroquímica de sistema. Si bien, este tema ha sido ampliamente estudiado, el modelo es una variable clave para este tipo de estudios, en este caso, se utiliza el modelo “rfb-species-model”, desarrollado por Pozo et al (2020202). Este modelo, está basado en el software de código libre OpenFoam y por lo tanto puede ser utilizado por cualquier investigador, por lo que es posible tomarlo como base y realizar modificaciones requeridas según la investigación.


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

  

Conclusiones

El modelo desarrollado permite determinar el efecto de la porosidad en la conversión de especies y la caída de presión para un electrodo poroso con una configuración “flow by”, donde se observa que la gradiente de porosidad tiene un efecto mínimo en la conversión, y a medida que incrementa el espesor del electrodo el efecto es prácticamente nulo, con valores que alcanzan un máximo de 5,7% a 1 mm y llegan a 0,7% a 7mm. Respecto a la caída de presión en todos los casos estudiados, no se observa un efecto considerable con variaciones menores al 1,5%.


Respecto a la caída de potencial, cuando la porosidad es más alta cerca del colector aumentan las perdidas electrónicas asociada a la falta de material conductor para transportar los electrones, mientras que con porosidad constante, las pérdidas de potencial iónicas se incrementan ante la dificultade los iones de atravesar el electrodo hacía la membrana de intercambio iónico. 

Bibliografía

1-	Redacción PortalPortuario. (28 de marzo de 2024). Jan De Nul, Engie y Equans lanzan proyecto piloto centrado en uso de baterías de Vanadio Redox Flow. PortalPortuario. https://portalportuario.cl/jan-de-nul-engie-y-equans-lanzan-proyecto-piloto-centrado-en-uso-de-baterias-de-vanadio-redox-flow/
2-	Skyllas-Kazacos, M. (2010). Electro-chemical energy storage technologies for wind energy systems. En J. K. Kaldellis (Ed.), Stand-alone and hybrid wind energy systems (pp. 323–365). Woodhead Publishing. https://doi.org/10.1533/9781845699628.2.323
3-	Santana O., C., Falvey, M., Ibarra L., M., & García H., M. (2014). Energías renovables en Chile: El potencial eólico, solar e hidroeléctrico de Arica a Chiloé. Ministerio de Energía / Deutsche Gesellschaft für Internationale Zusammenarbeit (GIZ) GmbH. ISBN 978-956-8066-15-4.
4-	Gao, Q., Bao, Z., Li, W., Gong, Z., Fan, L., & Jiao, K. (2024). Performance analysis and gradient-porosity electrode design of vanadium redox flow batteries based on CFD simulations under open-source environment. Energy, 289, 129995. https://doi.org/10.1016/j.energy.2023.129995

Declaración uso de IA

Para el desarrollo de este trabajo se utilizó exclusivamente la herramienta de IA de Anthropic Claude Sonet modelo 5.5, que fue utilizada para:
-	Desarrollar el código del modelo en OpenFOAM siguiendo los lineamientos e indicaciones entregadas
-	Comentar los códigos generados
-	Soporte en la instalación y uso de la herramienta OpenFOAM y entorno Linux
-	Soporte en el uso de Github
La verificación del resultado en su mayoría se realizó probando con varios inputs diferentes el código y analizando si los resultados eran consistentes, además de revisar los archivos generados y los comentarios realizados.
Finalmente, la herramienta de IA resultó muy útil en mi caso que desconozco C++, y, por lo tanto, me ayudó a entender el código y llevar a la práctica mis ideas sin este conocimiento, de igual forma que con el manejo de la interfaz y los comandos de Ubuntu, obteniendo en general buenos resultados considerando que no siempre los prompts eran tan detallados. Ahora bien, en un par de ocasiones hubo errores en los códigos que al notarlos fueron resueltos con un par de iteraciones con la misma IA al tratarse de situaciones muy específicas.

