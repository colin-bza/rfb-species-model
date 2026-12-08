#!/usr/bin/env python3
# fig3_desglose_Vtotal.py - Fig. 3: desglose de V_total (activacion, ion, electron)
# Uso: python3 fig3_desglose_Vtotal.py [csv] [espesor_mm] [U] [carpeta_salida]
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
por = {'uni': {}, 'mejor': {}, 'gao': {}}
for r in rows:
    por[grupo(r['caso'])][round(float(r['eps_medio']), 2)] = r
means = sorted(por['uni'])
C = [('eta_act', 'Activacion', 'tab:green'),
     ('dV_ion', 'Caida ionica', 'tab:orange'),
     ('dV_ele', 'Caida electronica', 'tab:purple')]
w = 0.26
fig, ax = plt.subplots(figsize=(9, 4.6))
ticks, labels, done = [], [], set()
for i, e in enumerate(means):
    for j, (g, tag) in enumerate((('uni', 'U'), ('mejor', 'M'), ('gao', 'G'))):
        r = por[g].get(e)
        if r is None:
            continue
        xp = i + (j - 1) * w * 1.1
        base = 0.0
        for k, lab, col in C:
            v = float(r[k])
            ax.bar(xp, v, w, bottom=base, color=col, label=None if lab in done else lab)
            done.add(lab)
            base += v
        ticks.append(xp)
        labels.append(tag)
    ax.text(i, -0.13, 'eps medio = %.2f' % e, transform=ax.get_xaxis_transform(), ha='center', fontsize=9)
ax.set_xticks(ticks)
ax.set_xticklabels(labels)
ax.set_ylabel('Sobrepotencial medio ponderado por corriente [mV]')
ax.set_title('Espesor %.0f mm, U = %.2f m/s. U: uniforme, M: alta->baja, G: baja->alta' % (ESP, U), fontsize=10)
ax.grid(axis='y', alpha=0.3)
ax.legend(fontsize=8, loc='upper left')
fig.tight_layout()
fn = os.path.join(out, 'fig3_desglose_Vtotal_e%.0fmm.png' % ESP)
fig.savefig(fn, dpi=200)
print('guardado', fn)
