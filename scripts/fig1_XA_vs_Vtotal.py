#!/usr/bin/env python3
# fig1_XA_vs_Vtotal.py - Fig. 1: X_A vs V_total desde electro_resultados.csv
# Uso: python3 fig1_XA_vs_Vtotal.py [csv] [espesor_mm] [U]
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
G = {'uni': ('Uniforme', 'k', 'o'),
     'mejor': ('Gradiente alta->baja (p_c)', 'tab:blue', '^'),
     'gao': ('Gradiente baja->alta (t_gao)', 'tab:red', 's')}
def grupo(n):
    if n.endswith('_uni'):
        return 'uni'
    return 'gao' if '_t_gao' in n else 'mejor'
rows = [r for r in csv.DictReader(open(src))
        if abs(float(r['esp_mm']) - ESP) < 1e-9 and abs(float(r['U']) - U) < 1e-9]
fig, ax = plt.subplots(figsize=(6.5, 4.5))
for g, (lab, col, mk) in G.items():
    pts = [r for r in rows if grupo(r['caso']) == g]
    ax.scatter([float(r['V_total']) for r in pts], [float(r['XA']) for r in pts],
               c=col, marker=mk, label='%s (n=%d)' % (lab, len(pts)))
    for r in pts:
        ax.annotate('%.2f' % float(r['eps_medio']), (float(r['V_total']), float(r['XA'])),
                    fontsize=6, xytext=(3, 3), textcoords='offset points')
ax.set_xlabel('V_total: suma de sobrepotenciales medios ponderados por corriente [mV]')
ax.set_ylabel('Conversion X_A [-]')
ax.set_title('Espesor %.0f mm, U = %.2f m/s (etiqueta: porosidad media)' % (ESP, U))
ax.grid(alpha=0.3)
ax.legend(fontsize=8)
fig.tight_layout()
fn = os.path.join(out, 'fig1_XA_vs_Vtotal_e%.0fmm.png' % ESP)
fig.savefig(fn, dpi=200)
print('guardado', fn, 'con', len(rows), 'casos')
