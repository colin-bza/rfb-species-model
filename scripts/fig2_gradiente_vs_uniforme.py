#!/usr/bin/env python3
# fig2_gradiente_vs_uniforme.py - Fig. 2: gradiente vs uniforme de igual porosidad media
# Uso: python3 fig2_gradiente_vs_uniforme.py [csv] [espesor_mm] [U] [carpeta_salida]
import csv, os, sys
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
home = os.path.expanduser('~/rfb-openfoam')
src = sys.argv[1] if len(sys.argv) > 1 else home + '/cases/electro_resultados.csv'
ESP = float(sys.argv[2]) if len(sys.argv) > 2 else 4.0
U = float(sys.argv[3]) if len(sys.argv) > 3 else 0.25
out = sys.argv[4] if len(sys.argv) > 4 else home + '/figuras'
os.makedirs(out, exist_ok=True)
def grupo(n):
    if n.endswith('_uni'):
        return 'uni'
    return 'gao' if '_t_gao' in n else 'mejor'
rows = [r for r in csv.DictReader(open(src))
        if abs(float(r['esp_mm']) - ESP) < 1e-9 and abs(float(r['U']) - U) < 1e-9]
uni = {round(float(r['eps_medio']), 2): r for r in rows if grupo(r['caso']) == 'uni'}
S = [('mejor', 'Gradiente alta->baja (p_c)', 'tab:blue', '^'),
     ('gao', 'Gradiente baja->alta (t_gao)', 'tab:red', 's')]
fig, (a1, a2) = plt.subplots(1, 2, figsize=(11, 4.2))
for g, lab, col, mk in S:
    pts = sorted([r for r in rows if grupo(r['caso']) == g], key=lambda r: float(r['eps_medio']))
    x, dx, dv = [], [], []
    for r in pts:
        e = round(float(r['eps_medio']), 2)
        if e not in uni:
            continue
        x.append(e)
        dx.append(100.0 * (float(r['XA']) / float(uni[e]['XA']) - 1.0))
        dv.append(float(r['V_total']) - float(uni[e]['V_total']))
    a1.plot(x, dx, marker=mk, color=col, label=lab)
    a2.plot(x, dv, marker=mk, color=col, label=lab)
for a, yl in ((a1, 'Delta X_A respecto al uniforme [%]'), (a2, 'Delta V_total respecto al uniforme [mV]')):
    a.axhline(0, color='k', lw=0.8)
    a.set_xlabel('Porosidad media del electrodo [-]')
    a.set_ylabel(yl)
    a.grid(alpha=0.3)
a1.legend(fontsize=8)
fig.suptitle('Espesor %.0f mm, U = %.2f m/s: efecto del gradiente a igual porosidad media' % (ESP, U))
fig.tight_layout()
fn = os.path.join(out, 'fig2_gradiente_vs_uniforme_e%.0fmm.png' % ESP)
fig.savefig(fn, dpi=200)
print('guardado', fn)
