# balance_masa_especie_A.py (nombre anterior: balance_masa.py) - verificacion del balance de masa de la especie A (pvpython, dentro del caso)
# Balance (rho constante): |fluxIn| - |fluxOut| = Int[(4/df)(1-eps) k'' A] dV + d/dt Int[eps A] dV
# Entradas : caso descompuesto (caso.foam) y XA_vs_time.dat (flujos fluxIn/fluxOut por procesador, columnas 3 y 4).
# Nota     : XA_vs_time.dat trae filas por procesador (el de entrada solo tiene fluxIn, el de salida solo fluxOut); por eso se busca
#             por separado la fila de fluxIn y la de fluxOut mas cercanas a t1.
# Salida   : fluxIn, fluxOut, reaccion, acumulacion, residuo (relativo a fluxIn) y X_A por flujos y por reaccion+acumulacion.
# Uso: cd <caso> && touch caso.foam && pvpython <repo>/scripts/balance_masa_especie_A.py
import sys
from paraview.simple import *
from paraview import servermanager
KPP, DF = 1.0e-7, 9e-6
r = OpenFOAMReader(FileName='caso.foam')
r.CaseType = 'Decomposed Case'
r.MeshRegions = ['internalMesh']
r.CellArrays = ['porosity', 'A']
r.UpdatePipelineInformation()
ts = list(r.TimestepValues)
t1, t0 = ts[-1], ts[-2]
def integral(expr, t):
    c = Calculator(Input=r)
    c.AttributeType = 'Cell Data'
    c.Function = expr
    c.ResultArrayName = 'f'
    iv = IntegrateVariables(Input=c)
    iv.UpdatePipeline(t)
    d = servermanager.Fetch(iv)
    return d.GetCellData().GetArray('f').GetValue(0)
rate = integral('4*(1-porosity)/%g*%g*A' % (DF, KPP), t1)
acc1 = integral('porosity*A', t1)
acc0 = integral('porosity*A', t0)
dacc = (acc1 - acc0) / (t1 - t0)
bi = None
bo = None
for ln in open('XA_vs_time.dat'):
    if ln.startswith('#'):
        continue
    v = ln.split()
    if len(v) < 4:
        continue
    if abs(float(v[2])) > 1e-30 and (bi is None or abs(float(v[0]) - t1) <= abs(float(bi[0]) - t1)):
        bi = v
    if abs(float(v[3])) > 1e-30 and (bo is None or abs(float(v[0]) - t1) <= abs(float(bo[0]) - t1)):
        bo = v
best = bi
fin, fout = abs(float(bi[2])), abs(float(bo[3]))
res = fin - fout - rate - dacc
print('t1 = %g, t0 = %g, fila de flujos t = %s' % (t1, t0, best[0]))
print('fluxIn = %.6e  fluxOut = %.6e  [m3/s]' % (fin, fout))
print('reaccion = %.6e  acumulacion = %.6e' % (rate, dacc))
print('residuo = %.3e  error relativo = %.3f %% de fluxIn' % (res, 100.0 * res / fin))
print('X_A = %.6f ; X_A (reaccion+acum.) = %.6f' % (1 - fout / fin, (rate + dacc) / fin))
