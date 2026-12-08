#!/usr/bin/env python3
# fig6_metricas_XA.py - Fig. 6: X_A por flujos vs X_A por reaccion y V_total; caso base vs gradientes (3.22 mm, eps 0.94, U 0.25)
# Uso: python3 fig6_metricas_XA.py [electro_csv] [balance_txt] [carpeta_salida]
import csv, os, re, sys
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
home = os.path.expanduser('~/rfb-openfoam')
src = sys.argv[1] if len(sys.argv) > 1 else home + '/cases/electro_resultados.csv'
bal = sys.argv[2] if len(sys.argv) > 2 else home + '/resultados/balance_masa_3.22mm.txt'
out = sys.argv[3] if len(sys.argv) > 3 else home + '/figuras'
os.makedirs(out, exist_ok=True)
B = 'e3.22_m0.94_t_'
xa, cur = {}, None
for ln in open(bal):
    if ln.startswith('== '):
        cur = ln[3:].strip()
    m = re.match(r'X_A = ([0-9.]+) ; X_A \(reaccion\+acum\.\) = ([0-9.]+)', ln)
    if m and cur:
        xa[cur] = (float(m.group(1)), float(m.group(2)))
V = {r['caso']: float(r['V_total']) for r in csv.DictReader(open(src))}
orden = [('n=0.45', 'mejor'), ('n=1', 'mejor_n1'), ('n=2', 'mejor_n2'), ('n=5', 'mejor_n5'),
         ('n=8', 'mejor_n8'), ('n=11', 'mejor_n11'), ('Gao', 'gao')]
casos = [(lab, B + k) for lab, k in orden if B + k in xa and B + k in V]
f0, r0 = xa[B + 'uni']
v0 = V[B + 'uni']
fig, (a1, a2) = plt.subplots(1, 2, figsize=(12, 4.6))
x = range(len(casos))
a1.bar([i - 0.2 for i in x], [100 * (xa[c][0] / f0 - 1) for l, c in casos], 0.4, color='lightgray', edgecolor='k', label='X_A por flujos (entrada/salida)')
a1.bar([i + 0.2 for i in x], [100 * (xa[c][1] / r0 - 1) for l, c in casos], 0.4, color='tab:blue', label='X_A por reaccion + acumulacion')
a1.axhline(0, color='k', lw=0.8)
a1.set_xticks(list(x))
a1.set_xticklabels([l for l, c in casos], rotation=30)
a1.set_ylabel('Delta X_A respecto al caso base [%]')
a1.set_title('Misma simulacion, dos metricas de conversion', fontsize=10)
a1.grid(axis='y', alpha=0.3)
a1.legend(fontsize=8)
a2.scatter([V[c] for l, c in casos], [xa[c][1] for l, c in casos], color='tab:blue', label='X_A por reaccion + acumulacion')
a2.scatter([V[c] for l, c in casos], [xa[c][0] for l, c in casos], facecolors='none', edgecolors='gray', label='X_A por flujos')
for i, (l, c) in enumerate(casos):
    a2.annotate(l, (V[c], xa[c][1]), fontsize=7, xytext=(4, -9 - 9 * (i % 3)), textcoords='offset points')
a2.scatter([v0], [r0], marker='*', color='k', s=180, zorder=5, label='Caso base: por reaccion')
a2.scatter([v0], [f0], marker='*', facecolors='none', edgecolors='k', s=180, zorder=5, label='Caso base: por flujos')
a2.set_xscale('log')
a2.margins(x=0.1)
a2.set_xlabel('V_total [mV] (escala logaritmica)')
a2.set_ylabel('Conversion X_A [-]')
a2.set_title('Espesor 3.22 mm, U = 0.25 m/s, eps medio 0.94', fontsize=10)
a2.grid(alpha=0.3, which='both')
a2.legend(fontsize=7)
fig.tight_layout()
fn = os.path.join(out, 'fig6_metricas_X_A_e3.22mm.png')
fig.savefig(fn, dpi=200)
print('guardado', fn)
