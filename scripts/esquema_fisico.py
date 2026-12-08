#!/usr/bin/env python3
# esquema_fisico.py
# Que hace : dibuja el esquema fisico del sistema (canal + electrodo poroso con gradiente de porosidad eps(x) + membrana)
#            con los flujos de MOMENTUM, MASA y ENERGIA (electrica) que resuelve el modelo. Es un esquema NO a escala.
# Origen de cada flujo dibujado (todo verificable en el repo):
#   MOMENTUM : solvers/brinkmanPisoFoam/UEqn.H   -> acumulacion/conveccion/difusion viscosa + Darcy (mu/K) + Forchheimer (F|U|) + gradiente de p.
#              K(eps) = df^2 eps^3 / (16 kCK (1-eps)^2)  (Kozeny-Carman, solvers/brinkmanPisoFoam/createPorousMedia.H).
#   MASA     : solvers/soloSpeciesFoam/YEqn.H    -> eps*d(rho Y_A)/dt + div(rho phi Y_A) - div(rho Feff D grad Y_A) = a(eps) * R(Y_A),
#              a(eps) = 4(1-eps)/df, Feff = eps/tau, tau = eps^-0.5 (Bruggeman), reaccion superficial A -> B (k'').
#   ENERGIA  : el CFD NO resuelve ecuacion de energia termica (isotermo; no hay EEqn en los solvers). La "energia" que se dibuja es la
#              ELECTRICA, calculada en el postproceso 1D desacoplado scripts/modelo_electroquimico_1d.py:
#              j_v = F a(eps) k'' c_A ; i_l (iones, hacia la membrana) ; i_s (electrones, hacia el colector) ; eta_act ; caidas ohmicas.
# IMPORTANTE: los simbolos (eps, K, Feff, a, k'', j_v, i_l, i_s, eta...) son los del codigo. El estudiante debe usar LOS MISMOS en modelo.md;
#             si modelo.md usa otros, cambiar las etiquetas en la seccion LEYENDA de este script y regenerar.
# Uso      : python3 scripts/esquema_fisico.py        -> figuras/esquema_fisico.png y figuras/esquema_fisico.svg
# Requiere : matplotlib, numpy
import os
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch, Rectangle, FancyBboxPatch

# --- Paleta (Okabe-Ito, distinguible en daltonismo): un color por tipo de flujo
C_MOM, C_MASA, C_ELEC = "#0072B2", "#009E73", "#D55E00"
C_TXT, C_GRIS = "#222222", "#666666"

# --- Geometria del esquema (unidades arbitrarias; y crece hacia ABAJO como en la malla: canal arriba, membrana abajo)
Z0, Z1 = 0.0, 10.0          # direccion del flujo z
Y_TOP, Y_CH, Y_EL, Y_MEM = 0.0, 1.9, 5.3, 5.75   # pared del canal, interfaz canal/electrodo, cara de membrana, borde inferior membrana

fig = plt.figure(figsize=(15, 8.4), dpi=200)
ax = fig.add_axes([0.03, 0.05, 0.64, 0.86])
ax.set_xlim(-3.0, 13.4)
ax.set_ylim(6.6, -1.0)   # eje y invertido
ax.axis("off")


def flecha(p0, p1, color, lw=2.2, ls="-", style="-|>", ms=14, ax_=None, z=6):
    a = FancyArrowPatch(p0, p1, arrowstyle=style, mutation_scale=ms, color=color,
                        lw=lw, linestyle=ls, zorder=z, shrinkA=0, shrinkB=0)
    (ax_ or ax).add_patch(a)


def txt(x, y, s, color=C_TXT, fs=10.5, ha="center", va="center", weight="normal", bg=True, z=10):
    kw = dict(color=color, fontsize=fs, ha=ha, va=va, fontweight=weight, zorder=z)
    if bg:
        kw["bbox"] = dict(boxstyle="round,pad=0.18", fc="white", ec="none", alpha=0.85)
    ax.text(x, y, s, **kw)


# --- Regiones ---------------------------------------------------------------------------------------------------------
# Canal (fluido libre, eps = 1)
ax.add_patch(Rectangle((Z0, Y_TOP), Z1 - Z0, Y_CH - Y_TOP, fc="#E8F1FA", ec="#333333", lw=1.6, zorder=1))
# Electrodo poroso: gradiente de gris (oscuro = menor eps) de eps_C (cara del canal) a eps_M (cara de la membrana)
grad = np.linspace(0.0, 1.0, 256).reshape(-1, 1)
ax.imshow(grad, extent=[Z0, Z1, Y_EL, Y_CH], aspect="auto", cmap="Greys_r", vmin=-0.35, vmax=1.15, zorder=1, alpha=0.9)
ax.add_patch(Rectangle((Z0, Y_CH), Z1 - Z0, Y_EL - Y_CH, fc="none", ec="#333333", lw=1.6, zorder=2))
# Membrana
ax.add_patch(Rectangle((Z0, Y_EL), Z1 - Z0, Y_MEM - Y_EL, fc="#F2E6B8", ec="#333333", lw=1.6, hatch="////", zorder=2))
# Fibras (puntos) para sugerir el medio poroso; densidad decrece hacia la membrana (eps crece)
rng = np.random.default_rng(3)
for yy in np.linspace(Y_CH + 0.12, Y_EL - 0.12, 14):
    frac = (yy - Y_CH) / (Y_EL - Y_CH)
    n = int(26 * (1 - 0.8 * frac)) + 2
    xs = rng.uniform(Z0 + 0.1, Z1 - 0.1, n)
    ax.scatter(xs, np.full(n, yy) + rng.normal(0, 0.03, n), s=9, c="#111111", alpha=0.55, zorder=3, linewidths=0)

# --- Etiquetas de region -------------------------------------------------------------------------------------------------
txt(5.0, 0.2, "CANAL  (ε = 1, flujo libre)", fs=11, weight="bold", bg=False, color="#1b3a57")
txt(5.4, 5.0, "ELECTRODO POROSO  ε(x)", fs=11, weight="bold", color="black")
txt(5.0, (Y_EL + Y_MEM) / 2, "MEMBRANA (cara x = x_M)", fs=10, bg=True)
txt(Z0 - 0.55, (Y_CH + Y_EL) / 2, "", bg=False)

# Cara canal/electrodo y colector (supuesto del postproceso)
ax.plot([Z0, Z1], [Y_CH, Y_CH], color="#8B0000", lw=2.6, ls=(0, (6, 3)), zorder=5)
txt(1.6, Y_CH, "colector de corriente (supuesto, x = x_C)", color="#8B0000", fs=8.8, ha="center", z=11)

# --- Entrada/salida -----------------------------------------------------------------------------------------------------
# MOMENTUM + MASA en la entrada: U_in y Y_A,in
for y in (0.45, 0.95, 1.45):
    flecha((Z0 - 0.85, y), (Z0 - 0.05, y), C_MOM, lw=2.4)
txt(Z0 - 1.05, 0.95, "U_in\n(fija, 0 0 U)", color=C_MOM, fs=9.5, ha="right", weight="bold")
txt(Z0 - 1.05, 1.65, "Y_A = Y_A,in", color=C_MASA, fs=9.5, ha="right", weight="bold")
# Salida
for y in (0.45, 0.95, 1.45):
    flecha((Z1 + 0.05, y), (Z1 + 0.85, y), C_MOM, lw=2.0)
txt(Z1 + 0.95, 0.95, "salida\n(∂U/∂z = 0)", color=C_MOM, fs=9.5, ha="left")
txt(Z1 + 0.95, 1.7, "Y_A,out, Y_B,out", color=C_MASA, fs=9, ha="left")

# --- MOMENTUM -----------------------------------------------------------------------------------------------------------
# Perfil de velocidad en el canal y penetracion decreciente en el electrodo (Brinkman)
zc = 4.0
for y, L in ((0.35, 1.5), (0.8, 1.9), (1.25, 1.5), (1.7, 0.9)):
    flecha((zc, y), (zc + L, y), C_MOM, lw=1.8, ms=11)
for y, L in ((2.25, 0.55), (2.7, 0.4), (3.15, 0.28)):
    flecha((zc + 0.2, y), (zc + 0.2 + L, y), C_MOM, lw=1.6, ms=10)
txt(zc - 0.1, 2.7, "U(x,z) penetra al electrodo\n(Brinkman; sin flujo en\nparedes e_in y e_out)", color=C_MOM, fs=8.6, ha="right", z=9)
# Gradiente de presion
flecha((Z0 + 0.4, -0.55), (Z1 - 0.4, -0.55), C_MOM, lw=1.4, ls="--")
txt(5.0, -0.78, "−∇p  (acopla p–U con PISO)", color=C_MOM, fs=10)
# Arrastre en el medio poroso
flecha((2.3, 2.15), (2.3, 2.15), C_MOM)
txt(2.2, 3.55, "Arrastre en el poro:\n−(ν/K(ε) + F|U|)·U\nDarcy + Forchheimer", color=C_MOM, fs=9.2, z=9)
txt(2.2, 4.45, "K(ε) = d_f² ε³ / [16 k_CK (1−ε)²]", color="black", fs=8.8, z=9)

# --- MASA ---------------------------------------------------------------------------------------------------------------
# Conveccion de A a lo largo de z (dentro del canal) y difusion hacia el electrodo
flecha((Z0 + 0.2, 1.7), (Z0 + 2.9, 1.7), C_MASA, lw=1.9, ms=11)
txt(1.6, 1.43, "ρ φ Y_A  (convección)", color=C_MASA, fs=8.8, z=9)
for zz in (5.8, 6.7, 7.6):
    flecha((zz, Y_CH - 0.2), (zz, Y_CH + 0.75), C_MASA, lw=2.0, ms=12)
txt(6.9, 1.15, "J_A = −F_eff D ∇Y_A\n(difusión, F_eff = ε/τ,  τ = ε^−1/2)", color=C_MASA, fs=8.8, z=9)
# Reaccion superficial en las fibras
ax.annotate("", xy=(5.38, 4.2), xytext=(5.7, 3.95),
            arrowprops=dict(arrowstyle="-|>", color=C_MASA, lw=1.4), zorder=9)
txt(4.1, 3.6, "A → B en la fibra:\nS_A = a(ε)·k''·Y_A\na(ε) = 4(1−ε)/d_f", color=C_MASA, fs=8.8, ha="left", z=9)
ax.scatter([5.3], [4.28], s=70, facecolors="none", edgecolors=C_MASA, linewidths=2, zorder=9)

# --- ENERGIA ELECTRICA (postproceso 1D, desacoplado) --------------------------------------------------------------------
# Corriente electronica i_s hacia el colector (hacia arriba) y ionica i_l hacia la membrana (hacia abajo)
zb = 9.0
flecha((zb - 0.35, 3.55), (zb - 0.35, 2.05), C_ELEC, lw=2.2)
flecha((zb + 0.35, 2.55), (zb + 0.35, 4.95), C_ELEC, lw=2.2)
txt(zb - 0.6, 2.7, "i_s", color=C_ELEC, fs=11, weight="bold", ha="right")
txt(zb + 0.6, 4.6, "i_l", color=C_ELEC, fs=11, weight="bold", ha="left")
txt(7.6, 4.75, "j_v = F a(ε) k'' c_A", color=C_ELEC, fs=8.8, ha="center", z=9)
# Calor: no resuelto
txt(5.0, 5.55 + 0.0, "", bg=False)

# --- Ejes -----------------------------------------------------------------------------------------------------------------
flecha((-1.2, 3.0), (-1.2, 4.2), "black", lw=1.6, ms=12)
txt(-1.2, 4.45, "x", fs=12, weight="bold", bg=False)
txt(-1.2, 2.75, "(a través del\nelectrodo)", fs=8.5, bg=False, color=C_GRIS)
flecha((-1.2, 5.9), (-0.0, 5.9), "black", lw=1.6, ms=12)
txt(0.25, 5.9, "z", fs=12, weight="bold", bg=False)
txt(-0.6, 6.2, "(flujo, 50 mm)", fs=8.5, bg=False, color=C_GRIS)
# cotas de espesor
flecha((Z0 - 0.25, Y_CH), (Z0 - 0.25, Y_EL), "black", lw=1.0, style="<|-|>", ms=8)
txt(Z0 - 0.45, (Y_CH + Y_EL) / 2 + 0.55, "L", fs=11, weight="bold", bg=False)
txt(Z0 + 0.62, Y_CH + 0.2, "ε_C", fs=11, weight="bold", color="white", bg=False)
txt(Z0 + 0.62, Y_EL - 0.2, "ε_M", fs=11, weight="bold", color="black", bg=False)

# Titulo
fig.text(0.03, 0.955, "Esquema físico: canal + electrodo poroso con gradiente de porosidad ε(x) en una celda redox (VRFB), semicelda de V(IV)→V(V)",
         fontsize=13, fontweight="bold", color=C_TXT, ha="left")
fig.text(0.03, 0.928, "Esquema NO a escala. Isotermo: el CFD no resuelve ecuación de energía térmica; la energía considerada es la eléctrica (postproceso 1D desacoplado).",
         fontsize=9.5, color=C_GRIS, ha="left")

# --- Panel derecho: perfil eps(x) + leyenda ----------------------------------------------------------------------------------
axp = fig.add_axes([0.725, 0.56, 0.255, 0.31])
s = np.linspace(0, 1, 200)
epsC, epsM = 0.4, 0.9    # valores del caso de ejemplo de GradCase (cases/GradCase/constant/microstructureProperties)
for n_, st in ((0.5, ":"), (1.0, "-"), (2.0, "--")):
    axp.plot(s, epsC + (epsM - epsC) * s ** n_, ls=st, lw=2.0, color="#333333", label=f"n = {n_:g}")
axp.set_xlabel("s = (x − x_C)/(x_M − x_C)   [−]", fontsize=9.5)
axp.set_ylabel("ε(x)   [−]", fontsize=9.5)
axp.set_title("Perfil continuo: ε = ε_C + (ε_M − ε_C)·sⁿ", fontsize=10, fontweight="bold")
axp.set_xlim(0, 1)
axp.set_ylim(0.3, 1.0)
axp.grid(alpha=0.3)
axp.legend(fontsize=8.5, frameon=False, loc="lower right")
axp.tick_params(labelsize=8.5)
axp.text(0.02, 0.97, "ejemplo: ε_C = 0.4, ε_M = 0.9", transform=axp.transAxes, fontsize=8.3, color=C_GRIS, va="top")

axl = fig.add_axes([0.715, 0.06, 0.27, 0.40])
axl.axis("off")
axl.set_xlim(0, 1)
axl.set_ylim(0, 1)
axl.add_patch(FancyBboxPatch((0.0, 0.0), 1.0, 1.0, boxstyle="round,pad=0.01,rounding_size=0.02",
                             fc="#FAFAFA", ec="#999999", lw=1.0))
fil = [
    ("Momentum", C_MOM, "U, p: velocidad y presión;  ν: viscosidad cinemática;\nK(ε): permeabilidad (Kozeny–Carman);  F: coef. Forchheimer"),
    ("Masa", C_MASA, "Y_A, Y_B: fracciones másicas;  ρ φ: flujo másico;  D: difusividad;\nF_eff = ε/τ;  a(ε): área específica;  k'': cte. superficial"),
    ("Energía eléctrica", C_ELEC, "j_v: corriente volumétrica;  i_l, i_s: corriente iónica y electrónica;\nη_act: sobrepotencial;  ΔV_ion, ΔV_ele: caídas óhmicas"),
]
yy = 0.92
axl.text(0.03, yy, "Nomenclatura (la del código del repositorio)", fontsize=10.5, fontweight="bold", va="center")
yy -= 0.15
for nombre, col, desc in fil:
    axl.add_patch(Rectangle((0.03, yy - 0.075), 0.035, 0.15, fc=col, ec="none"))
    axl.text(0.09, yy + 0.05, nombre, fontsize=10, fontweight="bold", color=col, va="center")
    axl.text(0.09, yy - 0.065, desc, fontsize=8.2, color=C_TXT, va="center", linespacing=1.25)
    yy -= 0.23
axl.text(0.03, 0.05, "Métricas: X_A = 1 − |φ_out|/|φ_in|\nV_total = η_act + ΔV_ion + ΔV_ele (ponderado por corriente)",
         fontsize=8.0, color=C_GRIS, va="center")

os.makedirs("figuras", exist_ok=True)
fig.savefig("figuras/esquema_fisico.png", dpi=200)
fig.savefig("figuras/esquema_fisico.svg")
print("guardado figuras/esquema_fisico.png y .svg")
