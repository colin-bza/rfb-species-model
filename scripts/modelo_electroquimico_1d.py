#!/usr/bin/env python3
# modelo_electroquimico_1d.py   (nombre anterior: modelo_electro.py)
# Que hace : postproceso electroquimico 1D DESACOPLADO del CFD (no retroalimenta al flujo ni a las especies). Para cada caso con perfil_xz.csv:
#   1) c_A = rho*Y_A/M, c_B = rho*Y_B/M (M = 0.06694 kg/mol), con piso CB_MIN para c_B; solo se usa la zona porosa (margen DM junto a las interfaces).
#   2) densidad volumetrica de corriente j_v = F * a(eps) * k'' * c_A, con a(eps) = 4(1-eps)/d_f (fibras cilindricas) y k'' = 1e-7 m/s (valor del CFD).
#   3) corriente ionica i_l(x) y electronica i_s(x) por integrales acumuladas de j_v (i_l + i_s = I); colector de corriente en el lado del canal (x = X0)
#      y membrana en el extremo opuesto (SUPUESTO, ver docs/CAMBIOS_CODIGO.md).
#   4) conductividades efectivas: sigma_ion = eps^1.5 F^2 D_H c_H/(R T); sigma_ele = SIG_S (1-eps)^1.5 (Bruggeman).
#   5) sobrepotencial de activacion con Butler-Volmer invertido: eta = asinh[(j_v/a)/(2 i0)]/(alpha f), i0 = F k_pos sqrt(c_A c_B).
#   6) V_total = media ponderada por corriente de (eta_act + caida ionica + caida electronica) [mV]. NO es el voltaje de celda completo.
# Parametros: k_pos, D_H, c_H, sigma_s (500 S/m) tomados de Gao et al. 2024 (ver parametros_gao2024_electroquimica.md en el proyecto).
# Variables de entorno (usadas en el analisis de sensibilidad): KPOS [m/s], SIG_S [S/m], CB_MIN [mol/m3], OUT_CSV (nombre del csv de salida).
# Salida   : electro_resultados.csv. Columnas: caso, esp_mm, U, eps_medio, XA, I_linea [mA/cm2], I_cfd [mA/cm2], eta_act, eta_max, dV_ion, dV_ele, V_total [mV].
#            I_linea = integral de j_v en el perfil; I_cfd = F*X_A*U*A_entrada*c0/A_cara con c0 = 1000 mol/m3 FIJO (no se lee del caso).
# Uso      : cd <repo>/cases && python3 ../scripts/modelo_electroquimico_1d.py 'e3.22_m0.94_t_*'     (patron de carpetas; por defecto todas)
# Requiere : estudio_resultados.csv en el directorio actual (metadatos del caso: U, X_A final, espesor).
import sys, glob, os, csv
import numpy as np
F, R, T = 96485.0, 8.314, 298.15
f = F/(R*T)
RHO, M = 1350.0, 0.06694   # kg/m3 ; kg/mol (VO2+)
KPP, ALPHA = 1.0e-7, 0.5   # k'' CFD [m/s]; alpha
DF = 9e-6                  # diametro de fibra [m]
KPOS = float(os.environ.get('KPOS', 6.8e-7))              # Gao: k_pos [m/s]
DH, CH = 9.312e-9, 6000.0  # Gao: D_H+, c_H+ positivo
SIG_S = float(os.environ.get('SIG_S', 500.0))              # S/m (Gao)
X0 = 0.8e-3                # interfaz canal/electrodo [m]
DM = 0.06e-3               # margen junto a interfaces [m]
FOOT = 0.050*1.8e-3        # area cara electrodo [m2]
AIN = 0.8e-3*0.8e-3        # area de entrada [m2]
CB_MIN = float(os.environ.get('CB_MIN', 1.0))               # piso de c_B [mol/m3]
patron = sys.argv[1] if len(sys.argv) > 1 else '*'
meta = {}
if os.path.exists('estudio_resultados.csv'):
    for q in csv.DictReader(open('estudio_resultados.csv')):
        meta[q['caso']] = q
def trapz(y, x):
    return float(np.sum(0.5*(y[1:]+y[:-1])*np.diff(x)))
def cum(y, x):
    return np.concatenate([[0.0], np.cumsum(0.5*(y[1:]+y[:-1])*np.diff(x))])
rows = []
for d in sorted(glob.glob(patron)):
    p = os.path.join(d, 'perfil_xz.csv')
    if not os.path.isfile(p) or d not in meta:
        continue
    D = np.genfromtxt(p, delimiter=',', names=True)
    x = D['x_m']
    xmax = x[-1]
    m = (x > X0+DM) & (x < xmax-DM)
    xs = np.linspace(X0, xmax, 400)
    eps = np.interp(xs, x[m], D['porosity'][m])
    cA = np.interp(xs, x[m], D['A'][m])*RHO/M
    cB = np.interp(xs, x[m], D['B'][m])*RHO/M
    cB = np.maximum(cB, CB_MIN)
    a = 4.0*(1.0-eps)/DF
    jv = F*a*KPP*cA
    I = trapz(jv, xs)
    il = cum(jv, xs)
    is_ = I - il
    sl = eps**1.5 * F**2*DH*CH/(R*T)
    ss = SIG_S*(1.0-eps)**1.5
    Ds = cum(is_/ss, xs)
    Dl = trapz(il/sl, xs) - cum(il/sl, xs)
    i0 = F*KPOS*np.sqrt(cA*cB)
    eta = np.arcsinh((jv/a)/(2.0*i0))/(ALPHA*f)
    w = lambda y: trapz(jv*y, xs)/I
    mt = meta[d]
    U = float(mt['U'])
    XA = float(mt['XA_final'])
    Icfd = F*XA*U*AIN*1000.0/FOOT/10.0
    tot = w(eta) + w(Dl) + w(Ds)
    rows.append((d, float(mt['esp_mm']), U, float(np.mean(eps)), XA,
                 I/10.0, Icfd, 1e3*w(eta), 1e3*eta.max(),
                 1e3*w(Dl), 1e3*w(Ds), 1e3*tot))
hdr = ('caso,esp_mm,U,eps_medio,XA,I_linea,I_cfd,eta_act,eta_max,'
       'dV_ion,dV_ele,V_total')
fmt = '%s,%.2f,%.3f,%.4f,%.6f,%.1f,%.1f,%.2f,%.2f,%.2f,%.2f,%.2f\n'
with open(os.environ.get('OUT_CSV', 'electro_resultados.csv'), 'w') as fo:
    fo.write(hdr + '\n')
    for q in rows:
        fo.write(fmt % q)
rows.sort(key=lambda q: (q[2], q[1], q[3]))
print(hdr.replace(',', '  '))
for q in rows:
    print('%-24s %4.1f %5.2f %6.3f %9.6f %6.1f %6.1f %6.1f %6.1f %6.1f %6.1f %6.1f' % q)
print('n casos:', len(rows))
