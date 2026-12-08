#!/usr/bin/env python3
# fig4_base_vs_nuevo.py - Fig. 4: caso base (eps 0.94, 3.22 mm, U 0.25) vs gradientes con la misma porosidad media
# Uso: python3 fig4_base_vs_nuevo.py [csv] [carpeta_salida]
import csv, os, re, sys
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
home = os.path.expanduser('~/rfb-openfoam')
src = sys.argv[1] if len(sys.argv) > 1 else home + '/cases/electro_resultados.csv'
out = sys.argv[2] if len(sys.argv) > 2 else home + '/figuras'
os.makedirs(out, exist_ok=True)
B = 'e3.22_m0.94_t_'
rows = {r['caso']: r for r in csv.DictReader(open(src)) if r['caso'].startswith(B)}
def nexp(name):
    s = name[len(B):]
    if s == 'mejor':
        return 0.45
    m = re.fullmatch(r'mejor_n([0-9.]+)', s)
    return float(m.group(1)) if m else None
base = rows[B + 'uni']
xa0, v0 = float(base['XA']), float(base['V_total'])
mej = sorted([(nexp(k), r) for k, r in rows.items() if nexp(k) is not None], key=lambda t: t[0])
gao = rows.get(B + 'gao')
fig, (a1, a2) = plt.subplots(1, 2, figsize=(11.5, 4.5))
a1.plot([float(r['V_total']) for n, r in mej], [float(r['XA']) for n, r in mej], 'o-', color='tab:blue',
        label='Gradiente alta->baja (eps_canal 0.98), n indicado')
for n, r in mej:
    a1.annotate('n=%g' % n, (float(r['V_total']), float(r['XA'])), fontsize=7, xytext=(4, 4), textcoords='offset points')
if gao is not None:
    a1.scatter([float(gao['V_total'])], [float(gao['XA'])], marker='s', color='tab:red', s=60,
               label='Gradiente baja->alta (Gao, eps_canal 0.50)')
a1.scatter([v0], [xa0], marker='*', color='k', s=180, zorder=5, label='Caso base (uniforme 0.94)')
a1.set_xscale('log')
a1.margins(x=0.12)
a1.set_xlabel('V_total [mV] (escala logaritmica)')
a1.set_ylabel('Conversion X_A [-]')
a1.set_title('Espesor 3.22 mm, U = 0.25 m/s, eps medio 0.94', fontsize=10)
a1.grid(alpha=0.3, which='both')
a1.legend(fontsize=7)
lab, dx, dv, col = [], [], [], []
for n, r in mej:
    lab.append('n=%g' % n); dx.append(100 * (float(r['XA']) / xa0 - 1)); dv.append(100 * (float(r['V_total']) / v0 - 1)); col.append('tab:blue')
if gao is not None:
    lab.append('Gao'); dx.append(100 * (float(gao['XA']) / xa0 - 1)); dv.append(100 * (float(gao['V_total']) / v0 - 1)); col.append('tab:red')
a2.bar(range(len(lab)), dx, color=col)
for i, (a, b) in enumerate(zip(dx, dv)):
    a2.annotate('V: %+.0f %%' % b, (i, a), ha='center', va='bottom' if a >= 0 else 'top', fontsize=7,
                xytext=(0, 3 if a >= 0 else -3), textcoords='offset points')
a2.axhline(0, color='k', lw=0.8)
a2.set_xticks(range(len(lab)))
a2.set_xticklabels(lab, rotation=30)
a2.set_ylabel('Delta X_A respecto al caso base [%]')
a2.set_title('Texto sobre cada barra: variacion de V_total respecto al base', fontsize=9)
a2.grid(axis='y', alpha=0.3)
fig.tight_layout()
fn = os.path.join(out, 'fig4_base_vs_nuevo_e3.22mm.png')
fig.savefig(fn, dpi=200)
print('guardado', fn)
