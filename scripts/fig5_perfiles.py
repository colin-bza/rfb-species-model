#!/usr/bin/env python3
# fig5_perfiles.py - Fig. 5: perfiles eps(x) y c_A(x) en la linea central (promedio en z), caso base vs nuevos
# Uso: python3 fig5_perfiles.py [carpeta_cases] [carpeta_salida]
import os, sys
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
home = os.path.expanduser('~/rfb-openfoam')
cases = sys.argv[1] if len(sys.argv) > 1 else home + '/cases'
out = sys.argv[2] if len(sys.argv) > 2 else home + '/figuras'
os.makedirs(out, exist_ok=True)
RHO, M = 1350.0, 0.06694   # kg/m3 ; kg/mol (VO2+), como en modelo_electro.py
S = [('e3.22_m0.94_t_uni', 'Base (uniforme 0.94)', 'k'),
     ('e3.22_m0.94_t_mejor', 'alta->baja, n=0.45', 'tab:blue'),
     ('e3.22_m0.94_t_mejor_n11', 'alta->baja, n=11', 'tab:cyan'),
     ('e3.22_m0.94_t_gao', 'baja->alta (Gao), n=0.09', 'tab:red')]
fig, (a1, a2) = plt.subplots(1, 2, figsize=(11.5, 4.3))
for c, lab, col in S:
    p = os.path.join(cases, c, 'perfil_xz.csv')
    if not os.path.isfile(p):
        print('falta', p)
        continue
    D = np.genfromtxt(p, delimiter=',', names=True)
    x = D['x_m'] * 1e3
    a1.plot(x, D['porosity'], color=col, label=lab)
    a2.plot(x, D['A'] * RHO / M, color=col, label=lab)
for a, yl in ((a1, 'Porosidad eps [-]'), (a2, 'c_A [mol/m3]')):
    a.axvline(0.8, color='gray', lw=0.8, ls='--')
    a.set_xlabel('x [mm] (canal: x < 0.8; electrodo: x > 0.8; membrana en el extremo derecho)')
    a.set_ylabel(yl)
    a.grid(alpha=0.3)
a1.legend(fontsize=8)
fig.suptitle('Linea central y = 0.4 mm promediada en z, ultimo instante. Espesor 3.22 mm, U = 0.25 m/s', fontsize=10)
fig.tight_layout()
fn = os.path.join(out, 'fig5_perfiles_e3.22mm.png')
fig.savefig(fn, dpi=200)
print('guardado', fn)
