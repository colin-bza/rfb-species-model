# extraer_perfil_xz.py   (nombre anterior: perfil_xz.py)
# Que hace : con pvpython, lee el caso descompuesto (caso.foam) en el ULTIMO tiempo y toma 8 lineas en x (a y fija, centradas en 8 posiciones z)
#            con 200 puntos; promedia en z los campos A, B, Feff, porosity, permeability, tortuosity y U_z, y guarda ademas el minimo y maximo de A en z.
# Uso      : cd <caso> && touch caso.foam && pvpython extraer_perfil_xz.py [y_m]   (y por defecto = centro del dominio)
# Salida   : perfil_xz.csv con columnas x_m,A,B,Feff,porosity,permeability,tortuosity,U:2,A_min_z,A_max_z (201 filas).
# Cambios  : solo el nombre del archivo.
import csv, sys
from paraview.simple import *
r = OpenFOAMReader(FileName='caso.foam')
r.CaseType = 'Decomposed Case'
r.MeshRegions = ['internalMesh']
r.CellArrays = ['porosity', 'permeability', 'U', 'A', 'B', 'Feff', 'tortuosity']
r.UpdatePipelineInformation()
t = r.TimestepValues[-1]
r.UpdatePipeline(t)
b = r.GetDataInformation().GetBounds()
ym = float(sys.argv[1]) if len(sys.argv) > 1 else 0.5*(b[2]+b[3])
NZ = 8
cols = ['A','B','Feff','porosity','permeability','tortuosity','U:2']
acc = None; amin = None; amax = None; xs = None
for i in range(NZ):
    z = b[4] + (i+0.5)*(b[5]-b[4])/NZ
    pl = PlotOverLine(Input=r)
    pl.Point1 = [b[0], ym, z]; pl.Point2 = [b[1], ym, z]; pl.Resolution = 200
    pl.UpdatePipeline(t)
    fn = 'perfil_tmp_%d.csv' % i
    SaveData(fn, proxy=pl, WriteTimeSteps=0, FieldAssociation='Point Data')
    rows = list(csv.DictReader(open(fn)))
    if acc is None:
        n = len(rows); xs = [float(q['Points:0']) for q in rows]
        acc = {c:[0.0]*n for c in cols}; amin=[1e9]*n; amax=[-1e9]*n
    for j, q in enumerate(rows):
        for c in cols: acc[c][j] += float(q[c])/NZ
        a = float(q['A']); amin[j] = min(amin[j], a); amax[j] = max(amax[j], a)
with open('perfil_xz.csv', 'w') as f:
    f.write('x_m,' + ','.join(cols) + ',A_min_z,A_max_z\n')
    for j in range(len(xs)):
        f.write('%.6e,' % xs[j] + ','.join('%.6e' % acc[c][j] for c in cols) + ',%.6e,%.6e\n' % (amin[j], amax[j]))
print('listo, t =', t, ' y =', ym, ' lineas z =', NZ)
