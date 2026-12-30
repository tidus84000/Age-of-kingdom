#!/usr/bin/env python3
"""Bâtiments des dix âges.  python3 batiments.py [type] [age]"""
import sys
from base import *

STYLES = [
    dict(mur="#8a6a45", toit="#a98a4c", bois="#5f4028", acc="#e6dcc4"),                    # 0 pierre
    dict(mur="#b98d62", toit="#b0935a", bois="#6a472c", acc="#b8763a"),                    # 1 bronze
    dict(mur="#cfc3a8", toit="#a4512f", bois="#6a472c", acc="#e6dcc8", motif="bloc"),       # 2 fer
    dict(mur="#96918a", toit="#5b4a40", bois="#4d3524", acc="#7d7972", motif="bloc"),       # 3 médiéval
    dict(mur="#dcb984", toit="#b4532f", bois="#5a3b27", acc="#f0e6d2"),                     # 4 renaissance
    dict(mur="#96493a", toit="#4b5058", bois="#3f3a36", acc="#d8cdb8", motif="brique"),     # 5 industriel
    dict(mur="#7d7c6c", toit="#5a6048", bois="#4a4a42", acc="#9a9886", motif="panneau"),    # 6 guerres
    dict(mur="#c9c7c0", toit="#8b8e8f", bois="#6b6e70", acc="#b8562f", motif="panneau"),    # 7 atomique
    dict(mur="#31465a", toit="#3a4148", bois="#8e979e", acc="#39d0e8", motif="fenetres"),   # 8 numérique
    dict(mur="#e3e6ea", toit="#c9ced4", bois="#8b939b", acc="#4fd2ff", motif="panneau"),    # 9 spatial
]


def mur(a, k=1.0):  # matière des façades
    s = STYLES[a]
    if a == 8: return mat(s["mur"], .18, .1, 3, .05, .55, motif="fenetres")
    if a == 9: return mat(s["mur"], .35, .04, 5, .08, .15, motif="panneau")
    return mat(s["mur"], .9, .18, 7, .3, motif=s.get("motif"))


def bois(a): return mat(STYLES[a]["bois"], .8, .25, 12, .25, 0 if a < 5 else .5)
def verre(a): return mat("#1b2a38" if a < 8 else "#2b6f8c", .12, .1, 3, 0, .4) if a < 8 else mat("#3fc4ea", .2, .1, 3, 0, 0, 1.6)
def nu(c, **k): return mat(c, **k)
def fer(): return mat("#565b60", .45, .2, 10, .15, .8)


# ------------------------------------------------------------------ éléments

AGE = 0


def palmier(x, y, h=.8, z=0):
    tr = mat("#7a5a3a", .95, .3, 22, .5); p = [(x + .10 * h * (k / 5) ** 2, y - .03 * k / 5, z + h * k / 5) for k in range(6)]
    for u, v in zip(p, p[1:]): cylindre(u, v, .034, tr, .027, 9)
    l, c = [], p[-1]
    for i in range(11):
        a = 2 * math.pi * i / 11 + random.uniform(-.2, .2); L = h * random.uniform(.5, .62); pr = c
        for k in range(1, 8):
            t = k / 7; q = (c[0] + L * t * math.cos(a), c[1] + L * t * math.sin(a), c[2] + L * (.34 * t - .72 * t * t))
            for _ in range(7):
                s = random.random(); m = tuple(u + (v - u) * s for u, v in zip(pr, q))
                for d in (-1, 1): l.append((m, (m[0] - d * math.sin(a) * .11 * (1.15 - t) + math.cos(a) * .05, m[1] + d * math.cos(a) * .11 * (1.15 - t) + math.sin(a) * .05, m[2] - .045), .022))
            pr = q
    brins(l, mat("#6f8a2c", .7, .4, 9, 0))


def massif(x, y, w, d):
    """Parterre bordé de pierre, avec buissons et fleurs."""
    boite(x, y, 0, w + .05, d + .05, .05, mat("#d2bd94", .85, .15, 8, .2), .01); boite(x, y, .03, w, d, .035, mat("#4d3a26", 1), 0); l = []
    for _ in range(int(900 * w * d) + 40):
        u, v = x + random.uniform(-.48, .48) * w, y + random.uniform(-.48, .48) * d; l.append(((u, v, .06), (u + random.gauss(0, .03), v + random.gauss(0, .03), random.uniform(.10, .19)), .035))
    brins(l, mat("#5d8a2c", .8, .4, 9, 0))
    for _ in range(int(160 * w * d) + 6): boule(x + random.uniform(-.45, .45) * w, y + random.uniform(-.45, .45) * d, random.uniform(.13, .19), .018, mat(random.choice(["#e8503a", "#f2c23c", "#f5efe2"]), .6), n=1)


def brasero(x, y, h=.3):
    tour_de([(.05, 0), (.02, .03), (.02, h * .7), (.07, h), (.055, h)], mat("#b58436", .35, .15, 8, .1, .8), x, y, 0, 14); boule(x, y, h + .04, .05, mat("#ff9a2e", lueur=9), 1, 1, 1.6, 2, .5, 3)


def statue(x, y, a):
    """La porteuse de Flamme, emblème du jeu."""
    m = mat("#e6dfd0", .6, .1, 9, .15) if a < 6 else mat("#c99a3e", .3, .12, 8, .05, .9)
    boite(x, y, 0, .32, .32, .2, mat("#b9ab90", .85, .15, 7, .3), .015); tour_de([(.10, 0), (.085, .12), (.055, .26), (.075, .36), (.03, .43)], m, x, y, .2, 16); boule(x, y, .69, .05, m, n=3)
    cylindre((x + .05, y - .05, .58), (x + .10, y - .10, .84), .02, m); boule(x + .10, y - .10, .89, .042, mat("#ffb13a", lueur=8), 1, 1, 1.7, 2, .5, 2)


def decor(t, a, rng=None):
    """Végétation et petits ornements dans les coins libres."""
    r = t / 2 - .16
    if t < 2: return
    if a < 2:
        for _ in range(5): boule(random.choice((-1, 1)) * r, random.uniform(-r, r) * .8, .02, random.uniform(.03, .06), mat("#9b958a", .95, .25, 6, .5), 1, 1, .7, 1, .4, _)
        palmier(-r, -r * .9, .75)
        return
    palmier(-r - .02, r * .92, .7 if t == 2 else .95)
    if a < 8: palmier(r, -r - .02, .8 if t == 2 else 1.05)
    if t == 2: massif(r * .95, r * .98, .32, .22)
    if t == 3:
        massif(-r * .35, r + .02, .62, .2); massif(r + .02, r * .45, .2, .6)


def pave(t):
    """Place en pierre taillée, usée sur les bords."""
    random.seed(int(t * 10)); r = t / 2 + .02; n = int(t / .19); p = 2 * r / n; vs, fs = [], []
    for i in range(n):
        dec = p * .5 if i % 2 else 0
        for j in range(n + 1):
            x0, y0 = -r + i * p, -r + j * p - dec; x1, y1 = x0 + p, min(r, y0 + p); y0 = max(-r, y0)
            if y1 - y0 < .03: continue
            bord = min(i, n - 1 - i, j, n - j) < 1
            if bord and random.random() < .33: continue
            e, h = .007, random.uniform(.008, .020); q = len(vs)
            vs += [V(x0 + e, y0 + e, h), V(x1 - e, y0 + e, h), V(x1 - e, y1 - e, h), V(x0 + e, y1 - e, h), V(x0 + e, y0 + e), V(x1 - e, y0 + e), V(x1 - e, y1 - e), V(x0 + e, y1 - e)]
            fs += [(q, q + 1, q + 2, q + 3), (q, q + 1, q + 5, q + 4), (q + 1, q + 2, q + 6, q + 5), (q + 2, q + 3, q + 7, q + 6), (q + 3, q, q + 4, q + 7)]
    objet(vs, fs, mat({2: "#c4ae84", 3: "#a59b88", 4: "#cfb285", 5: "#a08d78", 6: "#96907f", 7: "#b7b3a8", 8: "#7b8793", 9: "#d5dade"}[AGE], .9, .28, 4.3, .3))


def terre(t):
    """Sol tassé autour du bâtiment, fondu dans l'herbe ; pavé à partir de l'âge du fer."""
    if AGE >= 2 and t >= 2: pave(t)
    r = t / 2
    pts, n = [], 40
    vs = [V(0, 0, .004)] + [V(*(lambda q: (q * math.cos(2 * math.pi * i / n), q * math.sin(2 * math.pi * i / n)))(r * random.uniform(.92, 1.08) * 1.08), .003) for i in range(n)]
    m = mat("#8c7350", 1, .22, 6, .2)
    if "fondu" not in m:
        nt = m.node_tree; b = [x for x in nt.nodes if x.type == "BSDF_PRINCIPLED"][0]
        co = nt.nodes.new("ShaderNodeTexCoord"); ln = nt.nodes.new("ShaderNodeVectorMath"); ln.operation = "LENGTH"
        nt.links.new(co.outputs["Object"], ln.inputs[0])
        no = nt.nodes.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = 3.5
        ad = nt.nodes.new("ShaderNodeMath"); ad.operation = "MULTIPLY_ADD"; nt.links.new(no.outputs[0], ad.inputs[0]); ad.inputs[1].default_value = r * .7; nt.links.new(ln.outputs[1], ad.inputs[2])
        mr = nt.nodes.new("ShaderNodeMapRange"); nt.links.new(ad.outputs[0], mr.inputs[0])
        mr.inputs[1].default_value = r * .95; mr.inputs[2].default_value = r * 1.35; mr.inputs[3].default_value = .85; mr.inputs[4].default_value = 0
        nt.links.new(mr.outputs[0], b.inputs["Alpha"]); m["fondu"] = 1
    objet(vs, [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)], m)


def chaume(x, y, z, r, h, a, couches=4, dense=1.0):
    """Toit conique en paille, couche par couche."""
    c = STYLES[a]["toit"]
    tour_de([(r * .96, -.02), (r * .5, h * .5), (.03, h)], mat(c, .95, .3, 20, .3), x, y, z)
    for k in range(couches):
        t0 = k / couches
        l = []
        for i in range(int(420 * dense * (1 - t0 * .75))):
            an = random.uniform(0, 2 * math.pi)
            r0, z0 = r * (1.03 - t0), h * t0
            r1, z1 = r * max(.02, 1 - t0 - 1.35 / couches), h * min(1, t0 + 1.35 / couches)
            j = random.uniform(-.03, .03)
            l.append(((x + (r0 + j) * math.cos(an), y + (r0 + j) * math.sin(an), z + z0 - .035 - random.random() * .03),
                      (x + r1 * math.cos(an + j), y + r1 * math.sin(an + j), z + z1 + .015), .026))
        brins(l, mat(c, .95, .38, 26, 0, etire=(1, 1, 1.0 + k * .01)))


def pignon(x, y, z, w, d, h, m, deb=.07, axe=0):
    """Toit à deux pans ; axe 0 : faîtage le long de y."""
    if axe: w, d = d, w
    a, b = w / 2 + deb, d / 2 + deb
    e = .035
    def P(u, v, k): return V(x + (v if axe else u), y + (u if axe else v), z + k)
    zz = -deb * h / (w / 2)
    for s in (-1, 1):
        vs = [P(s * a, -b, zz), P(s * a, b, zz), P(0, b, h), P(0, -b, h)]
        vs += [v + Vector((0, 0, e)) for v in vs]
        objet(vs, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m)
    return P


def murs_pignon(x, y, z, w, d, h, m, axe=0):
    if axe:
        vs = [V(x - w / 2, y - d / 2, z), V(x - w / 2, y + d / 2, z), V(x - w / 2, y, z + h), V(x + w / 2, y - d / 2, z), V(x + w / 2, y + d / 2, z), V(x + w / 2, y, z + h)]
    else:
        vs = [V(x - w / 2, y - d / 2, z), V(x + w / 2, y - d / 2, z), V(x, y - d / 2, z + h), V(x - w / 2, y + d / 2, z), V(x + w / 2, y + d / 2, z), V(x, y + d / 2, z + h)]
    objet(vs, [(0, 1, 2), (3, 4, 5)], m)


def tuiles(x, y, z, w, d, h, a, axe=0, deb=.07):
    """Rangées de tuiles ou d'ardoises sur un toit à deux pans."""
    c = STYLES[a]["toit"]
    pignon(x, y, z, w, d, h, mat(c, .85, .3, 9, .3), deb, axe)
    if axe: w, d = d, w
    A, B = w / 2 + deb, d / 2 + deb
    pente = math.hypot(A, h * A / (w / 2)); n = max(4, int(pente / .075)); k = max(4, int(2 * B / .065))
    vs, fs = [], []
    for s in ((1,) if True else (1, -1)):
        for i in range(n):
            u0 = 1 - i / n
            for j in range(k):
                v0 = -B + 2 * B * (j + (.5 if i % 2 else 0)) / k; v1 = min(B, v0 + 2 * B / k * .92)
                up, dn = A * (1 - (i + 1.25) / n), A * u0
                up = max(0, up)
                f = lambda u: h * (1 - u / (w / 2)) + .04
                g = random.uniform(0, .012)
                pts = [(dn * s, v0, f(dn) + .022 + g), (dn * s, v1, f(dn) + .022 + g), (up * s, v1, f(up) + .006), (up * s, v0, f(up) + .006)]
                q = len(vs)
                for u, v, zz in pts: vs.append(V(x + (v if axe else u), y + (u if axe else v), z + zz))
                for u, v, zz in pts[:2]: vs.append(V(x + (v if axe else u), y + (u if axe else v), z + zz - .025))
                fs += [(q, q + 1, q + 2, q + 3), (q, q + 1, q + 5, q + 4)]
    objet(vs, fs, mat(c, .8, .42, 5.3, .1))
    fa = (V(x - B, y, z + h + .05), V(x + B, y, z + h + .05)) if axe else (V(x, y - B, z + h + .05), V(x, y + B, z + h + .05))
    cylindre((x - B, y, z + h + .05) if axe else (x, y - B, z + h + .05), (x + B, y, z + h + .05) if axe else (x, y + B, z + h + .05), .032, mat(c, .8, .3))


def creneaux(x, y, z, w, d, m, pas=.13):
    n = max(2, round(w / pas / 1.0)); k = max(2, round(d / pas))
    for i in range(n):
        if i % 2 == 0:
            for s in (-1, 1): boite(x - w / 2 + w * (i + .5) / n, y + s * (d / 2 - .03), z, w / n, .06, .08, m, .006)
    for i in range(k):
        if i % 2 == 0:
            for s in (-1, 1): boite(x + s * (w / 2 - .03), y - d / 2 + d * (i + .5) / k, z, .06, d / k, .08, m, .006)


def fenetre(a, x, y, z, face, w=.1, h=.15):
    """face : 'x' ou 'y' (les deux façades visibles)."""
    cadre = nu(STYLES[a]["acc"], rug=.8)
    for k, m, e in ((1.35, cadre, .012), (1, verre(a) if a < 8 else verre(a), .02)):
        if face == "x": boite(x, y, z - h * (k - 1) / 2, e * 2, w * k, h * k, m, .003)
        else: boite(x, y, z - h * (k - 1) / 2, w * k, e * 2, h * k, m, .003)


def porte(a, x, y, z, face, w=.17, h=.3):
    m = bois(a) if a < 8 else verre(a)
    arc = a in (2, 3, 4, 5)
    for k, mm, e in ((1.3, nu(STYLES[a]["acc"], rug=.85), .015), (1, m, .028)):
        if face == "x":
            boite(x, y, z, e * 2, w * k, h * (1 + (k - 1) * .5), mm, .004)
            if arc: cylindre((x - e - .003, y, z + h * (1 + (k - 1) * .5)), (x + e + .003, y, z + h * (1 + (k - 1) * .5)), w * k / 2, mm, n=20)
        else:
            boite(x, y, z, w * k, e * 2, h * (1 + (k - 1) * .5), mm, .004)
            if arc: cylindre((x, y - e - .003, z + h * (1 + (k - 1) * .5)), (x, y + e + .003, z + h * (1 + (k - 1) * .5)), w * k / 2, mm, n=20)


def drapeau(x, y, h=1.1, l=.3, z=0):
    cylindre((x, y, z), (x, y, z + h), .017, nu("#6a4a30"))
    boule(x, y, z + h, .03, nu("#caa24a", metal=.8, rug=.35))
    vs, fs, n = [], [], 9
    for i in range(n):
        t = i / (n - 1)
        o = .045 * math.sin(t * 6.5) * t
        for k in (0, 1): vs.append(V(x + t * l * .72 + o, y - t * l * .72 + o, z + h - .04 - k * l * .62 - t * .05))
    for i in range(n - 1): fs.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    objet(vs, fs, equipe(.72), True)


def etendard(x, y, z, face, w=.14, h=.4):
    """Tenture aux couleurs du joueur, sur une façade."""
    if face == "x": boite(x + .025, y, z, .015, w, h, equipe(.66), .003)
    else: boite(x, y + .025, z, w, .015, h, equipe(.72), .003)


def cheminee(x, y, z, h, a, fumee=False):
    m = mur(5) if a == 5 else mat("#a7a59d", .9, .12)
    tour_de([(.085, 0), (.06, h), (.075, h), (.075, h + .04), (.045, h + .04)], m, x, y, z, 16)


def tonneau(x, y, z=0, r=.07):
    tour_de([(r * .8, 0), (r, r * 1.2), (r * .8, r * 2.4)], mat("#7a5532", .8, .2, 14), x, y, z, 14)
    for k in (.5, 1.9): tour_de([(r * .97, 0), (r * .97, .012)], fer(), x, y, z + r * k, 14)


def caisse(x, y, z=0, t=.14, m=None): boite(x, y, z, t, t, t, m or mat("#94703f", .85, .25, 9, .2, motif="planche"), .008, random.uniform(-.3, .3))


def rondins(x, y, n=4, l=.5, r=.045, z0=0):
    m = mat("#6b4a2f", .95, .3, 18, .4)
    k = 0
    for rang in range(n):
        for i in range(n - rang):
            yy = y + (i - (n - rang - 1) / 2) * r * 2; zz = z0 + r + rang * r * 1.75
            cylindre((x - l / 2, yy, zz), (x + l / 2, yy, zz), r, m)
            cylindre((x + l / 2 - .001, yy, zz), (x + l / 2 + .006, yy, zz), r * .88, nu("#c39a63", ech=30))


def roue(x, y, z, r, m, axe="y"):
    vs = [(r, -.02), (r, .02), (r * .8, .02), (r * .8, -.02)]
    n = 20; pts, fs = [], []
    for i in range(n):
        t = 2 * math.pi * i / n
        for rr, e in vs:
            u, w = rr * math.cos(t), rr * math.sin(t)
            pts.append(V(x + (u if axe == "y" else e), y + (e if axe == "y" else u), z + w))
    for i in range(n):
        for j in range(4): fs.append((i * 4 + j, i * 4 + (j + 1) % 4, ((i + 1) % n) * 4 + (j + 1) % 4, ((i + 1) % n) * 4 + j))
    objet(pts, fs, m)
    for i in range(4):
        t = math.pi * i / 4; u, w = r * .85 * math.cos(t), r * .85 * math.sin(t)
        if axe == "y": cylindre((x - u, y, z - w), (x + u, y, z + w), .012, m, n=6)
        else: cylindre((x, y - u, z - w), (x, y + u, z + w), .012, m, n=6)


def sacs(x0, y0, x1, y1, h=3):
    d = math.hypot(x1 - x0, y1 - y0); n = max(2, int(d / .11))
    for k in range(h):
        for i in range(n):
            t = (i + (.5 if k % 2 else 0)) / n
            boule(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, .035 + k * .055, .06, mat("#a3926b", .95, .15, 30, .3), 1.05 if x0 != x1 else .7, 1.05 if y0 != y1 else .7, .55)


def sphere_dome(x, y, z, r, m, k=1.0, n=32):
    tour_de([(r * math.cos(t * math.pi / 2 / 10), r * k * math.sin(t * math.pi / 2 / 10)) for t in range(10)] + [(.002, r * k)], m, x, y, z, n)


def voute(x, y, z, w, d, h, m, axe=0):
    """Hangar en demi-cylindre."""
    n = 14; vs, fs = [], []
    for i in range(n + 1):
        t = math.pi * i / n; u, k = w / 2 * math.cos(t), h * math.sin(t)
        for v in (-d / 2, d / 2): vs.append(V(x + (v if axe else u), y + (u if axe else v), z + k))
    for i in range(n): fs.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    fs += [tuple(2 * i for i in range(n + 1)), tuple(2 * i + 1 for i in range(n + 1))]
    o = objet(vs, fs, m, True); md = o.modifiers.new("e", "EDGE_SPLIT"); md.split_angle = .6
    for i in range(int(d / .14)):
        v = -d / 2 + d * (i + .5) / int(d / .14)
        pts = [(x + (v if axe else w / 2 * 1.02 * math.cos(t)), y + (w / 2 * 1.02 * math.cos(t) if axe else v), z + h * 1.02 * math.sin(t)) for t in [math.pi * j / 10 for j in range(11)]]
        for p, q in zip(pts, pts[1:]): cylindre(p, q, .012, m, n=5)


def masse(a, x, y, w, d, h, toit=None, axe=0, hr=None, portes="y", fen=True, z=0):
    """Un corps de bâtiment dans le style de l'âge a."""
    s = STYLES[a]
    if a == 0:
        r = min(w, d) / 2
        tour_de([(r * .88, 0), (r * .9, h)], mat(s["mur"], .95, .3, 16, .35, etire=(1, 1, .2)), x, y, z)
        for i in range(18):
            t = 2 * math.pi * i / 18
            cylindre((x + r * .9 * math.cos(t), y + r * .9 * math.sin(t), z), (x + r * .9 * math.cos(t), y + r * .9 * math.sin(t), z + h), .022, bois(0), n=6)
        chaume(x, y, z + h, r * 1.22, hr or r * 1.35, 0)
        for i in range(3):
            t = 2.1 * i; cylindre((x, y, z + h + (hr or r * 1.35) - .08), (x + .09 * math.cos(t), y + .09 * math.sin(t), z + h + (hr or r * 1.35) + .13), .014, bois(0), n=6)
        if portes:
            boite(x, y + r * .88, z, .2, .08, h * .95, mat("#1d130c"), 0)
            etendard(x - .02, y + r * .92, z + h * .25, "y", .12, h * .75)
        return
    m = mur(a)
    boite(x, y, z, w, d, h, m, .012 if a != 1 else .03)
    if a in (2, 3, 4, 5): boite(x, y, z, w + .05, d + .05, .06, mat(s["acc"], .9, .2, 9, .3), .01)
    if a == 3 and h > .4:   # colombages
        for u in np.arange(-w / 2, w / 2 + .01, w / max(2, round(w / .25))): boite(x + u, y + d / 2, z + h * .5, .03, .03, h * .5, bois(3), .003)
        for u in np.arange(-d / 2, d / 2 + .01, d / max(2, round(d / .25))): boite(x + w / 2, y + u, z + h * .5, .03, .03, h * .5, bois(3), .003)
        for k in (.5, .97): boite(x, y + d / 2, z + h * k, w, .035, .03, bois(3), .003); boite(x + w / 2, y, z + h * k, .035, d, .03, bois(3), .003)
    if fen and a not in (0, 8):
        n = max(1, int(w / .3)); k = max(1, int(d / .3))
        et = max(1, int(h / .42))
        for e in range(et):
            zz = z + h * (e + .5) / et - .04
            for i in range(n):
                u = x - w / 2 + w * (i + .5) / n
                if not (portes and "y" in portes and e == 0 and abs(u - x) < .16): fenetre(a, u, y + d / 2, zz, "y")
            for i in range(k):
                u = y - d / 2 + d * (i + .5) / k
                if not (portes and "x" in portes and e == 0 and abs(u - y) < .16): fenetre(a, x + w / 2, u, zz, "x")
    if portes and "y" in portes: porte(a, x, y + d / 2, z, "y", h=min(.3, h * .72))
    if portes and "x" in portes: porte(a, x + w / 2, y, z, "x", h=min(.3, h * .72))
    if a in (1, 2, 4, 5):   # corniche et chaînes d'angle
        orne = mat({1: "#c9803a", 2: "#d9a848", 4: "#f3e4c2", 5: "#d8c39a"}[a], .45, .12, 9, .1, .6 if a < 3 else 0)
        boite(x, y, z + h - .055, w + .035, d + .035, .04, orne, .006)
        for sx, sy in ((1, 1), (1, -1), (-1, 1)): boite(x + sx * w / 2, y + sy * d / 2, z, .07, .07, h - .05, mat(s["acc"] if a != 1 else "#d2a676", .85, .15, 8, .25), .01)
        if a == 1 and w > .6:   # frise émaillée aux couleurs du peuple
            boite(x, y + d / 2 + .012, z + h - .15, w * .96, .01, .07, equipe(.62, .35), 0); boite(x + w / 2 + .012, y, z + h - .15, .01, d * .96, .07, equipe(.55, .35), 0)
    zt = z + h
    t = toit or ("terrasse" if a in (1, 6, 7, 8, 9) else "tuiles")
    if t == "tuiles":
        hh = hr or (min(w, d) if False else (d if axe else w)) * .42
        murs_pignon(x, y, zt, w, d, hh, m, axe); tuiles(x, y, zt, w, d, hh, a, axe)
    elif t == "terrasse":
        e = .05
        for sx, sy, ww, dd in ((0, 1, w + .04, e), (0, -1, w + .04, e), (1, 0, e, d + .04), (-1, 0, e, d + .04)):
            boite(x + sx * w / 2, y + sy * d / 2, zt - .02, ww, dd, .09, mat(s["mur"] if a == 1 else s["acc"] if a == 6 else s["toit"], .7, .12, 8, .15), .008)
        boite(x, y, zt, w - .04, d - .04, .02, mat("#a08259" if a == 1 else s["toit"], .95, .2, 6, .2), 0)
        if a == 1:
            for i in range(int(w / .16)): cylindre((x - w / 2 + .08 + i * .16, y + d / 2 - .02, zt - .07), (x - w / 2 + .08 + i * .16, y + d / 2 + .07, zt - .07), .02, bois(1), n=7)
            for i in range(int(d / .16)): cylindre((x + w / 2 - .02, y - d / 2 + .08 + i * .16, zt - .07), (x + w / 2 + .07, y - d / 2 + .08 + i * .16, zt - .07), .02, bois(1), n=7)
        if a in (7, 8) and w > .5:
            boite(x - w * .2, y - d * .15, zt, .2, .16, .09, fer(), .01); boite(x + w * .1, y - d * .2, zt, .12, .12, .06, mat("#d7dadd"), .01)
        if a == 8:
            for e in (.0, .5):
                lu = mat(s["acc"], .4, 0, 3, 0, 0, 5)
                boite(x, y + d / 2 + .006, z + h * e + (.02 if e == 0 else 0), w, .012, .018, lu, 0); boite(x + w / 2 + .006, y, z + h * e + (.02 if e == 0 else 0), .012, d, .018, lu, 0)
        if a == 9:
            lu = mat(s["acc"], .4, 0, 3, 0, 0, 5)
            boite(x, y + d / 2 + .008, zt - .1, w * .9, .012, .025, lu, 0); boite(x + w / 2 + .008, y, zt - .1, .012, d * .9, .025, lu, 0)
    elif t == "voute":
        voute(x, y, zt, d if axe else w, w if axe else d, hr or .3, mat(s["toit"], .6, .2, 6, .15, .3), axe)
    elif t == "creneaux":
        creneaux(x, y, zt, w + .06, d + .06, m); boite(x, y, zt - .05, w + .08, d + .08, .06, m, .008)


def palmier_antenne(x, y, z, h=.6):
    cylindre((x, y, z), (x, y, z + h), .014, fer(), .006)
    for k in (.5, .7, .88): cylindre((x - .07, y + .07, z + h * k), (x + .07, y - .07, z + h * k), .006, fer(), n=5)
    boule(x, y, z + h, .02, mat("#ff4030", lueur=6))


def parabole(x, y, z, r=.2):
    v = vide(x, y, z + r * .9); v.rotation_euler = V(.55, .55, 1).to_track_quat("Z", "Y").to_euler()
    cylindre((x, y, z), (x, y, z + r), .03, fer())
    o = tour_de([(.01, 0), (r * .5, r * .1), (r * .85, r * .3), (r, r * .48), (r * .97, r * .48), (r * .82, r * .33), (.02, .03)], mat("#dfe3e6", .5, .06), n=26); o.parent = v
    o = cylindre((0, 0, 0), (0, 0, r * .75), .008, fer()); o.parent = v


# ------------------------------------------------------------------ bâtiments

def hutte(a):
    terre(2)
    if a == 0:
        masse(0, -.05, -.05, 1.05, 1.05, .34); tonneau(.62, .55); rondins(.55, -.55, 2, .4)
    elif a in (1, 6, 7):
        masse(a, -.18, -.12, 1.0, 1.05, .46 if a == 1 else .5); masse(a, .42, .28, .55, .6, .32 if a == 1 else .85 if a == 7 else .3, portes="x")
        if a == 1: tonneau(-.3, .68, 0, .08); boite(-.2, -.2, .5, .5, .4, .02, equipe(.7))
        else: etendard(-.18 + .5, -.3, .15, "x", .2, .3)
    elif a in (2, 3, 4, 5):
        masse(a, -.12, 0, .95, 1.25, .48 if a < 5 else .72, axe=0); masse(a, .52, .3, .45, .6, .34, axe=1, portes="x")
        etendard(-.4, .625, .16, "y", .12, .28); etendard(.36, -.4, .15, "x", .12, .28)
        if a > 2: cheminee(-.3, -.35, .6, .5 if a < 5 else .7, a)
    elif a == 8:
        masse(8, -.2, -.2, .75, .75, 1.35); masse(8, .38, .3, .55, .6, .6, portes="x"); boite(-.2, .2, .1, .14, .02, 1.1, equipe(.7))
    else:
        sphere_dome(-.12, -.12, .12, .62, mat("#e9ecef", .3, .04, 5, .05, .1, motif="panneau")); tour_de([(.66, 0), (.66, .14)], mat("#9aa3ab", .5), -.12, -.12)
        tour_de([(.665, .05), (.665, .08)], mat("#4fd2ff", lueur=5), -.12, -.12); tour_de([(.45, .5), (.42, .56)], equipe(.8, .4), -.12, -.12)
        boite(.5, .3, 0, .4, .36, .32, mur(9), .05); porte(9, .7, .3, 0, "x")


def foyer(a):
    terre(3)
    if a == 0:
        masse(0, -.05, -.1, 1.9, 1.9, .55, hr=1.35, portes="y")
        for s in (-1, 1):
            p = [(s * .28 - .05, .98, 0), (s * .42 - .05, 1.1, .3), (s * .36 - .05, 1.08, .62), (s * .1 - .05, 1.02, .86)]
            for i, (u, v) in enumerate(zip(p, p[1:])): cylindre(u, v, .055 - i * .014, nu("#e9dfc8", rug=.5), .041 - i * .014)
        tour_de([(.2, 0), (.22, .06), (.14, .06), (.12, .02)], mat("#77746e", .95, .3, 8, .5), 1.0, .85); boule(1.0, .85, .09, .08, mat("#ff8a2a", lueur=5), bosse=.6)
        drapeau(-1.15, .9, 1.3, .42); rondins(1.0, -.8, 3, .5)
    elif a == 1:
        for i, (t, h) in enumerate([(2.3, .4), (1.6, .42), (.95, .42)]): masse(1, -.1, -.1, t, t, h, z=sum((.4, .42, .42)[:i]), portes="y" if i in (0, 2) else None, fen=i == 0)
        for i in range(8): boite(-.1, 1.08 + .36 - i * .045, 0, .5, .09, .05 * (i + 1), mat("#c8a276", .9, .15), .004)
        for s in (-1, 1): etendard(s * .75 - .1, 1.06, .03, "y", .2, .34); etendard(1.06, s * .65 - .1, .03, "x", .2, .34)
        drapeau(-.1, -.1, .75, .4, 1.24)
    elif a == 2:
        for i in range(3): boite(-.05, -.05, i * .06, 2.5 - i * .14, 2.3 - i * .14, .06, mat("#d9d1bd", .85, .12, 6, .2), .006)
        boite(-.05, -.1, .18, 1.5, 1.45, .8, mur(2)); porte(2, -.05, .63, .18, "y", .26, .46)
        co = mat("#e9e2d0", .7, .08, 8, .1)
        pos = [(-.95 + i * .3, .95) for i in range(7)] + [(.9, -1.0 + i * .325) for i in range(6)]
        for x, y in pos: tour_de([(.075, 0), (.06, .04), (.052, .1), (.045, .72), (.07, .78), (.07, .8)], co, x - .02, y - .02, .18, 14)
        boite(-.05, -.05, .98, 2.05, 2.1, .1, co); murs_pignon(-.05, -.05, 1.08, 2.0, 2.05, .5, co); tuiles(-.05, -.05, 1.08, 2.0, 2.05, .5, 2)
        for s in (-1, 1): etendard(s * .55 - .05, .63, .3, "y", .2, .5)
        drapeau(1.15, 1.1, 1.0, .4)
    elif a == 3:
        masse(3, -.15, -.15, 1.35, 1.35, 1.0, "creneaux", portes="y"); masse(3, -.15, -.15, .8, .8, 1.5, "tuiles", portes=None, hr=.55)
        for x, y in ((.72, .72), (.72, -.95), (-.95, .72)):
            tour_de([(.3, 0), (.27, .1), (.27, 1.2), (.33, 1.25), (.33, 1.42)], mur(3), x, y, 0, 22); tour_de([(.38, 0), (.02, .62)], mat("#4b5a6b", .7, .3, 12, .3), x, y, 1.4, 22); boule(x, y, 2.03, .03, nu("#caa24a", metal=.8))
        for u in (.0,): boite(.72, -.1, 0, .16, 1.4, .72, mur(3)); creneaux(.72, -.1, .72, .2, 1.4, mur(3)); boite(-.1, .72, 0, 1.4, .16, .72, mur(3)); creneaux(-.1, .72, .72, 1.4, .2, mur(3)); porte(3, -.1, .8, 0, "y", .32, .38)
        for s in (-1, 1): etendard(-.1 + s * .4, .8, .2, "y", .17, .42); etendard(.8, -.1 + s * .35, .2, "x", .17, .42)
        drapeau(-.15, -.15, .5, .36, 2.0)
    elif a == 4:
        masse(4, -.1, -.1, 2.0, 1.1, .85, axe=1, hr=.32); masse(4, -.1, .15, .9, 1.7, 1.0, hr=.36)
        tour_de([(.42, 0), (.42, .34), (.46, .34), (.46, .4)], mat("#ecdfc4", .8, .1), -.1, -.15, 1.18, 28); sphere_dome(-.1, -.15, 1.58, .42, mat("#4f8a7c", .5, .18, 6, .1, .4), 1.15)
        tour_de([(.09, 0), (.09, .16), (.11, .17), (.01, .33)], mat("#ecdfc4"), -.1, -.15, 2.04, 14)
        for s in (-1, 1): etendard(-.1 + s * .3, 1.0, .35, "y", .15, .5)
        etendard(.9, -.1, .25, "x", .2, .5); drapeau(1.05, 1.0, 1.0, .38)
    elif a == 5:
        masse(5, -.2, -.1, 2.0, 1.2, .95, axe=1, hr=.42); masse(5, .1, .35, .7, 1.1, 1.05, hr=.34)
        boite(-.95, .45, 0, .5, .5, 1.75, mur(5)); boite(-.95, .45, 1.75, .58, .58, .08, mat("#d8cdb8")); tour_de([(.4, 0), (.02, .65)], mat("#4b5058", .7, .3, 12, .3), -.95, .45, 1.83, 4)
        for f, p in (("y", (-.95, .7)), ("x", (-.7, .45))):
            a0 = (p[0], p[1], 1.45); d = (0, .03, 0) if f == "y" else (.03, 0, 0)
            cylindre(a0, tuple(u + v for u, v in zip(a0, d)), .15, mat("#f2ead6", lueur=.4), n=24)
        for s in (-1, 1): etendard(.1 + s * .22, .9, .4, "y", .12, .5)
        etendard(.8, -.35, .3, "x", .2, .5); cheminee(.55, -.45, 1.0, .75, 5); cheminee(.3, -.5, 1.0, .75, 5)
    elif a == 6:
        masse(6, -.15, -.15, 1.9, 1.6, .7, portes="xy"); masse(6, -.35, -.3, 1.0, .9, .5, z=.75, portes=None)
        sacs(.2, 1.15, 1.2, 1.15); sacs(1.2, .2, 1.2, 1.1); palmier_antenne(-.7, -.6, 1.25, .95); parabole(-.1, -.2, 1.28, .2)
        etendard(.8, -.55, .12, "x", .3, .42); etendard(-.7, .65, .12, "y", .3, .42); drapeau(1.1, -.95, 1.35, .45)
    elif a == 7:
        masse(7, -.1, .1, 2.2, 1.5, .5, portes="xy"); masse(7, -.4, -.35, .85, .75, 2.0, portes=None); boite(-.4, .035, .55, .5, .02, 1.3, equipe(.7))
        parabole(.55, -.1, .55, .34); palmier_antenne(-.4, -.35, 2.05, .6); drapeau(1.15, 1.1, 1.0, .4)
    elif a == 8:
        masse(8, -.45, -.45, .85, .85, 2.35); masse(8, .45, -.35, .7, .7, 1.6, portes=None); masse(8, -.1, .5, 1.9, .8, .5, portes="xy")
        boite(-.45, -.01, .6, .35, .02, 1.5, equipe(.75, .3)); boite(.81, -.35, .6, .02, .3, .8, equipe(.75, .3)); palmier_antenne(-.45, -.45, 2.4, .5)
        for i in range(3): boite(-.7 + i * .5, .5, .56, .4, .55, .02, mat("#16263f", .15, .1, 4, 0, .5, motif="panneau"), 0, 0)
    else:
        blanc = mat("#e9ecef", .3, .04, 5, .05, .1, motif="panneau"); lu = mat("#4fd2ff", lueur=5)
        tour_de([(1.35, 0), (1.3, .16), (1.15, .2)], mat("#8d959d", .5, .1), 0, 0, 0, 40); tour_de([(1.31, .1), (1.31, .13)], lu, 0, 0, .02, 40)
        sphere_dome(0, 0, .18, .88, blanc, .95, 40); tour_de([(.9, 0), (.9, .1)], equipe(.8, .4), 0, 0, .2, 40); tour_de([(.62, 0), (.58, .06)], lu, 0, 0, .78, 40)
        tour_de([(.2, 0), (.1, .5), (.05, 1.2), (.005, 1.7)], blanc, 0, 0, .95, 20); tour_de([(.3, 0), (.34, .03), (.3, .06)], lu, 0, 0, 1.6, 30)
        for t in (.3, 1.27, 2.6, 5.2):
            x, y = 1.05 * math.cos(t), 1.05 * math.sin(t); tour_de([(.22, 0), (.22, .3)], blanc, x, y, .15, 20); sphere_dome(x, y, .45, .22, equipe(.8, .35), .8, 20)


def porte_flamme(a):
    if a >= 1: statue(1.36, 1.36, a)


def ruine(t):
    """Décombres noircis laissés par un bâtiment détruit."""
    random.seed(t * 3); terre(t); r = t / 2 - .1; no = mat("#2a231d", 1, .4, 5, .6); pi = mat("#7d7263", .95, .35, 6, .5); bo = mat("#33251b", .95, .4, 12, .5)
    for i in range(16 * t):
        x, y = random.gauss(0, r * .45), random.gauss(0, r * .45); s = random.uniform(.05, .15); boite(x, y, 0, s * 1.5, s, s * random.uniform(.5, 1.3), random.choice((no, pi, pi)), .012, random.uniform(0, 3))
    for i in range(5 * t):
        x, y, q = random.gauss(0, r * .5), random.gauss(0, r * .5), random.uniform(0, 6.28); cylindre((x, y, .04), (x + .45 * math.cos(q), y + .45 * math.sin(q), random.uniform(.1, .42)), .028, bo, n=7)
    for i in range(3 * t): boule(random.gauss(0, r * .4), random.gauss(0, r * .4), .05, .04, mat("#ff6a1e", lueur=5), 1, 1, .6, 1, .5, i)
    for x, y in ((-r, -r * .4), (-r * .3, -r)): boite(x, y, 0, .3, .1, .35, pi, .02)


# --- remparts : tronçon le long de x, le long de y, et tourelle d'angle ou d'extrémité

def _pan(a, x, y, w, d, axe):
    L = (lambda u, v: (x + u, y + v)) if axe == "x" else (lambda u, v: (x + v, y + u))
    D = (lambda u, v: (u, v)) if axe == "x" else (lambda u, v: (v, u))
    if a <= 1:
        for i in range(8):
            u = -.5 + (i + .5) / 8; h = random.uniform(.50, .58); p = L(u, 0); cylindre((*p, 0), (*p, h), .064, bois(a), n=9); cylindre((*p, h), (*p, h + .13), .064, mat("#c39a63", .85, .2, 20, .2), .004, n=9)
        for z in (.16, .40): p, q = L(-.5, .07), L(.5, .07); cylindre((*p, z), (*q, z), .022, bois(a), n=6)
    elif a <= 5:
        boite(x, y, 0, *D(1.0, .30), .52, mur(a), .004); boite(x, y, .50, *D(1.0, .38), .05, mat(STYLES[a]["acc"], .85, .15, 8, .25), .004)
        for i in range(4):
            for v in (-.155, .155): p = L(-.375 + i * .25, v); boite(*p, .55, *D(.15, .07), .12, mur(a), .008)
    elif a <= 7:
        boite(x, y, 0, *D(1.0, .24), .58, mat("#a5a193", .9, .15, 5, .3, motif="panneau"), .012); boite(x, y, 0, *D(1.0, .40), .1, mat("#8d897c", .9), .02)
        for v in (-.06, .06):
            for i in range(9): u = -.5 + i / 9; p, q = L(u, v), L(u + 1 / 9, v + .02 * (-1) ** i); cylindre((*p, .68), (*q, .70), .008, fer(), n=4)
        for u in (-.25, .25): p = L(u, 0); cylindre((*p, .56), (*p, .74), .014, fer(), n=5)
    else:
        c = STYLES[a]["acc"]; boite(x, y, 0, *D(1.0, .28), .14, mat("#59646e" if a == 8 else "#dfe3e8", .4, .06, 5, .05, .4), .015)
        for z in ((.24, .36, .48, .60) if a == 8 else (.20, .28, .36, .44, .52, .60, .68)): p, q = L(-.5, 0), L(.5, 0); cylindre((*p, z), (*q, z), .012 if a == 8 else .02, mat(c, lueur=6), n=5)


def _bastion(a, x, y, h=.80, r=.30):
    if a <= 1:
        for i in range(11): t = 2 * math.pi * i / 11; p = (x + r * .8 * math.cos(t), y + r * .8 * math.sin(t)); cylindre((*p, 0), (*p, h), .075, bois(a), n=9); cylindre((*p, h), (*p, h + .12), .075, mat("#c39a63", .85), .004, n=9)
    elif a <= 5:
        if a in (3, 4): tour_de([(r * 1.12, 0), (r, .1), (r, h), (r * 1.18, h + .05), (r * 1.18, h + .1)], mur(a), x, y, 0, 24); [boite(x + r * 1.05 * math.cos(t), y + r * 1.05 * math.sin(t), h + .09, .1, .09, .1, mur(a), .008, t) for t in [2 * math.pi * i / 8 for i in range(8)]]
        else: boite(x, y, 0, r * 2, r * 2, h, mur(a), .008); boite(x, y, h, r * 2.2, r * 2.2, .06, mat(STYLES[a]["acc"], .85), .006); creneaux(x, y, h + .06, r * 2.2, r * 2.2, mur(a))
        tour_de([(r * 1.02, 0), (r * 1.02, .07)], equipe(.66), x, y, h * .72, 24) if a in (3, 4) else etendard(x, y + r, h * .35, "y", .2, .32)
    elif a <= 7: boite(x, y, 0, r * 1.9, r * 1.9, h, mat("#a5a193", .9, .15, 5, .3, motif="panneau"), .03); boite(x, y, h, r * 2.1, r * 2.1, .08, equipe(.6), .02)
    else: tour_de([(r * .9, 0), (r * .7, .1), (r * .45, .2), (r * .4, h), (r * .6, h + .08)], mat("#59646e" if a == 8 else "#dfe3e8", .4, .06, 5, .05, .4), x, y, 0, 22); boule(x, y, h + .14, .09, mat(STYLES[a]["acc"], lueur=6), n=3); tour_de([(r * .62, 0), (r * .62, .05)], equipe(.8, .4), x, y, h * .6, 22)


def mur_x(a): _pan(a, 0, 0, 1, .3, "x")
def mur_y(a): _pan(a, 0, 0, 1, .3, "y")
def mur_t(a): _bastion(a, 0, 0)


def _porte(a, axe):
    L = (lambda u, v: (u, v)) if axe == "x" else (lambda u, v: (v, u)); D = (lambda u, v: (u, v)); D = D if axe == "x" else (lambda u, v: (v, u))
    for u in (-.40, .40):
        p = L(u, 0)
        if a <= 1: cylindre((*p, 0), (*p, .95), .09, bois(a), n=10); cylindre((*p, .95), (*p, 1.08), .09, mat("#c39a63", .85), .004, n=10)
        elif a <= 7: boite(*p, 0, .24, .40, .92, mur(a) if a <= 5 else mat("#a5a193", .9, .15, 5, .3), .01) if axe == "x" else boite(*p, 0, .40, .24, .92, mur(a) if a <= 5 else mat("#a5a193", .9, .15, 5, .3), .01); boite(*p, .92, .30, .46, .06, mat(STYLES[a]["acc"], .8), .008) if axe == "x" else boite(*p, .92, .46, .30, .06, mat(STYLES[a]["acc"], .8), .008)
        else: boite(*p, 0, .18, .18, 1.0, mat("#59646e" if a == 8 else "#dfe3e8", .4, .06, 5, .05, .4), .03); boule(*p, 1.05, .07, mat(STYLES[a]["acc"], lueur=6), n=3)
    if a <= 1: p, q = L(-.5, 0), L(.5, 0); cylindre((*p, .86), (*q, .86), .06, bois(a)); boite(0, 0, .66, *D(.5, .05), .2, equipe(.66), .005)
    elif a <= 7: boite(0, 0, .70, *D(.62, .36), .24, mur(a) if a <= 5 else mat("#a5a193", .9), .01); boite(0, 0, .94, *D(.62, .40), .05, equipe(.66), .008)
    else: boite(0, 0, .90, *D(.72, .12), .1, equipe(.8, .4), .02)
    if a <= 5: boite(0, 0, 0, *D(.56, .07), .66, mat("#6a4628", .85, .25, 9, .2, motif="planche"), .005); [boite(0, 0, z, *D(.56, .09), .035, fer(), .004) for z in (.16, .44)]
    elif a <= 7: boite(0, 0, .0, *D(.56, .05), .66, mat("#50555a", .5, .15, 8, .1, .7, motif="tole"), .004); [boite(*L(-.2 + k * .2, 0), .28, *D(.09, .06), .1, mat("#e0a82e", .6), 0) for k in range(3)]
    else: [cylindre((*L(-.32, 0), z), (*L(.32, 0), z), .016, equipe(1.0), n=6) for z in (.16, .32, .48, .64)]


def porte_x(a): _porte(a, "x")
def porte_y(a): _porte(a, "y")


def depot(a):
    terre(2)
    if a <= 4:
        m, h = bois(a), .55
        for x in (-.72, .72):
            for y in (-.62, .62): cylindre((x, y, 0), (x, y, h + (.12 if x < 0 else 0)), .04, m)
        rondins(-.3, -.25, 4, .55); 
        for x, y, c in ((.2, .35, "#a02638"), (.45, .15, "#c9a24a"), (.48, .45, "#7d8a3c")):
            tour_de([(.1, 0), (.14, .15), (.12, .15)], mat("#8f6a3c", .9, .3, 24, .4), x, y, 0, 16)
            for i in range(14): boule(x + random.uniform(-.08, .08), y + random.uniform(-.08, .08), .16 + random.uniform(0, .03), .032, nu(c, rug=.5), n=1)
        for i in range(7): boule(-.35 + random.uniform(-.2, .2), .45 + random.uniform(-.12, .12), .06 + .03 * (i % 3), .09, mat("#8d8c88", .95, .25, 6, .5), 1.2, 1, .8, 2, .5, i)
        if a <= 1:
            c = STYLES[a]["toit"]; l = []
            vs = [V(-.9, -.8, h + .22), V(-.9, .8, h + .22), V(.95, .8, h - .06), V(.95, -.8, h - .06)]
            objet(vs + [v + Vector((0, 0, .04)) for v in vs], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat(c, .95, .3, 20, .3))
            for i in range(1500):
                x = random.uniform(-.92, .75); y = random.uniform(-.83, .83); f = lambda u: h + .26 - (u + .9) * .151
                l.append(((x, y, f(x) + .02), (x + .28, y + random.uniform(-.03, .03), f(x + .28) + .012), .026))
            brins(l, mat(c, .95, .4, 26, 0)); boite(.0, 0, h + .145, .16, 1.62, .012, equipe(.7), 0)
        else:
            tuiles(0, 0, h + .02, 1.5, 1.35, .4, a, axe=0); murs_pignon(0, 0, h + .02, 1.45, 1.35, .4, bois(a)); etendard(.0, .66, h - .28, "y", .5, .26)
        tonneau(.8, .82, 0, .09)
    elif a <= 7:
        masse(a, -.2, -.2, 1.25, 1.25, .5, "tuiles" if a == 5 else "voute", portes=None, axe=1, hr=.3); boite(-.2, .43, 0, .55, .02, .38, nu("#3a3733"), 0); etendard(.42, -.2, .12, "x", .3, .32)
        for x, y in ((.65, .3), (.65, .52), (.45, .68), (.18, .68)): caisse(x, y, 0, .2)
        caisse(.64, .41, .2, .18); tonneau(-.6, .72, 0, .09); tonneau(-.42, .74, 0, .09)
    else:
        cs = [equipe(.7, .5), mat("#c9ced4", .5, .1, 4, .1, .3, motif="tole"), mat("#d98b2f" if a == 8 else "#3d9fc4", .5, .1, 4, .1, .3, motif="tole")]
        for i, (x, y, z) in enumerate([(-.4, -.45, 0), (-.4, .0, 0), (.45, -.45, 0), (-.4, -.45, .32), (-.4, 0, .32), (.45, 0, 0), (-.4, -.45, .64)]): boite(x, y, z, .75, .36, .31, cs[i % 3], .012)
        masse(a, .3, .6, .7, .4, .36, portes="x")
        for x in (-.85, .9): cylindre((x, -.25, 0), (x, -.25, 1.25), .035, fer())
        boite(0, -.25, 1.22, 1.85, .09, .09, mat("#e0a82e", .5), .01); cylindre((.2, -.25, .75), (.2, -.25, 1.22), .008, fer())


def camp(a):
    terre(3)
    random.seed(a)
    r = 1.28
    if a <= 2:   # palissade
        for i in range(22):
            t = -r + 2 * r * i / 21
            for x, y in ((t, -r), (-r, t)):
                h = random.uniform(.5, .6); cylindre((x, y, 0), (x, y, h), .055, bois(a), n=8); cylindre((x, y, h), (x, y, h + .1), .055, nu("#b98f5e"), .004, n=8)
    elif a <= 4:
        for x, y, w, d in ((0, -r, 2.6, .14), (-r, 0, .14, 2.6)): boite(x, y, 0, w, d, .55, mur(a)); creneaux(x, y, .55, w, d + .02, mur(a))
    else:
        for i in range(12):
            t = -r + 2 * r * i / 11
            for x, y in ((t, -r), (-r, t)): cylindre((x, y, 0), (x, y, .45), .018, fer(), n=6)
        for z in (.15, .3, .43): cylindre((-r, -r, z), (r, -r, z), .007, fer(), n=4); cylindre((-r, -r, z), (-r, r, z), .007, fer(), n=4)
    if a <= 1:   # tentes
        for x, y, k in ((-.45, -.45, 1.1), (.55, -.6, .75)):
            vs = [V(x - .45 * k, y - .5 * k), V(x + .45 * k, y - .5 * k), V(x + .45 * k, y + .5 * k), V(x - .45 * k, y + .5 * k), V(x, y - .5 * k, .8 * k), V(x, y + .5 * k, .8 * k)]
            objet(vs, [(0, 3, 5, 4), (1, 2, 5, 4), (0, 1, 4), (2, 3, 5)], equipe(.6)); objet([V(x - .13 * k, y + .505 * k), V(x + .13 * k, y + .505 * k), V(x, y + .505 * k, .5 * k)], [(0, 1, 2)], nu("#1d130c"))
            for s in (-1, 1): cylindre((x + s * .06, y + .5 * k, .72 * k), (x - s * .1, y + .5 * k, .92 * k), .014, bois(a), n=6)
    elif a <= 5:
        masse(a, -.35, -.5, 1.5, .95, .6, axe=1, portes="yx"); etendard(-.8, -.02, .2, "y", .16, .34); etendard(.0, -.02, .2, "y", .16, .34)
    elif a <= 7:
        for y in (-.65, .1): masse(a, -.45, y, 1.3, .62, .16, "voute", axe=1, portes=None, fen=False, hr=.4); boite(.205, y, 0, .02, .26, .34, nu("#2d302c"), 0); etendard(.21, y + .2, .1, "x", .09, .22)
    else:
        masse(a, -.4, -.45, 1.4, 1.2, .6, portes="xy"); boite(-.4, .16, .3, .7, .02, .22, equipe(.8, .4), 0)
        if a == 9: sphere_dome(-.4, -.45, .62, .45, mat("#e9ecef", .3, .04), .6)
    # cour d'entraînement
    if a <= 4:
        for x, y in ((.35, .65), (.8, .25)):
            cylindre((x, y, 0), (x, y, .52), .03, bois(a)); cylindre((x - .16, y + .16, .36), (x + .16, y - .16, .36), .02, bois(a)); boule(x, y, .36, .1, mat("#b89a58", .95, .3, 30, .4), .9, .9, 1.4); boule(x, y, .56, .06, mat("#b89a58", .95, .3, 30, .4))
        for i in range(5): cylindre((-.7 + i * .09, .85, 0), (-.68 + i * .09, .78, .72), .011, nu("#7d5a38"), n=6); cylindre((-.68 + i * .09, .78, .72), (-.675 + i * .09, .775, .84), .02, nu("#b87a3a" if a == 1 else "#b9bec4", metal=.7, rug=.35), .002, n=6)
        cylindre((-.78, .81, .42), (-.24, .81, .42), .016, bois(a))
    else:
        for x, y in ((.3, .8), (.62, .8), (.94, .8)):
            cylindre((x, y, 0), (x, y, .3), .015, fer()); cylindre((x, y - .01, .42), (x, y + .02, .42), .13, nu("#efe9da")); cylindre((x, y + .02, .42), (x, y + .028, .42), .075, nu("#c23a2c")); cylindre((x, y + .028, .42), (x, y + .034, .42), .03, nu("#efe9da"))
        if a < 8: sacs(.2, .45, 1.1, .45, 2)
        caisse(.95, -.2, 0, .18); caisse(.95, -.42, 0, .18)
    drapeau(1.15, -.95 if a > 1 else 1.1, 1.3, .45)


def atelier(a):
    terre(3)
    if a <= 4:
        a = max(a, 1)
        for x in (-1.1, .25):
            for y in (-1.0, 0): cylindre((x, y, 0), (x, y, .75), .05, bois(a))
        boite(-.42, -1.02, 0, 1.4, .08, .75, mat(STYLES[a]["bois"], .85, .25, 9, .2, motif="planche"))
        if a == 1:
            boite(-.42, -.5, .76, 1.6, 1.3, .06, mat("#a08259", .95, .3, 20, .4)); boite(-.42, -.5, .815, 1.5, .25, .012, equipe(.7), 0)
        else: tuiles(-.42, -.5, .76, 1.5, 1.2, .42, a, axe=1); murs_pignon(-.42, -.5, .76, 1.4, 1.1, .42, bois(a), 1); boite(.31, -.5, .45, .02, .7, .28, equipe(.7), 0)
        # forge
        boite(-.75, -.6, 0, .4, .4, .4, mat("#6f6a64", .95, .25, 8, .4, motif="bloc")); boule(-.75, -.6, .41, .12, mat("#ff7a1e", lueur=6), 1, 1, .4); boite(-.2, -.35, .12, .22, .1, .1, fer()); cylindre((-.2, -.35, 0), (-.2, -.35, .12), .06, bois(a))
        # char en construction
        boite(.55, .65, .22, .62, .42, .2, mat("#7d5a38", .85, .25, 12, .2, motif="planche")); roue(.4, .9, .19, .19, bois(a)); roue(.72, .9, .19, .19, bois(a)); cylindre((.85, .65, .28), (1.25, .65, .1), .02, bois(a))
        roue(-.5, .55, .2, .2, bois(a)); rondins(-.85, .7, 3, .55); tonneau(.95, -.3, 0, .09); tonneau(.95, -.55, 0, .09)
        if a >= 3:   # enclos à chevaux : foin
            for x, y in ((.8, -.95), (.6, -.95)): boule(x, y, .1, .15, mat("#c2a04e", .95, .35, 30, .5), bosse=.3)
    else:
        if a == 5:
            for i in range(3): masse(5, -.75 + i * .62, -.45, .62, 1.5, .7, hr=.28, portes=None)
            cheminee(-.9, .55, 0, 1.75, 5); cheminee(-.55, .55, 0, 1.55, 5)
        elif a in (6, 7): masse(a, -.3, -.4, 1.9, 1.5, .4, "voute", axe=0 if False else 1, portes=None, hr=.6)
        else: masse(a, -.3, -.4, 1.9, 1.5, .8, portes=None)
        boite(-.1, .36, 0, .8, .02, .55, nu("#24262a"), 0); boite(-.1, .37, .55, .9, .03, .06, mat("#e0a82e", .6), 0); etendard(.655, -.4, .2, "x", .5, .3); etendard(-.75, .36, .2, "y", .22, .32)
        for x, y in ((.95, .5), (.95, .75), (1.0, -.2)): caisse(x, y, 0, .2)
        if a <= 7: tonneau(-1.1, .8, 0, .1); tonneau(-.88, .85, 0, .1)
        cylindre((.7, 1.0, 0), (.7, 1.0, 1.1), .03, mat("#e0a82e", .5)); cylindre((.7, 1.0, 1.05), (-.1, .7, 1.2), .022, mat("#e0a82e", .5)); cylindre((-.1, .7, .6), (-.1, .7, 1.2), .007, fer())
        boite(-.1, .72, .02, .42, .34, .16, mat("#666b52" if a < 8 else "#aeb6bd", .6, .15, 8, .1, .4), .03)


def marche(a):
    terre(3)
    random.seed(10 + a)
    if a <= 5:
        if a > 2: masse(a, -.55, -.75, 1.4, .8, .62, axe=1, portes="y")
        else: tour_de([(.26, 0), (.26, .16), (.21, .16), (.2, .05)], mat("#cfc8b8", .8, .1), -.2, -.2, 0, 24); tour_de([(.2, 0), (.2, .12)], mat("#3f7f95", .1, .1), -.2, -.2, 0, 24)
        etals = [(.65, -.55, 0), (.65, .35, 0), (-.35, .7, 1), (-.85, -.5, 0)] if a <= 2 else [(.75, -.45, 0), (.75, .45, 0), (-.35, .75, 1)]
        for x, y, ax in etals:
            w, d = (.5, .72) if not ax else (.72, .5)
            for s in (-1, 1):
                for t in (-1, 1): cylindre((x + s * w * .46, y + t * d * .46, 0), (x + s * w * .46, y + t * d * .46, .62 if (s if not ax else t) < 0 else .5), .018, bois(a), n=6)
            boite(x, y, 0, w * .9, d * .9, .24, mat("#8a6540", .85, .25, 9, .2, motif="planche"))
            n = 6
            for i in range(n):   # auvent rayé
                u0, u1 = -d * .55 + 1.1 * d * i / n if not ax else 0, 0
                p, l = (d if not ax else w), 0
                v0, v1 = -p * .55 + 1.1 * p * i / n, -p * .55 + 1.1 * p * (i + 1) / n
                q = w if not ax else d
                f = lambda u, v, z: V(x + (u if not ax else v), y + (v if not ax else u), z)
                objet([f(-q * .55, v0, .68), f(-q * .55, v1, .68), f(q * .62, v1, .5), f(q * .62, v0, .5)], [(0, 1, 2, 3)], equipe(.72) if i % 2 == 0 else nu("#ece2cc", rug=.9))
            cs = random.sample(["#a02638", "#d08a2a", "#6f8a34", "#c9b04a", "#7b4a86", "#d8d0bc"], 3)
            for i in range(26): boule(x + random.uniform(-.4, .42) * w, y + random.uniform(-.4, .42) * d, .26, .034, nu(cs[i % 3], rug=.55), n=1)
        tonneau(.15, 1.1, 0, .09); caisse(.35, 1.1); caisse(1.1, 1.05)
    else:
        masse(a, -.3, -.4, 1.9, 1.4, .75 if a < 8 else 1.0, portes=None, fen=a < 8)
        boite(-.3, .305, .05, 1.6, .02, .36, verre(a), 0); boite(.655, -.4, .05, .02, 1.1, .36, verre(a), 0)
        for i in range(8): boite(-1.0 + i * .2, .42, .45, .2, .26, .02, equipe(.75) if i % 2 == 0 else nu("#efeae0"), 0)
        boite(-.3, .32, .55, .9, .03, .16, mat("#ffd36b" if a < 8 else "#39d0e8", lueur=2.2), 0)
        for x, y in ((.95, .2), (.95, .45), (.7, .85), (.45, .85)): caisse(x, y, 0, .19)
        for i in range(3): boule(-.8 + i * .3, .8, .1, .1, mat("#4f7d35", .9, .35, 20, .5), bosse=.4)
    drapeau(-1.15, 1.05, 1.1, .36)


def enclos(a):
    """Enclos à moutons : clôture, abri, abreuvoir et foin. Les bêtes sont dessinées par le jeu."""
    v = 0 if a <= 4 else 1 if a <= 7 else 2; r = 1.36; random.seed(8); b = nu(("#7d5a38", "#8d9399", "#d5dade")[v], rug=(.85, .5, .35)[v], metal=(0, .5, .2)[v]); lu = nu("#4fd2ff", lueur=6)
    objet([V(0, 0, .006)] + [V((r - .03) * max(-1, min(1, 1.25 * math.cos(k / 48 * 6.2832))), (r - .03) * max(-1, min(1, 1.25 * math.sin(k / 48 * 6.2832))), .005) for k in range(48)], [(0, k + 1, (k + 1) % 48 + 1) for k in range(48)], mat("#76703a", 1, .35, 7, .3))
    brins([((x, y, 0), (x + random.gauss(0, .03), y + random.gauss(0, .03), random.uniform(.04, .11)), .022) for x, y in ((random.uniform(-r, r), random.uniform(-r, r)) for _ in range(1500))], mat("#6f8a35", .95, .4, 12, 0))
    n = 9
    for k in range(n):
        q = -r + 2 * r * k / (n - 1)
        for x, y in ((q, -r), (q, r), (-r, q), (r, q)):
            if v == 0: cylindre((x, y, 0), (x + random.gauss(0, .012), y + random.gauss(0, .012), random.uniform(.30, .36)), .030, b, .026, 8)
            else: cylindre((x, y, 0), (x, y, .33), .018, b, n=8)
            if v == 2: boule(x, y, .345, .022, lu, n=2)
    for z in ((.12, .24) if v == 0 else (.09, .17, .25, .32)):
        e = .018 if v == 0 else .007
        for s in (-1, 1): cylindre((-r, s * r, z), (r, s * r, z), e, b, n=6); cylindre((s * r, -r, z), (s * r, r, z), e, b, n=6)
    # l'abri, dans le coin du fond
    x, y, h = -.72, .72, .46
    if v == 0:
        w = mat("#6f4f31", .85, .3, 12, .4, motif="planche"); boite(x, y + .42, 0, .98, .05, h, w, .01); boite(x - .46, y, 0, .05, .86, h, w, .01); [cylindre((x + .44, y + s * .38, 0), (x + .44, y + s * .38, h + (.10 if s > 0 else 0)), .032, b) for s in (-1, 1)]
        tuiles(x, y, h, 1.12, 1.0, .30, max(a, 2), axe=0) if a >= 2 else None
        l = []; c = "#c0a056"
        for _ in range(900): u, q = random.uniform(-.56, .52), random.uniform(-.52, .50); z = lambda q: h + .02 + (q + .5) * .20; l.append(((x + u, y + q, z(q) + .03), (x + u + random.gauss(0, .02), y + q - .16, z(q - .16) + .02), .024))
        vs = [V(x - .56, y - .52, h + .02), V(x + .56, y - .52, h + .02), V(x + .56, y + .50, h + .22), V(x - .56, y + .50, h + .22)]; objet(vs + [q + Vector((0, 0, .035)) for q in vs], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat(c, .95, .3, 20, .3)); brins(l, mat(c, .95, .4, 26, 0))
    elif v == 1:
        w = mat("#a33e30", .7, .15, 12, .25, motif="planche"); boite(x, y, 0, .98, .84, h, w, .01); murs_pignon(x, y, h, .98, .84, .30, w, 1); tuiles(x, y, h, 1.10, .96, .32, 5, axe=1); boite(x + .50, y, 0, .02, .34, .36, nu("#efe9dc"), 0); boite(x + .51, y, 0, .02, .27, .32, nu("#3a2f28"), 0)
    else:
        m = mat("#e4e8ec", .35, .05, 5, .08, .15, motif="panneau"); boite(x, y, 0, 1.0, .86, h, m, .05); boite(x, y, h, .84, .70, .05, nu("#1d2c48", rug=.15, metal=.4), .01); boite(x + .505, y, .04, .012, .40, .30, lu, 0); [boite(x - .28 + .28 * k, y, h + .052, .012, .70, .004, nu("#8fa6c8"), 0) for k in range(3)]
    boite(x, y - .455 if v != 0 else y - .50, h - (.02 if v else -.0), .60, .02, .12, equipe(.7, .5), .004)  # la bannière du camp
    boite(.86, .95, 0, .56, .20, .11, nu("#8b8f92" if v else "#6a4a2e"), .01); boite(.86, .95, .095, .50, .14, .012, nu("#5aa3c4", rug=.1), 0)
    for k in range(3 if v < 2 else 1): cylindre((.98, .42 - .20 * k, .10), (1.18, .42 - .20 * k, .10), .10, mat("#cda84a", .95, .35, 26, .4), n=16)


def champ(a):
    v = 0 if a <= 4 else 1 if a <= 7 else 2
    random.seed(3)
    vs = []; n = 28
    r = .95
    for i in range(n + 1):
        for j in range(n + 1): vs.append(V(-r + 2 * r * i / n, -r + 2 * r * j / n, .012 + .022 * math.cos(i / n * 2 * math.pi * 7)))
    objet(vs, [(i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j) for i in range(n) for j in range(n)], mat("#5f4329", 1, .3, 16, .5), True)
    if v < 2:
        t, e = [], []
        for i in range(7):
            x = -r + 2 * r * (i + .5) / 7
            for k in range(330 if v == 0 else 260):
                xx, yy = x + random.gauss(0, .035), random.uniform(-r + .03, r - .03); h = random.uniform(.17, .25) if v == 0 else random.uniform(.10, .17)
                dx, dy = random.gauss(0, .03), random.gauss(0, .03)
                t.append(((xx, yy, 0), (xx + dx, yy + dy, h), .013 if v == 0 else .03))
                if v == 0: e.append(((xx + dx, yy + dy, h - .02), (xx + dx * 1.6, yy + dy * 1.6, h + .06), .024))
        brins(t, mat("#a8923f" if v == 0 else "#4d7d2c", .9, .35, 14, 0)); 
        if e: brins(e, mat("#d3a83f", .85, .3, 14, 0))
        for i in range(9):
            q = -r + 2 * r * i / 8
            for x, y in ((q, -r), (-r, q)): cylindre((x, y, 0), (x, y, .2), .018, nu("#6b4a2f"), n=6)
        for z in (.09, .17): cylindre((-r, -r, z), (r, -r, z), .012, nu("#7d5a38"), n=5); cylindre((-r, -r, z), (-r, r, z), .012, nu("#7d5a38"), n=5)
        if v == 1:
            boite(.45, .45, .1, .2, .34, .12, equipe(.7, .4)); boite(.45, .56, .22, .17, .15, .13, verre(6)); roue(.32, .57, .11, .11, nu("#26241f"), "x"); roue(.58, .57, .11, .11, nu("#26241f"), "x"); roue(.35, .3, .07, .07, nu("#26241f"), "x"); roue(.55, .3, .07, .07, nu("#26241f"), "x")
    else:
        l = []
        for i in range(3):
            x = -.62 + i * .62
            for k in range(300): xx, yy = x + random.gauss(0, .1), random.uniform(-.8, .8); l.append(((xx, yy, 0), (xx + random.gauss(0, .05), yy + random.gauss(0, .05), random.uniform(.12, .3)), .045))
            for y in np.arange(-.85, .86, .34):
                pts = [(x + .28 * math.cos(t), y, .36 * math.sin(t) + .02) for t in [math.pi * j / 8 for j in range(9)]]
                for p, q in zip(pts, pts[1:]): cylindre(p, q, .014, mat("#e3e8ec", .4), n=5)
            for t in (.6, 1.57, 2.5): cylindre((x + .28 * math.cos(t), -.85, .36 * math.sin(t) + .02), (x + .28 * math.cos(t), .85, .36 * math.sin(t) + .02), .009, mat("#e3e8ec", .4), n=5)
            boite(x, .86, 0, .56, .02, .06, equipe(.75), 0); cylindre((x, -.8, .33), (x, .8, .33), .012, mat("#d96bff", lueur=5), n=5)
        brins(l, mat("#5fae3a", .8, .35, 14, 0))


def tour(a):
    terre(1)
    if a == 0:
        for x in (-.28, .28):
            for y in (-.28, .28): cylindre((x * 1.15, y * 1.15, 0), (x * .85, y * .85, 1.25), .04, bois(0))
        for z in (.4, .85): cylindre((-.3, .3, z), (.3, .3, z + .1), .022, bois(0)); cylindre((.3, .3, z), (.3, -.3, z + .1), .022, bois(0))
        boite(0, 0, 1.2, .72, .72, .05, mat("#8a6540", .85, .25, 9, .2, motif="planche"))
        for s in ((0, .34, .72, .03), (.34, 0, .03, .72)): boite(s[0], s[1], 1.25, s[2], s[3], .2, equipe(.62))
        for x in (-.3, .3):
            for y in (-.3, .3): cylindre((x, y, 1.25), (x, y, 1.62), .022, bois(0))
        chaume(0, 0, 1.6, .54, .5, 0, 3, .6)
    elif a == 1:
        tour_de([(.42, 0), (.33, 1.3), (.4, 1.36), (.4, 1.5), (.34, 1.5), (.34, 1.42)], mur(1), n=24); tour_de([(.405, 0), (.405, .1)], equipe(.7), 0, 0, 1.36, 24); porte(1, 0, .4, 0, "y", .15, .28); drapeau(0, 0, .6, .3, 1.42)
    elif a <= 4:
        if a == 2: boite(0, 0, 0, .7, .7, 1.4, mur(2)); boite(0, 0, 1.4, .82, .82, .07, mat("#ddd5c2")); creneaux(0, 0, 1.47, .82, .82, mur(2))
        elif a == 3: tour_de([(.4, 0), (.34, .12), (.34, 1.45), (.42, 1.52), (.42, 1.62)], mur(3), n=26); [boite(.37 * math.cos(t), .37 * math.sin(t), 1.6, .1, .1, .1, mur(3), .006, t) for t in [2 * math.pi * i / 9 for i in range(9)]]
        else: boite(0, 0, 0, .66, .66, 1.5, mur(4)); boite(0, 0, 1.5, .8, .8, .07, mat("#f0e6d2")); tour_de([(.56, 0), (.02, .55)], mat("#b4532f", .85, .35, 14, .3), 0, 0, 1.57, 4)
        porte(a, 0, .36, 0, "y", .15, .26)
        for z in (.6, 1.05): fenetre(a, 0, .345, z, "y", .05, .16); fenetre(a, .345, 0, z, "x", .05, .16)
        etendard(.0 if a != 3 else .0, .345, .78 if a != 3 else .75, "y", .2, .0001 + .25); etendard(.345, 0, .75, "x", .2, .28)
        if a < 4: drapeau(0, 0, .55, .3, 1.5)
    elif a <= 7:
        if a == 5: boite(0, 0, 0, .7, .7, 1.15, mur(5)); boite(0, 0, 1.15, .82, .82, .08, mat("#d8cdb8")); [fenetre(5, *p) for p in ((0, .35, .5, "y"), (.35, 0, .5, "x"))]
        else: tour_de([(.46, 0), (.4, .75), (.44, .8), (.44, .92)], mur(a), n=8, lisse=False)
        z = 1.23 if a == 5 else .92
        tour_de([(.26, 0), (.24, .16), (.12, .22)], equipe(.6, .5, .3), 0, 0, z, 22)
        for s in ((-.05, .05) if a > 5 else (0,)): cylindre((.1 + s, .1 - s, z + .11), (.52 + s, .52 - s, z + .2), .035, fer(), .028)
        if a == 7: parabole(-.2, -.2, z + .1, .16)
    else:
        tour_de([(.44, 0), (.4, .1), (.2, .3), (.16, 1.3), (.3, 1.45), (.34, 1.52)], mat("#dfe3e8" if a == 9 else "#5b6670", .35, .06, 5, .05, .3), n=26); tour_de([(.345, 0), (.345, .07)], equipe(.8, .4), 0, 0, 1.5, 26)
        for z in (.45, .75, 1.05): tour_de([(.2, 0), (.2, .03)], mat(STYLES[a]["acc"], lueur=6), 0, 0, z, 26)
        boule(0, 0, 1.8, .16, mat("#7fe6ff" if a == 9 else "#ff5a4a", lueur=4), n=3)
        for t in range(3): cylindre((.28 * math.cos(t * 2.1), .28 * math.sin(t * 2.1), 1.55), (.16 * math.cos(t * 2.1), .16 * math.sin(t * 2.1), 2.0), .025, fer(), .01)


def fusee(a, corps=True):
    terre(4)
    boite(0, 0, 0, 3.3, 3.3, .1, mat("#a9adb0", .9, .12, 5, .2, motif="panneau"), .02); tour_de([(.9, 0), (.8, .12), (.55, .12)], mat("#5c6064", .9, .2), 0, 0, .1, 30)
    for i in range(12):
        t = 2 * math.pi * i / 12; boite(1.5 * math.cos(t), 1.5 * math.sin(t), .1, .1, .1, .03, mat("#ffd36b", lueur=4), 0)
    b = mat("#eceff1", .35, .04, 5, .05, .1, motif="panneau")
    if corps:
        tour_de([(.3, 0), (.36, .1), (.36, 2.3), (.33, 2.7), (.2, 3.2), (.07, 3.5), (.005, 3.6)], b, 0, 0, .4, 34); tour_de([(.365, 0), (.365, .5)], equipe(.8, .4), 0, 0, 1.5, 34); tour_de([(.337, 0), (.33, .06)], mat("#23282d"), 0, 0, 3.08, 34)
        for i in range(4):
            t = math.pi / 4 + math.pi / 2 * i; x, y = .52 * math.cos(t), .52 * math.sin(t)
            tour_de([(.14, 0), (.15, .08), (.15, 1.3), (.08, 1.55), (.005, 1.65)], b, x, y, .35, 20); tour_de([(.155, 0), (.155, .12)], equipe(.8, .4), x, y, 1.1, 20); tour_de([(.13, 0), (.08, .16)], fer(), x, y, .2, 16)
    m = mat("#b4462f", .6, .15, 8, .1, .3)
    for x, y in ((-1.15, -.75), (-1.15, -1.15), (-.75, -1.15), (-.75, -.75)): cylindre((x, y, .1), (x, y, 3.3), .035, m, n=6)
    for k in range(8):
        z = .3 + k * .38; q = [(-1.15, -.75), (-1.15, -1.15), (-.75, -1.15), (-.75, -.75)]
        for i in range(4): u, v = q[i], q[(i + 1) % 4]; cylindre((*u, z), (*v, z + .38 * (k % 2)), .018, m, n=5)
    for z in (1.3, 2.5): cylindre((-.75, -.75, z), (-.27, -.27, z), .05, m, n=6)
    boite(1.3, -1.2, .1, .5, .7, .45, mur(9)); parabole(1.3, -1.25, .55, .25); tour_de([(.25, 0), (.25, .55)], b, -1.2, 1.1, .1, 22); sphere_dome(-1.2, 1.1, .65, .25, b, .8, 22)


def _tour_angle(a, x, y, h, r):
    """Tour de rempart, dans le style de l'époque."""
    if a == 2:
        boite(x, y, 0, r * 2, r * 2, h, mur(2)); boite(x, y, h, r * 2.25, r * 2.25, .08, mat("#ddd5c2")); creneaux(x, y, h + .08, r * 2.25, r * 2.25, mur(2)); etendard(x, y + r + .02, h * .45, "y", .2, .4); etendard(x + r + .02, y, h * .45, "x", .2, .4)
    elif a in (3, 4):
        tour_de([(r * 1.15, 0), (r, .14), (r, h), (r * 1.2, h + .06), (r * 1.2, h + .26)], mur(a), x, y, 0, 24)
        c = "#4b5a6b" if a == 3 else "#b4532f"
        tour_de([(r * 1.4, 0), (r * .8, .38), (.02, .85)], mat(c, .75, .32, 13, .3), x, y, h + .22, 24); boule(x, y, h + 1.1, .035, nu("#caa24a", metal=.8)); tour_de([(r * 1.215, 0), (r * 1.215, .09)], equipe(.7), x, y, h + .12, 24)
        fenetre(a, x, y + r, h * .6, "y", .06, .18); fenetre(a, x + r, y, h * .6, "x", .06, .18)
    elif a <= 7:
        tour_de([(r * 1.35, 0), (r * 1.1, h * .8), (r * 1.2, h * .84), (r * 1.2, h)], mur(a), x, y, 0, 8, lisse=False); tour_de([(r * .8, 0), (r * .75, .2), (r * .4, .28)], equipe(.6, .5, .3), x, y, h, 22)
        for s in ((-.06, .06) if a > 5 else (0,)): cylindre((x + .12 + s, y + .12 - s, h + .14), (x + .62 + s, y + .62 - s, h + .24), .045, fer(), .036)
    else:
        tour_de([(r * 1.2, 0), (r, .12), (r * .6, .4), (r * .5, h * 1.2), (r * .95, h * 1.35), (r, h * 1.42)], mat("#dfe3e8" if a == 9 else "#5b6670", .35, .06, 5, .05, .3), x, y, 0, 26); tour_de([(r * 1.02, 0), (r * 1.02, .09)], equipe(.8, .4), x, y, h * 1.4, 26)
        boule(x, y, h * 1.42 + .28, .17, mat(STYLES[a]["acc"], lueur=5), n=3)


def _soleil(x, y, z, r=.1):
    """Disque rayonnant doré, symbole de la Flamme."""
    o = mat("#f2c14e", .3, .05, 5, 0, .8, 1.2); boule(x, y, z, r * .6, o, n=3)
    for k in range(8):
        t = math.pi * k / 4; cylindre((x + r * .5 * math.cos(t) * .7, y - r * .5 * math.cos(t) * .7, z + r * .5 * math.sin(t)), (x + r * 1.5 * math.cos(t) * .7, y - r * 1.5 * math.cos(t) * .7, z + r * 1.5 * math.sin(t)), .014, o, .003, 6)


def _vitrail(x, y, z, face, w=.13, h=.42):
    v = mat("#e08a2c", .3, .6, 26, 0, 0, .45); c = mat("#3f7fd0", .3, .4, 26, 0, 0, .5)
    if face == "y": boite(x, y, z, w, .03, h, v, 0); boite(x, y + .004, z + h * .55, w * .6, .03, h * .25, c, 0)
    else: boite(x, y, z, .03, w, h, v, 0); boite(x + .004, y, z + h * .55, .03, w * .6, h * .25, c, 0)


def eglise(a):
    terre(3)
    if a == 3:
        masse(3, .1, -.15, 1.9, 1.0, .85, axe=1, portes="", fen=False, hr=.62)
        for x in (-.35, .05, .45, .85): _vitrail(x, .36, .22, "y")
        _vitrail(1.06, -.15, .3, "x", .3, .5)
        boite(-.95, .2, 0, .62, .62, 1.7, mur(3)); boite(-.95, .2, 1.7, .7, .7, .07, mat("#ddd0b0")); tour_de([(.52, 0), (.3, .45), (.02, 1.25)], mat("#4b5a6b", .7, .3, 12, .3), -.95, .2, 1.77, 4); _soleil(-.95, .2, 3.15)
        for f, x, y in (("y", -.95, .515), ("x", -.635, .2)): boite(x, y, 1.2, .26 if f == "y" else .03, .03 if f == "y" else .26, .34, mat("#1d1712"), 0)
        boule(-.95, .5, 1.36, .09, mat("#c9923a", .35, .1, 9, 0, .9)); porte(3, -.95, .52, 0, "y", .26, .45); etendard(.25, .38, .78, "y", .14, .3)
        for x in (-.45, .75): brasero(x, .8, .3)
    elif a == 5:
        masse(5, 0, -.2, 2.0, 1.1, 1.05, axe=1, portes="", fen=False, hr=.7)
        for x in (-.3, .1, .5, .85): _vitrail(x, .36, .25, "y", .15, .6)
        _vitrail(1.02, -.2, .35, "x", .4, .65)
        for y in (.35, -.75):
            boite(-1.0, y, 0, .5, .5, 1.75, mur(5)); boite(-1.0, y, 1.75, .58, .58, .07, mat("#d8c39a")); tour_de([(.42, 0), (.02, 1.2)], mat("#3f6a5c", .6, .2, 12, .3, .3), -1.0, y, 1.82, 4); _soleil(-1.0, y, 3.12, .08)
            boite(-1.0, y + .255, 1.2, .2, .03, .32, mat("#1d1712"), 0)
        porte(5, -1.0, .61, 0, "y", .26, .5); etendard(-1.0, .62, .75, "y", .22, .36)
        for x in (-.1, .3, .7): boite(x, .5, 0, .08, .24, .7, mur(5))
    else:
        b = mat("#e4e8ec", .3, .05, 5, .05, .1, motif="panneau"); v = mat("#e8b25a", .2, .2, 5, 0, 0, .5)
        tour_de([(1.05, 0), (1.05, .12), (.95, .16)], mat("#7d8790", .5), 0, 0, 0, 40)
        for k in range(8):
            t = 2 * math.pi * k / 8 + .39; ps = [(.92 * math.cos(t), .92 * math.sin(t), .1), (.7 * math.cos(t), .7 * math.sin(t), 1.0), (.25 * math.cos(t), .25 * math.sin(t), 1.9), (0, 0, 2.7)]
            for u, w in zip(ps, ps[1:]): cylindre(u, w, .07, b, .05, 8)
        tour_de([(.74, .1), (.6, .8), (.3, 1.6), (.03, 2.4)], v, 0, 0, 0, 8, lisse=False); tour_de([(.98, .3), (.98, .38)], equipe(.75, .4), 0, 0, 0, 40); _soleil(0, 0, 2.85, .13)


def universite(a):
    terre(3)
    if a == 3:
        masse(4, 0, -.75, 2.5, .75, .85, axe=1, hr=.4, portes=""); masse(4, -.95, .2, .65, 1.2, .7, hr=.32, portes="x")
        boite(.45, -.25, 0, .95, .95, 1.0, mur(4)); tour_de([(.5, 0), (.48, .3)], mur(4), .45, -.25, 1.0, 26); sphere_dome(.45, -.25, 1.3, .47, mat("#4f9c8c", .5, .15, 9, .1, .3), .95); boule(.45, -.25, 1.82, .05, mat("#e3b655", .3, metal=.8))
        for k in range(5): cylindre((.05 + k * .2, .42, 0), (.05 + k * .2, .42, .72), .04, mat("#efe4cc", .7), n=12)
        boite(.45, .36, .72, 1.05, .28, .09, mat("#e4d6b6")); pignon(.45, .36, .81, 1.05, .28, .22, mat("#e4d6b6"), axe=0) if False else boite(.45, .36, .81, .8, .24, .1, mat("#e4d6b6")); porte(4, .45, .23, 0, "y", .24, .5)
        boite(.25, .95, 0, .5, .3, .3, mat("#d8cdb8")); boule(.25, .95, .46, .15, mat("#3f7fb0", .5, .4, 8, .1), n=3); tour_de([(.19, 0), (.21, .015), (.19, .03)], mat("#e3b655", .3, metal=.8), .25, .95, .44, 26)
        etendard(-.62, .5, .3, "x", .16, .36); etendard(.45, .51, .74, "y", .5, .12)
    elif a == 5:
        masse(5, .1, -.6, 2.3, .85, 1.15, axe=1, hr=.45, portes=""); masse(5, .75, .3, .75, 1.0, .85, hr=.36, portes="y")
        boite(-.75, .05, 0, .6, .6, 2.1, mur(5)); boite(-.75, .05, 2.1, .68, .68, .06, mat("#d8c39a")); tour_de([(.48, 0), (.02, .7)], mat("#3f6a5c", .6, .2, 12, .3, .3), -.75, .05, 2.16, 4)
        for f in "xy": o = cylindre((-.75 + (.3 if f == "x" else 0), .05 + (.3 if f == "y" else 0), 1.72), (-.75 + (.325 if f == "x" else 0), .05 + (.325 if f == "y" else 0), 1.72), .2, mat("#fbf3dc", .6, 0, 3, 0, 0, .5), n=26)
        for f, q in (("x", (0, .1)), ("y", (.1, 0))): cylindre((-.75 + (.335 if f == "x" else 0), .05 + (.335 if f == "y" else 0), 1.72), (-.75 + (.335 if f == "x" else q[0]), .05 + (.335 if f == "y" else q[1]), 1.80), .013, nu("#1d1712"))
        porte(5, -.75, .355, 0, "y", .24, .45); etendard(-.75, .37, .8, "y", .24, .5); boite(0, .85, 0, .7, .1, .1, bois(5))
        for x, y in ((-.1, .55), (.1, 1.1)): boule(x, y, .28, .2, mat("#5f7a2c", .9, .3, 14, .6), n=3, bosse=.2); cylindre((x, y, 0), (x, y, .2), .03, bois(3))
    else:
        masse(8, -.6, -.6, 1.0, .9, 1.5); masse(8, .55, -.5, .9, .9, .85, portes="y"); masse(8, -.6, .5, .8, .7, .55, portes="x")
        tour_de([(.42, 0), (.42, .1), (.3, .14)], mat("#7d8790", .4), .5, .55, 0, 30); lu = mat("#2f9fd0", .3, .5, 9, 0, 0, .9); boule(.5, .55, .75, .26, lu, n=3)
        for k in range(3): o = tour_de([(.4, 0), (.415, .012), (.4, .024)], mat("#bff3ff", lueur=2), 0, 0, 0, 34); o.location = (.5, -.55, .75); o.rotation_euler = (.5 + k, .4 * k, 0)
        boite(-.6, -.12, 1.0, .5, .02, .3, equipe(.75)); boite(.55, -.04, .5, .5, .02, .2, equipe(.75))


def aerodrome(a):
    terre(3)
    if a == 4:
        tour_de([(1.15, 0), (1.15, .03)], mat("#c8b27c", .95, .2, 5, .3), .1, .1, 0, 34)
        masse(4, -.8, -.85, .95, .75, .55, hr=.32, portes="y")
        e, c = equipe(.68, .6), mat("#f3e6c6", .8, .1, 9, .1); n = 12
        for k in range(n):   # enveloppe à fuseaux
            vs, fs = [], []
            for i in range(9):
                t = i / 8; r = .72 * math.sin(math.pi * (.10 + .87 * t)) ** .8; z = 1.05 + 1.35 * t
                for q in (k, k + 1): vs.append(V(.25 + r * math.cos(2 * math.pi * q / n), .2 + r * math.sin(2 * math.pi * q / n), z))
            for i in range(8): fs.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
            objet(vs, fs, e if k % 2 else c, True)
        tour_de([(.13, 0), (.17, .22), (.15, .22), (.12, .03)], mat("#8a5f34", .9, .3, 40, .5), .25, .2, .42, 14)
        for k in range(4): t = math.pi * (k / 2 + .25); cylindre((.25 + .15 * math.cos(t), .2 + .15 * math.sin(t), .64), (.25 + .26 * math.cos(t), .2 + .26 * math.sin(t), 1.12), .008, nu("#3b2a1b")); cylindre((.25 + .15 * math.cos(t), .2 + .15 * math.sin(t), .5), (.25 + 1.0 * math.cos(t), .2 + 1.0 * math.sin(t), 0), .008, nu("#d9c89a"))
        for x, y in ((-.9, .3), (-.75, .5), (1.05, -.7)): sacs(x, y, x + .25, y, 2)
        caisse(1.0, .95, 0, .22); drapeau(-1.15, .95, 1.1, .4)
    elif a == 6:
        boite(.55, 0, 0, 1.35, 2.85, .03, mat("#55585a", .95, .12, 6, .2), 0)
        for k in range(6): boite(.55, -1.2 + k * .48, .03, .06, .26, .006, nu("#efe9da"), 0)
        voute(-.75, -.45, .35, 1.15, 1.5, .42, mat("#7d8a80", .5, .2, 6, .15, .5), 1); boite(-.75, -.45, 0, 1.15, 1.5, .36, mur(6)); boite(-.75, .31, 0, .85, .03, .55, mat("#23282d", .6)); boite(-.75, .33, .55, .9, .03, .12, equipe(.7))
        boite(-.95, .95, 0, .4, .4, 1.1, mur(6)); tour_de([(.3, 0), (.36, .22), (.32, .26)], verre(6), -.95, .95, 1.1, 8, lisse=False); tour_de([(.38, 0), (.3, .06)], equipe(.65), -.95, .95, 1.36, 8, lisse=False); palmier_antenne(-.95, .95, 1.4, .5)
        for x in (-.05, 1.15):
            for k in range(4): boule(x, -1.2 + k * .8, .05, .03, mat("#ffd36a", lueur=8))
        cylindre((-.35, 1.2, 0), (-.35, 1.2, .8), .015, fer()); cylindre((-.35, 1.2, .76), (0, 1.3, .7), .08, mat("#e8722c", .8), .04, 12)
    else:
        b = mat("#e4e8ec", .3, .05, 5, .05, .1, motif="panneau"); lu = mat("#46d6ff", lueur=6)
        for x, y, r in ((.35, .3, .95), (-.85, .85, .45)): tour_de([(r, 0), (r, .12), (r * .92, .16)], mat("#6b7680", .4, .1, 6, .1, .4, motif="panneau"), x, y, 0, 40); tour_de([(r * .8, .161), (r * .84, .166)], lu, x, y, 0, 40); tour_de([(r * .3, .161), (r * .36, .166)], lu, x, y, 0, 30)
        boite(.35, .3, .162, .5, .12, .004, equipe(.9), 0); boite(.35, .3, .163, .12, .5, .004, equipe(.9), 0)
        sphere_dome(-.7, -.7, 0, .7, b, .75, 36); tour_de([(.71, .12), (.71, .22)], equipe(.8, .4), -.7, -.7, 0, 36); boite(-.7, -.02, 0, .5, .1, .4, mat("#1b3a4c", .1, 0, 3, 0, .5), .02)
        for t in range(4): q = math.pi * (t / 2 + .25); cylindre((.35 + 1.0 * math.cos(q), .3 + 1.0 * math.sin(q), 0), (.35 + .95 * math.cos(q), .3 + .95 * math.sin(q), .7), .04, b, .02); boule(.35 + .95 * math.cos(q), .3 + .95 * math.sin(q), .74, .04, lu)


def chateau(a):
    """Forteresse : enceinte carrée, quatre tours et un donjon."""
    terre(4); R = 1.42; h = .85 if a in (2, 3, 4) else .55; m = mur(a)
    boite(0, 0, 0, 3.0, 3.0, .07, mat("#cdbb95" if a < 6 else "#9a9d9b", .9, .14, 5, .25, motif="panneau"), .01)
    for x, y, w, d in ((R, 0, .3, 2.7), (0, R, 2.7, .3), (-R, 0, .3, 2.7), (0, -R, 2.7, .3)):
        boite(x, y, 0, w, d, h, m)
        if a <= 4: boite(x, y, h, w + .06, d, .05, mat("#ddd0b0")); creneaux(x, y, h + .05, w + .06, d, m)
        elif a >= 8: boite(x, y, h, w * .4, d, .05, mat(STYLES[a]["acc"], lueur=5), 0)
        else: sacs(x - w * .3, y - d * .4, x + w * .3, y + d * .4, 1) if a == 6 else boite(x, y, h, w * 1.15, d, .06, mat("#d8cdb8" if a == 5 else "#5c6064"))
    # donjon
    if a == 2: masse(2, -.2, -.2, 1.4, 1.4, 1.15, "tuiles", portes="y", hr=.5)
    elif a == 3: masse(3, -.2, -.2, 1.25, 1.25, 1.75, "creneaux", portes="y"); tour_de([(.34, 0), (.34, .75), (.4, .8), (.4, .95)], mur(3), -.45, -.45, 1.75, 22); tour_de([(.46, 0), (.02, .75)], mat("#4b5a6b", .7, .3, 12, .3), -.45, -.45, 2.68, 22)
    elif a == 4: masse(4, -.2, -.2, 1.5, 1.2, 1.3, axe=1, hr=.45); boite(-.2, -.2, 1.3, .55, .55, .8, mur(4)); tour_de([(.45, 0), (.02, .6)], mat("#b4532f", .85, .35, 14, .3), -.2, -.2, 2.1, 4)
    elif a == 5: masse(5, -.2, -.2, 1.6, 1.3, 1.05, axe=1, hr=.45); cheminee(-.6, -.4, 1.1, .8, 5)
    elif a == 6: masse(6, -.2, -.2, 1.6, 1.5, .8, portes="xy"); boite(-.35, -.35, .85, .9, .8, .45, mur(6)); palmier_antenne(-.5, -.5, 1.3, .9)
    elif a == 7: masse(7, -.2, -.2, 1.6, 1.4, .85, portes="xy"); parabole(-.1, -.1, .9, .5); palmier_antenne(-.7, -.6, .9, 1.1)
    elif a == 8: masse(8, -.2, -.2, 1.0, 1.0, 1.9); masse(8, .3, .3, .8, .8, 1.0, portes="xy")
    else: sphere_dome(-.1, -.1, .07, .95, mat("#e9ecef", .3, .04, 5, .05, .1, motif="panneau"), .95, 40); tour_de([(.2, 0), (.1, .5), (.04, 1.1), (.005, 1.5)], mat("#e9ecef", .3), -.1, -.1, .9, 20); tour_de([(.3, 0), (.34, .03), (.3, .06)], mat("#4fd2ff", lueur=5), -.1, -.1, 1.5, 30)
    H, r = (1.35, .32) if a in (2, 3, 4) else (.95, .32)
    for x, y in ((-R, -R), (R, -R), (-R, R), (R, R)): _tour_angle(a, x, y, H, r)
    # châtelet d'entrée, face au joueur
    if a <= 5:
        for s in (-1, 1): boite(s * .36, R + .08, 0, .26, .42, h + .35, m); creneaux(s * .36, R + .08, h + .35, .28, .44, m)
        boite(0, R + .06, h * .75, .5, .34, .42, m); porte(a, 0, R + .16, 0, "y", .3, .42); etendard(0, R + .25, h * .9, "y", .26, .3)
        for s in (-1, 1): brasero(s * .36, R + .42, .3)
    else: boite(0, R, 0, .7, .36, h + .25, m); boite(0, R + .185, 0, .46, .02, h, mat("#23282d", .5)); boite(0, R + .19, h + .05, .6, .02, .14, equipe(.75))
    etendard(R + .17, -.55, .2, "x", .26, .5); etendard(R + .17, .55, .2, "x", .26, .5); drapeau(-.2, -.2, .7, .5, {2: 1.6, 3: 1.8, 4: 2.6, 5: 1.4, 6: 1.3, 7: 1.0, 8: 1.95, 9: 2.2}[a])


def port(a):
    """Quai sur pilotis, entouré d'eau : il n'a pas besoin d'être orienté."""
    pl = mat("#a07848", .85, .28, 9, .25, motif="planche"); pi = mat("#6b4a2e", .9, .3, 14, .4)
    if a < 5:
        for x in np.linspace(-1.28, 1.28, 5):
            for y in np.linspace(-1.28, 1.28, 5):
                if abs(x) > 1.2 or abs(y) > 1.2: cylindre((x, y, 0), (x, y, .34), .05, pi)
        for k in range(17): boite(-1.3 + k * .1625, 0, .14, .15, 2.7, .045, pl, .006)
        H = .185
    else:
        boite(0, 0, 0, 2.75, 2.75, .2, mat("#b9ab93" if a == 5 else "#59636c", .85, .15, 6, .3, .3 if a > 5 else 0, motif="bloc" if a == 5 else "panneau"), .02); H = .2
        for x, y in ((1.3, -.8), (1.3, .0), (1.3, .8), (-.8, 1.3), (0, 1.3), (.8, 1.3)): cylindre((x, y, H), (x, y, H + .12), .05, fer() if a == 5 else mat("#46d6ff", lueur=5))
    if a == 0:
        chaume(-.55, -.55, H + .45, .72, .7, 0, 4, .9); [cylindre((-.55 + .52 * math.cos(t), -.55 + .52 * math.sin(t), H), (-.55 + .52 * math.cos(t), -.55 + .52 * math.sin(t), H + .5), .035, bois(0)) for t in np.linspace(0, 5.6, 9)]
        for k in range(3): cylindre((.5 + k * .3, -1.1, H), (.5 + k * .3, -1.1, H + .55), .02, bois(0))
        cylindre((.45, -1.1, H + .5), (1.15, -1.1, H + .5), .016, bois(0)); [boule(.55 + k * .12, -1.1, H + .42, .045, mat("#9fb4bd", .4, .2, 9, .1, .3), .5, .3, 1.6) for k in range(5)]
    else: masse(a, -.5, -.5, 1.25, 1.2, .75 if a < 8 else .9, z=H, portes="xy", axe=1)
    if a == 3: tour_de([(.24, 0), (.2, 1.3), (.27, 1.35), (.27, 1.45)], mur(3), .75, -.8, H, 20); boule(.75, -.8, H + 1.58, .1, mat("#ffb347", lueur=8)); tour_de([(.3, 0), (.02, .35)], mat("#4b5a6b", .7, .3), .75, -.8, H + 1.7, 20)
    if a in (3, 5):
        f = bois(3) if a == 3 else fer(); cylindre((.55, .75, H), (.55, .75, H + 1.05), .045, f); cylindre((.55, .75, H + 1.0), (1.35, 1.35, H + 1.25), .035, f); cylindre((.55, .75, H + .5), (1.0, 1.08, H + 1.12), .025, f); cylindre((1.33, 1.33, H + 1.24), (1.33, 1.33, H + .5), .008, nu("#2b2b2b")); caisse(1.33, 1.33, H + .3, .2)
    if a == 5: cheminee(-.8, -.7, H + .75, .7, 5)
    if a == 8:
        for x, y in ((.8, -.8), (-.8, .9)): tour_de([(.16, 0), (.08, .2), (.06, 1.2), (.14, 1.3)], mat("#dfe3e8", .35, .06, 5, .05, .3), x, y, H, 20); boule(x, y, H + 1.42, .1, mat("#46d6ff", lueur=6))
        boite(0, 1.33, .06, 2.5, .03, .05, mat("#46d6ff", lueur=5), 0); boite(1.33, 0, .06, .03, 2.5, .05, mat("#46d6ff", lueur=5), 0)
    for x, y in ((.2, .9), (-.1, 1.05), (.95, .1)): (tonneau(x, y, H) if a < 8 else caisse(x, y, H, .18, equipe(.6, .5)))
    for x, y in ((-.9, .7), (-.68, .85), (-.85, .95)): caisse(x, y, H, .2)
    drapeau(1.2, -.35, 1.0, .4, H)
    for s in (-1, 1): etendard(-.5 + s * .4, .12, H + .25, "y", .16, .36)


def _bord(r):  # les quatre coins, en tournant
    return [(-r, -r), (r, -r), (r, r), (-r, r)]


def chantier(t):
    """1. Terrassement : sol décapé, tranchées, piquets et cordeaux, tas de terre et de pierres."""
    random.seed(t); terre(t); r = t / 2 - .12; sol = mat("#6a4a2e", 1, .35, 9, .6); no = mat("#3d2a1a", 1, .3, 9, .5); co = nu("#e9dfc0")
    boite(0, 0, 0, 2 * r, 2 * r, .025, sol, .01)
    for u, v in zip(_bord(r - .08), _bord(r - .08)[1:] + _bord(r - .08)[:1]):
        boite((u[0] + v[0]) / 2, (u[1] + v[1]) / 2, .012 + (.004 if u[0] == v[0] else 0), abs(u[0] - v[0]) + .14, abs(u[1] - v[1]) + .14, .02, no, 0)
        cylindre((*u, .16), (*v, .16), .006, co, n=4)
    for x, y in _bord(r - .08): cylindre((x, y, 0), (x, y, .24), .02, nu("#8a6540"))
    for k in range(2 + t * 2):
        q = random.uniform(0, 6.28); boule(r * .5 * math.cos(q), r * .5 * math.sin(q), .02, random.uniform(.08, .14) * min(1.5, .7 + t * .2), sol, 1.3, 1.1, .6, 2, .35, k)
    if t > 1: rondins(r * .35, r * .35, 3, .5, .045, .03); [boule(-r * .45 + random.uniform(-.15, .15), r * .35 + random.uniform(-.15, .15), .09, .08, mat("#8d8c88", .95, .25, 6, .5), bosse=.5, graine=i) for i in range(7)]


def fondations(t):
    """2. Semelles de pierre au fond des tranchées, premiers rangs et dalle."""
    random.seed(t + 9); terre(t); r = t / 2 - .16; pi = mat("#a39a8a", .95, .28, 7, .5, motif="bloc")
    boite(0, 0, 0, 2 * r + .22, 2 * r + .22, .02, mat("#4a3421", 1, .35, 9, .6), 0); boite(0, 0, .02, 2 * r - .1, 2 * r - .1, .05, mat("#8c8478", .95, .2, 7, .4, motif="bloc"))
    n = max(3, int(r * 2 / .17))
    for u, v in zip(_bord(r), _bord(r)[1:] + _bord(r)[:1]):
        for k in range(n):
            a = (k + .5) / n; x, y = u[0] + (v[0] - u[0]) * a, u[1] + (v[1] - u[1]) * a; l = 2 * r / n * .94; h = random.choice((.13, .13, .19, .19, .24)); d = u[0] == v[0]
            boite(x, y, 0, .15 if d else l, l if d else .15, h, pi, .012)
    if t > 1:
        boite(0, 0, .02, .13, 2 * r, .12, pi, .01)
        for k in range(5): boule(r * .45 + random.uniform(-.14, .14), r * .4 + random.uniform(-.14, .14), .13, .08, mat("#8d8c88", .95, .25, 6, .5), bosse=.5, graine=k)
        caisse(-r * .5, r * .4, .07, .2); rondins(-r * .45, -r * .4, 3, .45, .04, .07)


HAUT = {1: 1.15, 2: .85, 3: 1.05, 4: 1.35}


def _poutre(s): return mat("#a8763f", .85, .28, 14, .3) if s == 0 else mat("#c0562c", .55, .2, 9, .1, .5)


def charpente(t, s=0):
    """3. Ossature : poteaux, sablières, puis fermes du toit. En bois, puis en acier."""
    random.seed(t + 3); r = t / 2 - .24; h = HAUT[t]; m = _poutre(s); e = .038 if s == 0 else .03; n = max(2, round(r * 2 / .5))
    if t == 1: r = .27
    L = [(-r + 2 * r * k / n) for k in range(n + 1)]
    for a in L:
        for b in (-r, r): cylindre((a, b, .05), (a, b, h), e, m, n=6 if s == 0 else 4); (cylindre((b, a, .05), (b, a, h), e, m, n=6 if s == 0 else 4) if abs(a) < r - .01 else None)
    for z in (h * .5, h):
        for u, v in zip(_bord(r), _bord(r)[1:] + _bord(r)[:1]): cylindre((*u, z), (*v, z), e * .9, m, n=6 if s == 0 else 4)
    for u, v in zip(_bord(r), _bord(r)[1:] + _bord(r)[:1]):
        w = (u[0] + (v[0] - u[0]) / n, u[1] + (v[1] - u[1]) / n); cylindre((*u, .08), (*w, h * .5), e * .7, m, n=5); cylindre((*w, h * .5), (*u, h), e * .7, m, n=5)
    if t > 1:
        for a in L:
            if s == 0: cylindre((-r - .06, a, h), (0, a, h + r * .7), e * .85, m, n=6); cylindre((r + .06, a, h), (0, a, h + r * .7), e * .85, m, n=6); cylindre((0, a, h), (0, a, h + r * .7), e * .7, m, n=6)
            cylindre((-r, a, h), (r, a, h), e * .8, m, n=5)
        if s == 0: cylindre((0, -r, h + r * .7), (0, r, h + r * .7), e, m, n=6)
        for k in range(3 * t): a, b = random.uniform(-r, r * .7), random.uniform(-r, r); boite(a + .12, b, h + .02, .3, .07, .02, mat("#b98a52", .85, .25, 9, .2), .003)


def echafaudage(t, s=0):
    """4. Échafaudage devant les façades : perches, planches, échelle, seaux ; puis une grue."""
    random.seed(t + 5); r = t / 2 + .02; h = HAUT[t] * 1.05; m = mat("#8a6540", .85, .25, 14, .3) if s == 0 else mat("#8d969c", .4, .15, 9, .1, .7); pl = mat("#c09a62", .85, .28, 9, .25); e = .019; n = max(2, round(r * 2 / .55))
    for k in range(n + 1):
        a = -r + 2 * r * k / n
        for d in (0, .2):
            cylindre((a, r + d, 0), (a, r + d, h + .12), e, m, n=6); (cylindre((r + d, a, 0), (r + d, a, h + .12), e, m, n=6) if d or k < n else None)
        for z in (h * .42, h * .86): cylindre((a, r - .02, z), (a, r + .23, z), e * .9, m, n=5); cylindre((r - .02, a, z), (r + .23, a, z), e * .9, m, n=5)
    for z in (h * .42, h * .86):
        for d in (.05, .14): boite(random.uniform(-.05, .05), r + d, z + .015, 2 * r + .1, .075, .022, pl, .003); boite(r + d, random.uniform(-.05, .05), z + .015, .075, 2 * r + .1, .022, pl, .003)
        cylindre((-r, r + .2, z + .16), (r, r + .2, z + .16), e * .7, m, n=5); cylindre((r + .2, -r, z + .16), (r + .2, r, z + .16), e * .7, m, n=5)
    for k in range(n):  # croix de contreventement
        a, b = -r + 2 * r * k / n, -r + 2 * r * (k + 1) / n
        if k % 2 == 0: cylindre((a, r + .21, 0), (b, r + .21, h * .42), e * .6, m, n=5); cylindre((r + .21, b, 0), (r + .21, a, h * .42), e * .6, m, n=5)
    for d in (-.05, .05): cylindre((-r * .5 + d, r + .42, 0), (-r * .5 + d, r + .24, h * .46), .014, m, n=5)
    for k in range(6): z = h * .46 * (k + .5) / 6; q = r + .42 - .18 * (k + .5) / 6; cylindre((-r * .5 - .05, q, z), (-r * .5 + .05, q, z), .011, m, n=5)
    for x, y in ((r * .4, r + .1), (r + .1, -r * .3)): tour_de([(.035, 0), (.05, .08), (.045, .08), (.03, .01)], nu("#6b7075" if s else "#7a5636"), x, y, h * .42 + .04, 12)
    if s and t > 1:
        j = mat("#e0a52c", .55, .15, 9, .1, .3); x, y, H = -r + .05, r + .3, h + .95
        for a, b in _bord(.06): cylindre((x + a, y + b, 0), (x + a, y + b, H), .013, j, n=4)
        for k in range(int(H / .14)): z = k * .14; cylindre((x - .06, y + .06, z), (x + .06, y + .06, z + .14), .009, j, n=4); cylindre((x + .06, y + .06, z), (x + .06, y - .06, z + .14), .009, j, n=4)
        for z in (H, H + .11): cylindre((x - .4, y, z), (x + r * 1.7, y, z), .013, j, n=4)
        for k in range(int((r * 1.7 + .4) / .13)): u = x - .4 + k * .13; cylindre((u, y, H + .11 * (k % 2)), (u + .13, y, H + .11 * ((k + 1) % 2)), .008, j, n=4)
        boite(x - .34, y, H - .13, .16, .12, .16, mat("#8c8c88"), .01); cylindre((x + r * 1.3, y, H), (x + r * 1.3, y, h + .35), .005, nu("#222222"), n=4); caisse(x + r * 1.3, y, h + .22, .14)


def pilotis(t):
    """Chantier d'un port : pieux battus dans l'eau et premières planches."""
    random.seed(4); pi = mat("#6b4a2e", .9, .3, 14, .4); pl = mat("#a07848", .85, .28, 9, .25, motif="planche")
    for x in np.linspace(-1.28, 1.28, 5):
        for y in np.linspace(-1.28, 1.28, 5): cylindre((x, y, 0), (x, y, random.uniform(.14, .36)), .05, pi)
    for x in np.linspace(-1.28, 1.28, 5): cylindre((x, -1.28, .13), (x, 1.28, .13), .03, pi)
    for k in range(7): boite(-1.3 + k * .1625, 0, .14, .15, 2.7, .045, pl, .006)
    caisse(-.8, .4, .19, .2); rondins(-.8, -.6, 3, .5, .045, .19)


def centrale(a):
    """Centrale nucléaire : deux tours de refroidissement et un réacteur sous dôme ; à fusion au spatial."""
    terre(3)
    if a == 7:
        b = mat("#cfcbc0", .9, .12, 6, .2, motif="panneau")
        for x, y, k in ((-.75, -.7, 1.0), (.55, -.85, .86)):
            tour_de([(.52 * k, 0), (.43 * k, .45 * k), (.345 * k, .95 * k), (.335 * k, 1.2 * k), (.38 * k, 1.55 * k), (.35 * k, 1.55 * k), (.3 * k, 1.2 * k), (.3 * k, 1.0 * k)], b, x, y, 0, 36)
            tour_de([(.383 * k, 0), (.372 * k, .12 * k)], equipe(.72), x, y, 1.42 * k, 36)
            for i in range(5): boule(x + .06 * i, y - .03 * i, 1.62 * k + .11 * i, .17 + .035 * i, mat("#f4f6f8", 1, .02, 4, .1), 1, 1, .7, 2, .15, i)
        tour_de([(.46, 0), (.46, .55)], b, .45, .45, 0, 32); sphere_dome(.45, .45, .55, .46, mat("#e6e4dc", .5, .06, 6, .05, .1, motif="panneau"), .8, 32); tour_de([(.468, 0), (.468, .09)], equipe(.8), .45, .45, .44, 32)
        boite(-.55, .65, 0, .9, .6, .42, mur(7)); boite(-.55, .65, .42, .96, .66, .05, mat("#8b8e8f", .7)); [fenetre(7, -.85 + k * .3, .955, .16, "y", .16, .12) for k in range(3)]
        for z in (.18, .3): cylindre((-.12, .5, z), (.05, .5, z), .05, fer(), .05, 12)
        cylindre((-.55, .4, .3), (-.75, -.25, .3), .055, mat("#b8562f", .5, .1, 6, .1, .4), n=12); palmier_antenne(-.9, .8, .46, .5)
        for x, y in ((1.2, -.1), (1.2, .2)): boite(x, y, 0, .22, .2, .3, mat("#7d8a80", .5, .1, 6, .1, .4)); [cylindre((x + q, y, .3), (x + q, y, .42), .012, mat("#d9c8a0"), n=6) for q in (-.06, .06)]
    else:
        b = mat("#e4e8ec", .3, .05, 5, .05, .1, motif="panneau"); lu = mat("#46d6ff", lueur=9)
        tour_de([(1.05, 0), (1.05, .12), (.95, .18)], mat("#6b7680", .4, .1, 6, .1, .4, motif="panneau"), 0, 0, 0, 44)
        tour_de([(.55 + .24 * math.cos(q), .55 + .2 * math.sin(q)) for q in [2 * math.pi * i / 16 for i in range(17)]], b, 0, 0, 0, 44)
        tour_de([(.795, 0), (.795, .05)], lu, 0, 0, .52, 44)
        for i in range(8): t = math.pi * i / 4; o = boite(.56 * math.cos(t), .56 * math.sin(t), .3, .6, .12, .52, equipe(.75, .4) if i % 2 else mat("#8b939b", .35, .05, 5, .1, .5), .03, t)
        boule(0, 0, .62, .2, mat("#bff3ff", lueur=14), n=3); cylindre((0, 0, .15), (0, 0, 1.5), .07, b, .04, 16); boule(0, 0, 1.55, .1, lu, n=3)
        for x, y in ((-1.1, 1.05), (1.1, -1.05)): tour_de([(.22, 0), (.22, .5)], b, x, y, 0, 22); sphere_dome(x, y, .5, .22, b, .8, 22)


def silo(a):
    """Silo à missile, trappe ouverte sur l'ogive."""
    terre(2)
    beton = mat("#a9a89f", .9, .14, 6, .2, motif="panneau") if a < 9 else mat("#e4e8ec", .3, .05, 5, .05, .1, motif="panneau")
    boite(0, 0, 0, 1.7, 1.7, .1, beton, .03); tour_de([(.62, 0), (.6, .26), (.46, .3), (.42, .3), (.42, .02)], beton, -.05, -.05, .1, 34); tour_de([(.4, 0), (.001, .001)], mat("#14181c"), -.05, -.05, .13, 30)
    tour_de([(.625, 0), (.62, .09)], equipe(.75), -.05, -.05, .16, 34)
    b = mat("#eceff1", .35, .04, 5, .05, .1); tour_de([(.2, 0), (.2, .75), (.16, .95), (.07, 1.16), (.004, 1.25)], b, -.05, -.05, .15, 26); tour_de([(.205, 0), (.205, .1)], mat("#c8402c", .5), -.05, -.05, .62, 26); tour_de([(.163, 0), (.075, .21), (.005, .3)], mat("#c8402c", .5), -.05, -.05, 1.1, 26)
    for s in (-1, 1):  # les deux battants de la trappe
        o = boite(-.05 + s * .72, -.05, .42, .06, .8, .5, mat("#7b8288", .4, .1, 6, .1, .6), .02)
        for k in range(4): boite(-.05 + s * .755, -.32 + k * .18, .5, .012, .09, .34, mat("#e8b52c", .6), 0)
    for t in range(4): q = math.pi * (t / 2 + .25); boule(.95 * math.cos(q) - .05, .95 * math.sin(q) - .05, .16, .035, mat("#ff4030", lueur=9))
    boite(.62, .66, .1, .36, .3, .3, mur(min(a, 7) if a < 9 else 9)); parabole(.62, .64, .4, .16)


def serveur(a):
    """Centre de données : baies lumineuses, refroidisseurs et antenne."""
    terre(3)
    c = mat("#2c3a47" if a == 8 else "#dfe4e9", .3, .06, 5, .05, .5, motif="panneau"); lu = mat("#39d0e8", lueur=8); vert = mat("#5cff9d", lueur=8)
    boite(0, 0, 0, 2.6, 2.6, .08, mat("#59636c", .6, .1, 6, .1, .2, motif="panneau"), .02)
    for i, y in enumerate((-.85, -.1, .65)):
        boite(-.25, y, .08, 1.7, .46, .82, c, .03); boite(-.25, y, .9, 1.74, .5, .05, equipe(.75, .4), .01)
        for k in range(8):
            for q in range(4): boite(-1.0 + k * .215, y + .235, .2 + q * .17, .13, .012, .05, vert if (k * 3 + q + i) % 4 == 0 else lu if (k + q) % 3 else mat("#10161b"), 0)
        for k in range(2): boite(.605, y - .1 + k * .2, .22, .012, .06, .5, lu, 0)
    for y in (-.75, .05): tour_de([(.24, 0), (.24, .34), (.2, .36)], mat("#8e979e", .4, .08, 6, .1, .5), .98, y, .08, 26); tour_de([(.19, 0), (.02, .01)], mat("#14181c"), .98, y, .445, 22); [boite(.98, y, .455, .36, .035, .01, mat("#c9d2d8", .3), 0, q * math.pi / 4) for q in range(4)]
    tour_de([(.2, 0), (.12, .15), (.07, 1.5), (.03, 1.9)], c, .95, .95, .08, 20); [tour_de([(r, 0), (r, .03)], lu, .95, .95, z, 24) for z, r in ((.8, .13), (1.2, .115), (1.55, .1))]; parabole(.95, .95, 1.75, .28)


def dome(a):
    """Dôme antimissile : lanceur inclinable et radar sous un arc d'énergie."""
    terre(2)
    c = mat("#4a5a66" if a == 8 else "#e4e8ec", .4, .08, 6, .08, .4, motif="panneau"); lu = mat("#46d6ff", lueur=10)
    tour_de([(.85, 0), (.85, .1), (.74, .2), (.62, .22)], c, 0, 0, 0, 8, lisse=False); tour_de([(.76, .2), (.7, .215)], lu, 0, 0, 0, 40); tour_de([(.36, 0), (.32, .22), (.2, .26)], equipe(.7, .4), 0, 0, .22, 28)
    v = vide(0, 0, .62); v.rotation_euler = V(.55, .55, .9).to_track_quat("Z", "Y").to_euler()
    for i in range(3):
        for k in range(2):
            x, y = (i - 1) * .2, (k - .5) * .22; o = boite(x, y, -.32, .17, .19, .72, c, .02); o.parent = v; o = tour_de([(.055, 0), (.04, .1), (.004, .17)], mat("#c8402c", .5), x, y, .4, 14); o.parent = v
    for s in (-1, 1): boite(s * .3 * .7, -s * .3 * .7, .42, .09, .3, .34, mat("#8e979e", .4, .08, 6, .1, .6), .02, math.pi / 4)
    for t in range(3): q = .5 + t * 2.1; cylindre((.72 * math.cos(q), .72 * math.sin(q), .15), (.72 * math.cos(q), .72 * math.sin(q), .85), .035, c, .02, 10); boule(.72 * math.cos(q), .72 * math.sin(q), .92, .065, lu, n=3)


def iem(a):
    """Tour IEM : bobine géante, tore chargé et éclateurs, posée sur son bloc de condensateurs."""
    terre(2)
    c = mat("#4a5a66" if a == 8 else "#e4e8ec", .4, .08, 6, .08, .4, motif="panneau"); lu = mat("#46d6ff", lueur=10); cu = mat("#c9783a" if a == 8 else "#d8b25a", .28, .08, 9, .06, .9); f = mat("#8e979e", .35, .08, 6, .1, .7)
    tour_de([(.86, 0), (.86, .1), (.72, .2), (.5, .24)], c, 0, 0, 0, 8, lisse=False); tour_de([(.73, .205), (.68, .22)], lu, 0, 0, 0, 40); tour_de([(.34, 0), (.3, .16), (.2, .2)], equipe(.7, .4), 0, 0, .23, 28)
    cylindre((0, 0, .4), (0, 0, 1.42), .13, mat("#23282d", .6))
    for k in range(13): tour_de([(.13, 0), (.185 - k * .003, .028), (.13, .056)], cu, 0, 0, .46 + k * .068, 28)
    for z, r in ((1.46, .36), (1.66, .24)):
        tour_de([(r - .1, .0), (r - .04, -.06), (r + .05, -.05), (r + .09, .02), (r + .04, .09), (r - .05, .09), (r - .1, .03)], f, 0, 0, z, 40)
    tour_de([(.455, -.005), (.455, .03)], lu, 0, 0, 1.46, 40); boule(0, 0, 1.84, .1, lu, n=3); cylindre((0, 0, 1.4), (0, 0, 1.8), .06, f)
    for t in range(4):
        q = .4 + t * math.pi / 2; x, y = .62 * math.cos(q), .62 * math.sin(q)
        cylindre((x, y, .12), (x, y, .62), .085, c, .085, 16); tour_de([(.09, 0), (.09, .05)], lu, x, y, .48, 20); cylindre((x, y, .62), (x * .82, y * .82, .92), .022, f, .012, 8); boule(x * .82, y * .82, .94, .04, lu, n=2)


# largeur, hauteur, ancre x, ancre y, en pixels de jeu
TAILLES = {"hutte": (240, 190, 104, 132), "foyer": (364, 330, 164, 238), "depot": (240, 180, 104, 124), "camp": (360, 256, 164, 166),
           "atelier": (360, 266, 164, 176), "marche": (360, 256, 164, 166), "champ": (200, 124, 100, 66), "enclos": (330, 216, 158, 126), "tour": (120, 190, 52, 158), "fusee": (420, 400, 206, 290),
           "chateau": (460, 420, 206, 300), "port": (360, 290, 164, 200),
           "eglise": (360, 380, 164, 290), "universite": (360, 330, 164, 240), "aerodrome": (360, 330, 164, 240),
           "centrale": (360, 330, 164, 240), "serveur": (360, 330, 164, 240), "silo": (240, 230, 104, 172), "dome": (240, 220, 104, 162), "iem": (240, 270, 104, 212),
           "mur_x": (140, 124, 62, 82), "mur_y": (140, 124, 62, 82), "mur_t": (110, 130, 46, 92), "porte_x": (150, 142, 66, 98), "porte_y": (150, 142, 66, 98)}

SOLS = ("chantier", "fondations", "charpente", "echafaudage", "pilotis", "ruine")

if __name__ == "__main__":
    qui = sys.argv[1].split(",") if len(sys.argv) > 1 else list(TAILLES) + list(SOLS)
    ages = [int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else range(10)
    for t in qui:
        for a in ages:
            if t in ("charpente", "echafaudage"):  # âge = taille, puis 10 + taille pour la version en acier
                if a % 10 not in (1, 2, 3, 4) or a > 14: continue
                b, s = a % 10, a // 10; nom, w = f"{t}_{b}_{s}", (b * 96 + 110, b * 48 + 230, b * 48 + 50, b * 24 + 186)
            elif t in SOLS:
                if a not in ((3,) if t == "pilotis" else (1, 2, 3, 4)): continue
                nom, w = f"{t}_{a}", (a * 96 + 40, a * 48 + 80, a * 48 + 16, a * 24 + 56)
            else:
                if (t in ("champ", "enclos") and a not in (0, 5, 8)) or (t == "fusee" and a != 9) or (t == "atelier" and a < 1) or (t in ("marche", "chateau") and a < 2) or (t == "port" and a not in (0, 3, 5, 8)) or (t in ("eglise", "universite") and a not in (3, 5, 8)) or (t == "aerodrome" and a not in (4, 6, 9)) or (t in ("centrale", "silo") and a not in (7, 9)) or (t in ("serveur", "dome", "iem") and a not in (8, 9)): continue
                nom, w = f"{t}_{a}", TAILLES[t]
            random.seed(a * 7 + len(t))
            neuf(); bpy.context.scene.cycles.samples = 26
            AGE = a if t not in ("fusee", "champ", "enclos", "port", *SOLS) else 0
            ombre_sol(); globals()[t](*((a % 10, a // 10) if t in ("charpente", "echafaudage") else (a,)))
            if t in ("hutte", "foyer", "depot", "camp", "atelier", "marche", "eglise", "universite"): decor(3 if t not in ("hutte", "depot") else 2, a)
            if t == "foyer": porte_flamme(a)
            cadrer(*w); im, e = separer(*rendre()); ecrire(nom, im)
            if e is not None: ecrire(nom + "_e", e)
            fiche(nom, [*w, 1, 1])
