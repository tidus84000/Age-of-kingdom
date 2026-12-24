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


def mur(a, k=1.0):
    s = STYLES[a]
    if a == 8: return mat(s["mur"], .18, .1, 3, .05, .55, motif="fenetres")
    if a == 9: return mat(s["mur"], .35, .04, 5, .08, .15, motif="panneau")
    return mat(s["mur"], .9, .18, 7, .3, motif=s.get("motif"))


def bois(a): return mat(STYLES[a]["bois"], .8, .25, 12, .25, 0 if a < 5 else .5)
def verre(a): return mat("#1b2a38" if a < 8 else "#2b6f8c", .12, .1, 3, 0, .4) if a < 8 else mat("#3fc4ea", .2, .1, 3, 0, 0, 1.6)
def nu(c, **k): return mat(c, **k)
def fer(): return mat("#565b60", .45, .2, 10, .15, .8)


# ------------------------------------------------------------------ éléments

def terre(t):
    """Sol tassé autour du bâtiment, fondu dans l'herbe."""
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


def fusee(a):
    terre(4)
    boite(0, 0, 0, 3.3, 3.3, .1, mat("#a9adb0", .9, .12, 5, .2, motif="panneau"), .02); tour_de([(.9, 0), (.8, .12), (.55, .12)], mat("#5c6064", .9, .2), 0, 0, .1, 30)
    for i in range(12):
        t = 2 * math.pi * i / 12; boite(1.5 * math.cos(t), 1.5 * math.sin(t), .1, .1, .1, .03, mat("#ffd36b", lueur=4), 0)
    b = mat("#eceff1", .35, .04, 5, .05, .1, motif="panneau")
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


def chantier(t):
    random.seed(t); terre(t)
    r = t / 2 - .12
    m = nu("#8a6540")
    for x, y in ((-r, -r), (r, -r), (r, r), (-r, r)): cylindre((x, y, 0), (x, y, .35 + t * .12), .03, m)
    for u, v in (((-r, -r), (r, -r)), ((-r, -r), (-r, r))): cylindre((*u, .3 + t * .1), (*v, .3 + t * .1), .022, m)
    boite(0, 0, 0, 2 * r * .9, 2 * r * .9, .06, mat("#8c8478", .95, .2, 7, .4, motif="bloc"))
    if t > 1: rondins(r * .3, r * .5, 3, .5, .045, .06); [boule(-r * .4 + random.uniform(-.15, .15), r * .4 + random.uniform(-.15, .15), .12, .09, mat("#8d8c88", .95, .25, 6, .5), bosse=.5, graine=i) for i in range(6)]
    if t > 1: caisse(-r * .3, -r * .3, .06, .22)


# largeur, hauteur, ancre x, ancre y, en pixels de jeu
TAILLES = {"hutte": (210, 190, 98, 132), "foyer": (330, 330, 158, 238), "depot": (216, 180, 100, 124), "camp": (330, 250, 156, 162),
           "atelier": (330, 260, 156, 172), "marche": (330, 230, 156, 144), "champ": (200, 124, 100, 66), "tour": (120, 190, 52, 158), "fusee": (420, 400, 206, 290)}

if __name__ == "__main__":
    qui = sys.argv[1].split(",") if len(sys.argv) > 1 else list(TAILLES) + ["chantier"]
    ages = [int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else range(10)
    for t in qui:
        for a in ages:
            if t == "chantier":
                if a not in (1, 2, 3, 4): continue
                nom, w = f"chantier_{a}", (a * 96 + 40, a * 48 + 80, a * 48 + 16, a * 24 + 56)
            else:
                if (t == "champ" and a not in (0, 5, 8)) or (t == "fusee" and a != 9) or (t == "atelier" and a < 1) or (t == "marche" and a < 2): continue
                nom, w = f"{t}_{a}", TAILLES[t]
            random.seed(a * 7 + len(t))
            neuf(); bpy.context.scene.cycles.samples = 26
            ombre_sol(); globals()[t](a)
            cadrer(*w); im, e = separer(*rendre()); ecrire(nom, im)
            if e is not None: ecrire(nom + "_e", e)
            fiche(nom, [*w, 1, 1])
