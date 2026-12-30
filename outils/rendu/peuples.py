#!/usr/bin/env python3
"""Architecture de chaque peuple : mêmes plans que batiments.py, avec d'autres toits, murs, arbres et ornements.
L'Europe garde les dessins de base ; l'âge de pierre est commun à tous.

    python3 peuples.py chine,japon foyer,tour 3,4
"""
import sys
import batiments as B
from base import *

P = {  # une palette par âge, de 1 à 9 : murs, toits, bois, ornements
    "chine": dict(mur=["#a8745a", "#a63d2e", "#a63d2e", "#b0402f", "#8e3a2c", "#8a5548", "#b7a99a", "#3a2f3c", "#ece4dc"],
                  toit=["#8f7a44", "#5f7a52", "#c8932e", "#cf9a2c", "#4d6f5a", "#6b7a52", "#a8842f", "#b8912f", "#d9b04a"], bois="#6d2a1e", acc=["#c9a060", "#d9b25a", "#d9b25a", "#e0b95a", "#d9b25a", "#c9a552", "#d8b04a", "#ff8a3a", "#ffb347"], motif=[None, None, None, None, "brique", "panneau", "panneau", "fenetres", "panneau"]),
    "japon": dict(mur=["#b39a72", "#e6dfcf", "#ece6d8", "#efe9dc", "#d9d0c0", "#8f8a80", "#d3d0c8", "#2c3346", "#e6e8ee"],
                  toit=["#7a6a4a", "#4a4d52", "#3f444b", "#3a4048", "#3f4750", "#4a5058", "#565c66", "#2a2f3c", "#b9bfd0"], bois="#3f2c20", acc=["#8a6a44", "#5a3f2c", "#4a3426", "#4a3426", "#c9bda8", "#a39c8c", "#b8463a", "#ff5a8a", "#ff8ab0"], motif=[None] * 4 + ["brique", "panneau", "panneau", "fenetres", "panneau"]),
    "inde": dict(mur=["#c08a5c", "#d59a6c", "#cf7f55", "#d98c5e", "#c06a4a", "#b99474", "#dccbb0", "#3d3a5a", "#f0e4d4"],
                 toit=["#b98d5a", "#b8653f", "#e6d6b8", "#f0e6d2", "#e2cfa8", "#a88a68", "#cbb898", "#c98a3a", "#e6c98a"], bois="#6a3f28", acc=["#e0b070", "#f0dcb4", "#f3e6cc", "#f6ecd8", "#f0e0be", "#d9c09a", "#d9793a", "#ffc04a", "#ffcf6a"], motif=[None, "bloc", "bloc", "bloc", "bloc", "panneau", "panneau", "fenetres", "panneau"]),
    "russie": dict(mur=["#8a603c", "#8f6440", "#8a5c36", "#93653e", "#d8c07a", "#8d948f", "#b9beb8", "#2c4450", "#dfe6ea"],
                   toit=["#6a5238", "#5d4a36", "#4f5a4a", "#8c3f30", "#3f6f5c", "#55605a", "#6f7a80", "#37505c", "#c0ced6"], bois="#5a3d26", acc=["#cdb48c", "#e2d3b4", "#efe6d2", "#f3ecdc", "#f6f1e6", "#c0c4bc", "#c9a43a", "#59e0c8", "#6af0dc"], motif=[None] * 5 + ["panneau", "panneau", "fenetres", "panneau"]),
    "etats_unis": dict(mur=["#96724a", "#9c784e", "#8f3f30", "#e8e4d8", "#9a4a38", "#8f8468", "#d6cfc0", "#2a4a70", "#e6e9ee"],
                       toit=["#7a6044", "#6b5a48", "#5a5450", "#5c6468", "#54504c", "#64624c", "#8c6a50", "#3a4a5c", "#b8c4d4"], bois="#5f4630", acc=["#d9c6a0", "#e6dcc6", "#f2eee4", "#f6f4ee", "#efe6d4", "#b9b08e", "#c9402f", "#4ab4ff", "#5ac0ff"], motif=[None] * 4 + ["brique", "planche", "panneau", "fenetres", "panneau"]),
}
# Couleurs écrites en dur dans les plans : colonnes, frontons, corniches
TEINTES = {
    "chine": {"#e9e2d0": "#b23c2b", "#d9d1bd": "#d8d0c0", "#ecdfc4": "#b23c2b", "#c8a276": "#cfc4b0", "#efe4cc": "#b23c2b", "#ddd5c2": "#c99a3c", "#ddd0b0": "#c99a3c", "#d8cdb8": "#c99a3c", "#c9803a": "#4f7f6c"},
    "japon": {"#e9e2d0": "#c24a34", "#ecdfc4": "#efe9dc", "#efe4cc": "#4a3426", "#ddd5c2": "#4a3426", "#ddd0b0": "#4a3426", "#d8cdb8": "#4a3426", "#f3e4c2": "#4a3426", "#d9a848": "#4a3426", "#c9803a": "#4a3426", "#d8c39a": "#cfc6b4"},
    "inde": {"#e9e2d0": "#f3e6cc", "#d9d1bd": "#dda578", "#ecdfc4": "#f6ecd8", "#c8a276": "#d59a6c"},
    "russie": {"#e9e2d0": "#a87a4c", "#ecdfc4": "#f6f1e6", "#d9a848": "#e2d3b4", "#4f8a7c": "#d9ab3a"},
    "etats_unis": {"#e9e2d0": "#f6f4ee", "#d9d1bd": "#b9a888", "#ecdfc4": "#f6f4ee", "#4f8a7c": "#eef0f0", "#4f9c8c": "#eef0f0", "#d9a848": "#f2eee4", "#c9803a": "#d9c6a0"},
}
C = ""
_mat, _tour, _masse, _dome, _palmier, _tuiles, _pignons = B.mat, B.tour_de, B.masse, B.sphere_dome, B.palmier, B.tuiles, B.murs_pignon


def mat_(coul, *a, **k): return _mat(TEINTES[C].get(coul, coul) if isinstance(coul, str) and C else coul, *a, **k)
def dore(): return _mat("#e3b655", .3, .08, 9, .05, .9)
def toit_c(a): return _mat(P[C]["toit"][a - 1], .55 if C == "chine" else .8, .25, 9, .2)


def croupe(x, y, z, w, d, h, m, deb=.12, releve=0.0, creux=1.0, cotes=True, faite=None):
    """Toit à quatre pans. releve : coins qui remontent ; creux > 1 : pente incurvée ; faite : longueur du faîtage."""
    A, D = w / 2 + deb, d / 2 + deb; f = max(0, abs(A - D)) if faite is None else faite; fx, fy = (f, .012) if A >= D else (.012, f)
    K, N = 8, 10; vs, fs = [], []
    def pt(cote, u, t):
        X, Y = A + (fx - A) * t, D + (fy - D) * t; zz = h * t ** creux + releve * abs(u) ** 5 * (1 - t) ** 2.2
        return {0: (x + X, y + u * Y, z + zz), 1: (x - u * X, y + Y, z + zz), 2: (x - X, y - u * Y, z + zz), 3: (x + u * X, y - Y, z + zz)}[cote]
    for i in range(K + 1):
        for c in range(4):
            for j in range(N): vs.append(V(*pt(c, -1 + 2 * j / N, i / K)))
    n = 4 * N
    for i in range(K):
        for j in range(n): fs.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    fs.append(tuple(range(n))); fs.append(tuple(K * n + j for j in range(n)))
    objet(vs, fs, m)
    if cotes:  # rangées de tuiles rondes sur les pans visibles, arêtes et faîtage
        for c, L in ((0, D), (1, A)):
            k = max(4, int(2 * L / .085))
            for j in range(k):
                u = -1 + 2 * (j + .5) / k; ps = [pt(c, u, t / 6) for t in range(6)]
                for p, q in zip(ps, ps[1:]): cylindre((p[0], p[1], p[2] + .006), (q[0], q[1], q[2] + .006), .015, m, n=5)
        for c in (0, 1, 3):
            ps = [pt(c, 1, t / 6) for t in range(7)]
            for p, q in zip(ps, ps[1:]): cylindre((p[0], p[1], p[2] + .015), (q[0], q[1], q[2] + .015), .024, m, n=7)
    cylindre((x - fx, y - fy, z + h + .02), (x + fx, y + fy, z + h + .02), .034, m, n=8)
    return fx, fy


def bulbe(x, y, z, r, m, h=1.0, pointe=True):
    """Dôme en bulbe, sur son tambour."""
    p = [(.70, 0), (.72, .10), (.95, .32), (1.02, .55), (.95, .82), (.70, 1.12), (.38, 1.38), (.16, 1.62), (.05, 1.9)]
    _tour([(q * r, k * r * h) for q, k in p], m, x, y, z, 26)
    if pointe: cylindre((x, y, z + 1.8 * r * h), (x, y, z + 2.3 * r * h), .012, dore()); boule(x, y, z + 2.32 * r * h, max(.02, .09 * r), dore())


def kiosque(x, y, z, r, a):
    """Chhatri : petit dôme sur quatre colonnes."""
    m = _mat(P["inde"]["acc"][min(a, 7) - 1] if a != 7 else "#f0e6d2", .7, .1, 8, .15)
    for s in (-1, 1):
        for t in (-1, 1): cylindre((x + s * r * .7, y + t * r * .7, z), (x + s * r * .7, y + t * r * .7, z + r * 1.5), r * .13, m, n=7)
    boite(x, y, z + r * 1.5, r * 2.3, r * 2.3, r * .16, m, .006); bulbe(x, y, z + r * 1.62, r * .82, m, .72)


# ------------------------------------------------------------------ ce qui remplace les pièces de batiments.py

def tuiles_(x, y, z, w, d, h, a, axe=0, deb=.07):
    m = toit_c(max(a, 1))
    if C == "chine": croupe(x, y, z, w, d, h * .95, m, .15, .16, 1.55); [boule(x + s * (0 if d > w else abs(w - d) / 2), y + s * (abs(w - d) / 2 if d > w else 0), z + h * .95 + .06, .045, dore(), 1, 1, 1.4) for s in (-1, 1)]
    elif C == "japon": croupe(x, y, z, w, d, h * .9, m, .19, .06, 1.3); cylindre((x - (abs(w - d) / 2 if w > d else 0), y - (abs(w - d) / 2 if d > w else 0), z + h * .9 + .05), (x + (abs(w - d) / 2 if w > d else 0), y + (abs(w - d) / 2 if d > w else 0), z + h * .9 + .05), .03, _mat("#d9d6cc"), n=8)
    elif C == "inde":
        acc = _mat(P[C]["acc"][a - 1], .75, .1, 8, .15); boite(x, y, z, w + .1, d + .1, .07, acc, .01); B.creneaux(x, y, z + .07, w + .06, d + .06, acc)
        r = min(w, d) * .27; _tour([(r * 1.05, 0), (r * 1.05, .1)], acc, x, y, z + .06, 26); bulbe(x, y, z + .15, r, _mat(P[C]["toit"][a - 1], .5, .12, 7, .1), .85)
        if min(w, d) > .7: [kiosque(x + s * (w / 2 - .08), y + t * (d / 2 - .08), z + .07, .085, a) for s, t in ((1, 1), (1, -1), (-1, 1))]
    elif C == "russie":
        _tuiles(x, y, z, w, d, h * 1.45, a, axe, deb); r = min(.17, min(w, d) * .17); zz = z + h * 1.45
        if max(w, d) > .8: cylindre((x, y, zz - .1), (x, y, zz + .16), r * .62, _mat(P[C]["acc"][a - 1], .8), n=14); bulbe(x, y, zz + .15, r, bulbe_c(a, x + y))
    else:
        _tuiles(x, y, z, w, d, h * .85, a, axe, .1)
        if max(w, d) > .8 and a > 2: k = h * .85; boite(x, y, z + k - .04, .2, .2, .2, _mat("#f2eee4", .7), .01); croupe(x, y, z + k + .16, .2, .2, .12, toit_c(a), .04, cotes=False)


def bulbe_c(a, g=0): return dore() if a in (2, 5) else _mat(["#2f6f9c", "#3f8a5c", "#b03a34", "#d9ab3a"][int(abs(g) * 7) % 4], .35, .12, 14, .1, .3)


def murs_pignon_(x, y, z, w, d, h, m, axe=0):
    if C == "russie": _pignons(x, y, z, w, d, h * 1.45, m, axe)
    elif C == "etats_unis": _pignons(x, y, z, w, d, h * .85, m, axe)


def tour_(profil, m, x=0, y=0, z=0, n=28, lisse=True, parent=None, k=1):
    r, h = profil[0][0], profil[-1][1]
    if parent is None and len(profil) in (2, 3) and .3 <= r < 1 and profil[-1][0] <= .03 and h >= .35:  # une flèche ou un toit pointu
        a = max(1, B.AGE); t = toit_c(a)
        if C == "chine": croupe(x, y, z, r * 1.75, r * 1.75, .24, t, .12, .13, 1.4); boite(x, y, z + .1, r * 1.1, r * 1.1, .34, _mat(P[C]["mur"][a - 1])); croupe(x, y, z + .42, r * 1.1, r * 1.1, .38, t, .12, .13, 1.5); boule(x, y, z + .86, .05, dore(), 1, 1, 1.6)
        elif C == "japon": croupe(x, y, z, r * 1.8, r * 1.8, .22, t, .15, .05, 1.2); boite(x, y, z + .1, r * 1.15, r * 1.15, .32, _mat("#efe9dc")); croupe(x, y, z + .4, r * 1.15, r * 1.15, .34, t, .14, .05, 1.25); cylindre((x, y, z + .74), (x, y, z + 1.0), .014, dore())
        elif C == "inde": _tour([(r * 1.05, 0), (r * 1.05, .06), (r * .8, .08), (r * .8, .2)], _mat(P[C]["acc"][a - 1]), x, y, z, 26); bulbe(x, y, z + .18, r * .92, _mat(P[C]["toit"][a - 1], .5, .12, 7, .1), .85)
        elif C == "russie": _tour([(r * 1.05, 0), (r * .22, max(.7, h * .95))], t, x, y, z, 8, False); cylindre((x, y, z + max(.7, h * .95) - .05), (x, y, z + max(.7, h * .95) + .12), r * .24, _mat("#efe6d2"), n=12); bulbe(x, y, z + max(.7, h * .95) + .1, r * .42, bulbe_c(a, x + y))
        else: _tour([(r * 1.05, 0), (r * .3, h * .5)], t, x, y, z, 8, False); _tour([(r * .28, 0), (r * .28, .16)], _mat("#f2eee4"), x, y, z + h * .5 - .02, 8, False); _tour([(r * .36, 0), (.01, .2)], t, x, y, z + h * .5 + .13, 8, False)
        return None
    return _tour(profil, m, x, y, z, n, lisse, parent, k)


def dome_(x, y, z, r, m, k=1.0, n=32):
    if B.AGE >= 6 or C == "etats_unis": return _dome(x, y, z, r, m, k, n)
    a = max(1, B.AGE)
    if C == "inde": bulbe(x, y, z, r * .95, _mat("#f6f0e2", .45, .08, 7, .08), .9)
    elif C == "russie": bulbe(x, y, z, r * .95, _mat("#d9ab3a", .3, .1, 9, .08, .85), .9); [bulbe(x + s * r, y + t * r, z - .1, r * .36, bulbe_c(3, s * .3 + t)) for s, t in ((1, 1), (1, -1), (-1, 1))]
    else: q = .13 if C == "chine" else .05; croupe(x, y, z - .05, r * 1.8, r * 1.8, .26, toit_c(a), .16, q, 1.4); boite(x, y, z + .1, r * 1.2, r * 1.2, .36, _mat(P[C]["mur"][a - 1])); croupe(x, y, z + .44, r * 1.2, r * 1.2, .42, toit_c(a), .16, q, 1.4); boule(x, y, z + .92, .055, dore(), 1, 1, 1.6)


def masse_(a, x, y, w, d, h, toit=None, axe=0, hr=None, portes="y", fen=True, z=0):
    plat = (toit or ("terrasse" if a in (1, 6, 7, 8, 9) else "tuiles")) == "terrasse"
    if a and C in ("russie", "etats_unis") and a <= (4 if C == "russie" else 2):  # rondins
        m = _mat(P[C]["mur"][a - 1], .9, .3, 16, .4)
        for k in range(int(h / .062)):
            zz = z + .035 + k * .062
            cylindre((x - w / 2 - .05, y + d / 2 - .016, zz), (x + w / 2 + .05, y + d / 2 - .016, zz), .031, m, n=7); cylindre((x + w / 2 - .016, y - d / 2 - .05, zz), (x + w / 2 - .016, y + d / 2 + .05, zz), .031, m, n=7)
    if C == "etats_unis" and a in (3, 4):  # bardage à clins
        m = _mat(P[C]["mur"][a - 1], .8, .1, 12, .15)
        for k in range(int(h / .055)): boite(x, y, z + k * .055, w + .022, d + .022, .012, m, .004)
    _masse(a, x, y, w, d, h, toit, axe, hr, portes, fen, z)
    if C in ("chine", "japon") and 1 <= a <= 5 and a != 3:  # poteaux
        m = _mat("#b23c2b" if C == "chine" else "#4a3426", .7, .15, 12, .15)
        for u in np.linspace(-.5, .5, max(2, int(w / .32) + 1)): boite(x + u * w, y + d / 2, z, .045, .045, h, m, .004)
        for u in np.linspace(-.5, .5, max(2, int(d / .32) + 1)): boite(x + w / 2, y + u * d, z, .045, .045, h, m, .004)
        for k in (.55, .95): boite(x, y + d / 2, z + h * k, w, .04, .03, m, .003); boite(x + w / 2, y, z + h * k, .04, d, .03, m, .003)
    if C == "inde" and 2 <= a <= 5 and h > .4: boite(x, y, z + h - .13, w + .2, d + .2, .025, _mat(P[C]["acc"][a - 1], .75), .004)  # avancée d'ombre
    if not plat or min(w, d) < .45 or toit == "voute": return
    zt = z + h + .03; g = min(w, d); lu = _mat(P[C]["acc"][a - 1], .4, 0, 3, 0, 0, 5) if a >= 8 else None
    if C in ("chine", "japon"):
        q = .15 if C == "chine" else .05
        croupe(x, y, zt, w, d, min(.34, g * .3), toit_c(a), .13, q, 1.4)
        if lu:
            boite(x, y + d / 2 + .13, zt, w + .22, .014, .02, lu, 0); boite(x + w / 2 + .13, y, zt, .014, d + .22, .02, lu, 0)
            for k in range(1, int(h / .5)): croupe(x, y, z + h * k / int(h / .5), w, d, .07, toit_c(a), .09, q * .5, 1.3, False)
        elif C == "japon" and a in (6, 7) and h > .6: boite(x + w / 2 + .05, y + d / 2 - .12, z + h * .3, .07, .1, h * .55, _mat("#d8452f", .5, 0, 3, 0, 0, .8), .01)
    elif C == "inde":
        k = _mat("#f0e6d2" if a < 8 else P[C]["toit"][a - 1], .5, .1, 7, .1, 0 if a < 8 else .5)
        if a == 1: bulbe(x, y, zt, g * .27, k, .6)
        else: _tour([(g * .27, 0), (g * .27, .08)], _mat(P[C]["acc"][a - 1], .6), x, y, zt, 26); bulbe(x, y, zt + .07, g * .25, k, .85); [kiosque(x + s * (w / 2 - .07), y + t * (d / 2 - .07), zt + .03, .075, a) for s, t in ((1, 1), (1, -1), (-1, 1))]
        if lu: _tour([(g * .275, .03), (g * .275, .055)], lu, x, y, zt, 26)
    elif C == "russie":
        if a == 1: croupe(x, y, zt, w, d, g * .55, toit_c(a), .1)
        else:
            m = B.mur(a); boite(x, y, zt, w * .6, d * .6, g * .28, m, .01); boite(x, y, zt + g * .28, w * .34, d * .34, g * .24, m, .01); _tour([(g * .15, 0), (.012, g * .85)], dore() if a < 8 else _mat("#cfe6ea", .25, .05, 5, 0, .6), x, y, zt + g * .52, 8, False); boule(x, y, zt + g * 1.38, .03, dore() if not lu else lu)
            if lu: boite(x, y, zt + g * .22, w * .615, d * .615, .02, lu, 0)
    else:
        if a == 1:  # fort de rondins : pieux taillés en pointe
            m = _mat("#8a6540", .9, .25, 14, .3)
            for n, L, f in ((int(w / .07), w, lambda q: ((x + q, y + d / 2), (x + q, y - d / 2))), (int(d / .07), d, lambda q: ((x + w / 2, y + q), (x - w / 2, y + q)))):
                for k in range(n + 1):
                    for u in f(-L / 2 + L * k / n): e = random.uniform(.13, .17); cylindre((*u, zt - .05), (*u, zt + e), .033, m, n=6); cylindre((*u, zt + e), (*u, zt + e + .06), .033, m, .002, 6)
        elif a in (6, 7) and g > .6:  # château d'eau
            m = B.bois(3); q = (x - w * .22, y - d * .2)
            for s in (-1, 1):
                for t in (-1, 1): cylindre((q[0] + s * .1, q[1] + t * .1, zt), (q[0] + s * .08, q[1] + t * .08, zt + .26), .014, m, n=5)
            _tour([(.15, 0), (.15, .26)], _mat("#8a6540", .85, .25, 9, .2, motif="planche"), *q, zt + .25, 18); _tour([(.18, 0), (.01, .14)], toit_c(a), *q, zt + .5, 18)
        elif lu:
            boite(x, y, zt, w * .72, d * .72, g * .3, B.mur(a), .01); boite(x, y, zt + g * .3, w * .45, d * .45, g * .24, B.mur(a), .01); cylindre((x, y, zt + g * .5), (x, y, zt + g * 1.05), .022, B.fer(), .006)
            for k, e in ((.24, .735), (.48, .465)): boite(x, y, zt + g * k, w * e, d * e, .018, lu, 0)


def arbre_(x, y, h=.8, z=0):
    r = random.Random(int((x * 31 + y * 17) * 100)); br = _mat("#6a4a34", .95, .3, 18, .5)
    if C == "inde": return _palmier(x, y, h, z)
    if C == "russie":  # sapin
        H = h * 1.35; cylindre((x, y, z), (x, y, z + H * .9), .03, br, .01, 8); l = []
        for k in range(1500):
            t = r.random() ** .7; q = r.uniform(0, 6.283); R = (1 - t) * H * .30 * (.75 + .25 * ((t * 7) % 1 < .5)); zz = z + H * (.16 + .84 * t)
            l.append(((x + R * .25 * math.cos(q), y + R * .25 * math.sin(q), zz + .05), (x + R * math.cos(q), y + R * math.sin(q), zz - .05), .03))
        brins(l, _mat("#2f5a3a", .85, .4, 9, 0))
    elif C == "chine":  # bambous
        ve = _mat("#7fa03a", .6, .2, 20, .1); l = []
        for k in range(9):
            q, R = r.uniform(0, 6.283), r.uniform(.02, .16); a = (x + R * math.cos(q), y + R * math.sin(q), z); H = h * r.uniform(.95, 1.45); b = (a[0] + .12 * math.cos(q), a[1] + .12 * math.sin(q), z + H); cylindre(a, b, .014, ve, .008, 6)
            for j in range(60): t = r.uniform(.4, 1.0); p = tuple(u + (v - u) * t for u, v in zip(a, b)); w = r.uniform(0, 6.283); l.append((p, (p[0] + .13 * math.cos(w), p[1] + .13 * math.sin(w), p[2] - r.uniform(-.02, .08)), .022))
        brins(l, _mat("#6f9a34", .7, .35, 9, 0))
    else:  # cerisier en fleur, ou érable d'automne
        H = h * .95; cylindre((x, y, z), (x + .04, y, z + H * .55), .04, br, .025, 8); pts = []
        for k in range(6):
            q = k * 1.05; c = (x + .04 + H * .2 * math.cos(q) * (k > 0), y + H * .2 * math.sin(q) * (k > 0), z + H * (.88 if k == 0 else r.uniform(.62, .78))); cylindre((x + .03, y, z + H * .45), c, .018, br, .008, 6); R = H * .2
            for j in range(260):
                n = [r.gauss(0, 1) for _ in range(3)]; s = math.sqrt(sum(i * i for i in n)); n = [i / s for i in n]; e = R * r.uniform(.75, 1.05); pts.append((c[0] + e * n[0], c[1] + e * n[1], c[2] + e * n[2] * .8, *n))
        feuilles(pts, _mat("#f0a8bd" if C == "japon" else "#c0662c", .75, .22, 6, 0), .035)


# ------------------------------------------------------------------ l'emblème de la place, à côté du foyer

def embleme(a):
    x, y = 1.2, -1.15
    if C == "japon":  # torii
        m = _mat("#c8402c", .6, .12, 9, .1)
        for s in (-1, 1): cylindre((x, y + s * .26, 0), (x, y + s * .23, .72), .035, m)
        boite(x, y, .54, .05, .62, .045, m, .006); boite(x, y, .7, .08, .76, .06, m, .01); boite(x, y, .76, .1, .84, .035, _mat("#2f2a2a"), .01)
    elif C == "chine":  # lanternes
        for s in (-1, 1):
            cylindre((x, y + s * .24, 0), (x, y + s * .24, .8), .02, B.bois(3)); cylindre((x, y + s * .24, .78), (x + .14, y + s * .24, .78), .014, B.bois(3)); boule(x + .14, y + s * .24, .62, .09, _mat("#e0402a", .6, .1, 9, .05, 0, 1.4), 1, 1, .85, 3)
            for z in (.55, .69): _tour([(.045, 0), (.045, .02)], dore(), x + .14, y + s * .24, z - .01, 12)
    elif C == "inde":  # bassin et portique
        boite(x, y, 0, .5, .7, .07, _mat("#f0dcb4", .8), .01); boite(x, y, .05, .4, .6, .025, _mat("#3f95a8", .08, .1, 5, .05), 0); kiosque(x - .02, y - .45, 0, .13, max(a, 2))
    elif C == "russie":  # puits couvert
        _tour([(.17, 0), (.17, .2)], _mat("#8f8a80", .95, .25, 8, .4, motif="bloc"), x, y, 0, 18)
        for s in (-1, 1): cylindre((x, y + s * .19, 0), (x, y + s * .19, .55), .022, B.bois(3))
        _tour([(.33, 0), (.06, .3)], toit_c(max(a, 1)), x, y, .52, 8, False); bulbe(x, y, .8, .09, bulbe_c(2))
    else:  # éolienne de ranch
        m = B.bois(3) if a < 6 else B.fer()
        for s in (-1, 1):
            for t in (-1, 1): cylindre((x + s * .16, y + t * .16, 0), (x + s * .03, y + t * .03, 1.0), .014, m, n=6)
        for z in (.3, .6): boite(x, y, z, .3 - z * .24, .3 - z * .24, .018, m, 0)
        c = np.array((x + .06, y + .06, 1.04)); v = np.array((-.7071, .7071, 0)); w = np.array((0, 0, 1))
        for k in range(12): t = k * math.pi / 6; q = c + .24 * (math.cos(t) * v + math.sin(t) * w); q2 = c + .24 * (math.cos(t + .3) * v + math.sin(t + .3) * w); objet([V(*c), V(*q), V(*q2)], [(0, 1, 2)], _mat("#d9d6cc", .5, .1, 8, .05, .3))
        objet([V(x - .05, y - .05, 1.0), V(x - .3, y - .3, .94), V(x - .3, y - .3, 1.14)], [(0, 1, 2)], equipe(.7))


def peupler(civ):
    """Remplace les pièces de batiments.py par celles du peuple."""
    global C
    C = civ; p = P[civ]
    B.STYLES[1:] = [dict(mur=p["mur"][i], toit=p["toit"][i], bois=p["bois"] if i < 7 else "#8e979e", acc=p["acc"][i], **({"motif": p["motif"][i]} if p["motif"][i] else {})) for i in range(9)]
    B.mat, B.tour_de, B.masse, B.sphere_dome, B.palmier, B.tuiles, B.murs_pignon = mat_, tour_, masse_, dome_, arbre_, tuiles_, murs_pignon_
    base_mur = B.mur
    if civ in ("chine", "japon", "inde", "russie", "etats_unis"): B.mur = lambda a, k=1.0: _mat(B.STYLES[a]["mur"], .18 if a == 8 else .35 if a == 9 else .9, .1 if a > 7 else .16, 5, .1 if a > 7 else .25, .5 if a == 8 else 0, motif=B.STYLES[a].get("motif"))


TYPES = ("foyer", "hutte", "tour", "atelier", "marche", "chateau", "eglise", "universite", "camp", "depot")

if __name__ == "__main__":
    civs = sys.argv[1].split(","); qui = sys.argv[2].split(",") if len(sys.argv) > 2 else TYPES; ages = [int(q) for q in sys.argv[3].split(",")] if len(sys.argv) > 3 else range(1, 10)
    for civ in civs:
        peupler(civ)
        for t in qui:
            for a in ages:
                if (t in ("marche", "chateau") and a < 2) or (t in ("eglise", "universite") and a not in (3, 5, 8)): continue
                nom, w = f"{t}_{a}_{civ}", list(B.TAILLES[t])
                if os.path.exists(f"/tmp/fiches/{nom}.json") and len(sys.argv) <= 4: continue
                haut = 40 if t in ("foyer", "tour", "chateau", "eglise", "universite") else 24; w[1] += haut; w[3] += haut  # les toits montent plus haut
                random.seed(a * 7 + len(t)); neuf(); bpy.context.scene.cycles.samples = 15
                B.AGE = a; ombre_sol(); getattr(B, t)(a)
                if t not in ("tour", "chateau"): B.decor(3 if t not in ("hutte", "depot") else 2, a)
                if t == "foyer": B.porte_flamme(a); embleme(a)
                cadrer(*w); im, e = separer(*rendre()); ecrire(nom, im)
                if e is not None: ecrire(nom + "_e", e)
                fiche(nom, [*w, 1, 1])
