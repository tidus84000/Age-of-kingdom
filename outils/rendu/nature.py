#!/usr/bin/env python3
"""Arbres, gisements, sol, petits décors, icônes et image du menu."""
import sys
from base import *
from unites import cuir, acier, bronze, tissu, segments
import numpy as np


def feuillage(centre, r, n, m, taille, aplat=.85):
    pts = []
    for _ in range(n):
        v = np.random.normal(size=3); v /= np.linalg.norm(v); q = r * random.uniform(.72, 1.04)
        if v[2] < -.55: continue
        pts.append((centre[0] + v[0] * q, centre[1] + v[1] * q, centre[2] + v[2] * q * aplat, *v))
    feuilles(pts, m, taille)


def arbre(v):
    random.seed(v); np.random.seed(v)
    ec = mat("#5b452f", .95, .3, 14, .6)
    if v in (0, 1, 2):   # feuillus
        c = ["#4b6a2a", "#5d7a30", "#3f5e2b"][v]; h = [.6, .5, .7][v]
        segments([(0, 0, 0), (.02, -.01, h * .5), (-.02, .02, h)], [.085, .06, .045], ec, None)
        ms = [mat(c, .75, .35, 8, 0), mat(nuance(c, 1.25), .75, .3, 8, 0), mat(nuance(c, .7), .8, .3, 8, 0)]
        for k in range(8):
            a = k * 2.4; d = .27 if k < 6 else .06; z = h + [.02, .14, .05, .22, .1, .3, .42, .3][k]
            ce = (d * math.cos(a), d * math.sin(a), z); q = random.uniform(.2, .28)
            cylindre((-.02, .02, h * .8), ce, .025, ec, .008, 6)
            boule(*ce, q * .62, ms[2], bosse=.4, graine=k); feuillage(ce, q * .8, 380, ms[2], .034); feuillage(ce, q, 900, ms[k % 2], .027)
    else:   # conifères
        c = ["#2f4f33", "#38583a"][v - 3]; H = [1.55, 1.3][v - 3]
        cylindre((0, 0, 0), (0, 0, H * .9), .06, ec, .012, 8)
        ms = [mat(c, .8, .35, 8, 0), mat(nuance(c, 1.3), .8, .3, 8, 0)]
        for e, m in enumerate(ms):
            l = []
            for k in range(13):
                z = H * (.14 + .84 * k / 13); r = .43 * (1 - k / 13.3) ** .85
                for b in range(max(5, int(15 * (1 - k / 16)))):
                    a = random.uniform(0, 6.283); R = r * random.uniform(.75, 1.08); dz = -R * .32
                    for j in range(24):
                        t = random.uniform(.08, 1); s = (1 - t) * .5 + .12
                        x, y, zz = R * t * math.cos(a), R * t * math.sin(a), z + dz * t * t + .04
                        l.append(((x, y, zz), (x + .09 * s * 2 * math.cos(a + random.choice((-1, 1)) * random.uniform(.5, 1.2)), y + .09 * s * 2 * math.sin(a + random.choice((-1, 1)) * random.uniform(.5, 1.2)), zz - random.uniform(0, .05)), .02))
            brins(l, m)


def nuance(c, k): return "#" + "".join("%02x" % min(255, int(int(c[i:i + 2], 16) * k)) for i in (1, 3, 5))


def roche(v, c="#8d8b86", filon=None):
    random.seed(v + 20)
    m = mat(c, .95, .28, 5, .7)
    for k, (x, y, r, h) in enumerate([(-.12, -.12, .28, 1.0), (.2, .05, .22, .8), (-.05, .24, .2, .7), (.18, -.24, .17, .9), (-.32, .12, .15, .7)]):
        if v % 2: x, y = y, x
        boule(x, y, r * h * .45, r, m, 1.05, .95, h, 3, .55, v * 9 + k, None, False, 1.9)
        if filon:
            for _ in range(int(60 * r / .25)):
                d = np.random.normal(size=3); d /= np.linalg.norm(d)
                if d[2] > -.1: boule(x + d[0] * r * 1.02, y + d[1] * r * .95, r * h * .45 + d[2] * r * h * 1.0, random.uniform(.018, .045), filon, 1.2, 1, .8, 1, .4, k)
    for _ in range(14):
        a, d = random.uniform(0, 6.28), random.uniform(.3, .46); boule(d * math.cos(a), d * math.sin(a), .015, random.uniform(.02, .045), m, 1, 1, .7, 1, .4, _)


def mine(v):
    """Mine d'or : entrée boisée dans la roche, filons et wagonnet."""
    random.seed(v + 40); np.random.seed(v + 40); m = mat("#7d776c", .95, .28, 5, .7); go = mat("#f0b62e", .25, .15, 8, .05, .95); bo = mat("#6a4a2e", .85, .25, 12, .3)
    for k, (x, y, r, h) in enumerate([(-.18, -.2, .36, 1.05), (.16, -.24, .27, .95), (-.3, .1, .22, .85), (.33, -.02, .17, .8)]):
        if v: x, y = y, x
        boule(x, y, r * h * .45, r, m, 1.05, .95, h, 3, .5, v * 9 + k, None, False, 1.9)
        for _ in range(int(40 * r / .25)):
            d = np.random.normal(size=3); d /= np.linalg.norm(d)
            if d[2] > .0: boule(x + d[0] * r * 1.02, y + d[1] * r * .95, r * h * .45 + d[2] * r * h, random.uniform(.018, .042), go, 1.2, 1, .8, 1, .4, k)
    P = (lambda x, y, z=0: (x, y, z)) if not v else (lambda x, y, z=0: (y, x, z))
    a, b = P(.02, .16)[:2]; boite(a, b, 0, *((.24, .1) if not v else (.1, .24)), .3, mat("#0c0906", 1, 0), 0)
    for s in (-.13, .17): cylindre(P(s, .22), P(s, .22, .34), .028, bo)
    cylindre(P(-.18, .22, .34), P(.22, .22, .34), .032, bo)
    for s in (-.05, .09): cylindre(P(s, .2, .008), P(s, .46, .008), .01, acier("#6b6f73"), n=6)
    for t in (.26, .33, .40): cylindre(P(-.09, t, .003), P(.13, t, .003), .012, bo, n=6)
    a, b = P(.02, .37)[:2]; boite(a, b, .05, .14, .14, .09, bo, .01)
    for _ in range(14): boule(a + random.gauss(0, .032), b + random.gauss(0, .032), .15, .026, go, bosse=.4, n=1, graine=_)


def baies():
    random.seed(3); np.random.seed(3)
    ms = [mat("#48682c", .75, .3, 8, 0), mat("#5e7e36", .75, .3, 8, 0)]; ro = mat("#b3122e", .3, .15, 8, 0)
    for k, (x, y, z, r) in enumerate([(-.16, -.1, .14, .2), (.16, -.06, .15, .19), (0, .16, .13, .2), (0, 0, .24, .18)]):
        boule(x, y, z, r * .8, mat("#2f4720", .9), bosse=.3, graine=k); feuillage((x, y, z), r, 380, ms[k % 2], .03)
        for _ in range(26):
            d = np.random.normal(size=3); d /= np.linalg.norm(d); d[2] = abs(d[2]) * .9; boule(x + d[0] * r * 1.04, y + d[1] * r * 1.04, z + d[2] * r * .9, .024, ro, n=1)


def petrole():
    no = mat("#08080a", .06, .1, 3, .02); tour_de([(.44, 0), (.42, .012), (.0, .013)], no, k=.92); boule(.28, .22, .0, .16, no, 1.2, 1, .08); boule(-.3, -.2, .0, .2, no, 1.1, 1, .07)
    for x, y, r in ((.05, .02, .06), (-.14, .1, .04), (.17, -.1, .035)): boule(x, y, .012, r, no, 1, 1, .7)
    random.seed(4)
    for _ in range(9): a = _ * .7; boule(.46 * math.cos(a), .46 * math.sin(a), .03, random.uniform(.05, .1), mat("#5a5650", .9, .3, 6, .6), 1, 1, .8, 2, .5, _)


def touffe(v):
    random.seed(v); l = []
    if v < 2:
        for _ in range(60): x, y = random.gauss(0, .05), random.gauss(0, .05); l.append(((x, y, 0), (x * 2.2 + random.gauss(0, .03), y * 2.2 + random.gauss(0, .03), random.uniform(.06, .15)), .012))
        brins(l, mat(["#71883a", "#94904a"][v], .9, .3, 12, 0))
    elif v == 2:
        for _ in range(40): x, y = random.gauss(0, .07), random.gauss(0, .07); l.append(((x, y, 0), (x * 1.3, y * 1.3, random.uniform(.05, .1)), .01))
        brins(l, mat("#64803a", .9, .3, 12, 0))
        for _ in range(9): boule(random.gauss(0, .1), random.gauss(0, .1), random.uniform(.07, .11), .017, mat(["#e8e2cf", "#d9b23a", "#a45fae"][_ % 3], .6), 1, 1, .6, 1)
    else:
        for _ in range(5): boule(random.gauss(0, .08), random.gauss(0, .08), .015, random.uniform(.02, .05), mat("#8d8b86", .95, .25, 8, .5), 1, 1, .7, 2, .5, _)


# ------------------------------------------------------------------ sol

def texture_sol(nom, base, tons, n_brins, l, graine):
    """Texture 512x512 qui se répète sans raccord."""
    import cairocffi as cairo
    rng = np.random.default_rng(graine); T = 512
    f = np.fft.fftfreq(T)[:, None] ** 2 + np.fft.fftfreq(T)[None] ** 2; f[0, 0] = 1
    def bruit(p): x = np.fft.ifft2(np.fft.fft2(rng.standard_normal((T, T))) * f ** (-p / 2)).real; return (x - x.mean()) / x.std()
    g = bruit(1.6) * .5 + bruit(.8) * .35
    im = np.array([int(base[i:i + 2], 16) for i in (5, 3, 1)], float) * (1 + g[..., None] * .11)
    buf = np.zeros((T, T, 4), np.uint8); buf[..., :3] = np.clip(im, 0, 255); buf[..., 3] = 255
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, T, T, data=bytearray(buf.tobytes())); c = cairo.Context(s)
    for _ in range(n_brins):
        x, y = rng.uniform(0, T, 2); a = rng.normal(-math.pi / 2, .7); L = l * rng.uniform(.5, 1.4); t = tons[rng.integers(len(tons))]; k = rng.uniform(.75, 1.2) * (1 + g[int(y) % T, int(x) % T] * .1)
        c.set_source_rgba(*[min(1, int(t[i:i + 2], 16) / 255 * k) for i in (1, 3, 5)], .6); c.set_line_width(rng.uniform(.7, 1.8))
        for ox in (0, T) if x < 20 else (0, -T) if x > T - 20 else (0,):
            for oy in (0, T) if y < 20 else (0, -T) if y > T - 20 else (0,): c.move_to(x + ox, y + oy); c.line_to(x + ox + L * math.cos(a), y + oy + L * math.sin(a)); c.stroke()
    b = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(T, T, 4)[..., 2::-1]
    Image.fromarray(b).save(os.path.join(SPRITES, nom + ".png"))


# ------------------------------------------------------------------ icônes

def icones():
    or_ = lambda: mat("#e0a92e", .28, .1, 6, .05, .9)
    bo = lambda: mat("#8a6540", .85, .25, 9, .25)
    def nourriture():
        tour_de([(.2, 0), (.3, .2), (.32, .24), (.27, .24), (.2, .1)], mat("#a57a45", .9, .3, 24, .5))
        for k, (x, y, z, c) in enumerate([(-.1, -.08, .3, "#b3122e"), (.12, -.05, .3, "#c8641e"), (0, .12, .3, "#b3122e"), (.02, 0, .4, "#7f9a34")]): boule(x, y, z, .12, mat(c, .35, .15, 5, .05), n=3)
    def bois():
        m = mat("#6b4a2f", .95, .3, 18, .4)
        for y, z in ((-.13, .11), (.13, .11), (0, .32)): cylindre((-.36, y, z), (.36, y, z), .115, m, n=18); cylindre((.36, y, z), (.37, y, z), .1, mat("#cfa56c", .9, .2, 30, .1), n=18)
    def pierre(): roche(0, "#a19e98")
    def metal():
        for x, y, z in ((-.16, 0, 0), (.16, 0, 0), (0, 0, .17)):
            vs = [V(x + a * .15, y + b * .3, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] + [V(x + a * .1, y + b * .25, z + .16) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            objet(vs, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat("#b4bcc4", .3, .12, 6, .05, .85), biseau=.015)
    def or_i():
        random.seed(2)
        for x, y, n in ((-.15, -.05, 6), (.16, -.08, 4), (.03, .2, 3)):
            for k in range(n): tour_de([(.155, 0), (.16, .012), (.16, .035), (.155, .047)], or_(), x + random.uniform(-.02, .02), y + random.uniform(-.02, .02), k * .05, 26)
    def energie():
        tour_de([(.22, 0), (.23, .02), (.23, .55), (.22, .57), (.2, .55)], mat("#27343c", .45, .2, 6, .1, .5), n=26); [tour_de([(.24, 0), (.24, .03)], mat("#3a4a54", .4, .1, 6, 0, .6), z=z, n=26) for z in (.0, .18, .36, .54)]; tour_de([(.234, 0), (.234, .1)], mat("#f0b429", .5), z=.23, n=26)
    def population():
        for x, y, c in ((-.13, .13, "#d9c7a4"), (.15, -.12, "#a98f68")): tour_de([(.17, 0), (.18, .1), (.14, .25), (.05, .32)], tissu(c), x, y, 0, 22); boule(x, y, .42, .11, mat(c, .7, .05), n=3)
    def batir():
        cylindre((-.32, .32, .05), (.16, -.16, .42), .045, bo(), n=12); a = vide(.16, -.16, .42); a.rotation_euler = (.5, .5, .785); boite(0, 0, -.08, .42, .15, .16, acier("#9aa2a9"), .02, 0, a)
    def ouvrier():
        tour_de([(.2, 0), (.22, .1), (.17, .28), (.06, .36)], tissu("#8d7350"), n=22); boule(0, 0, .48, .14, mat("#c58c63", .6), n=3); tour_de([(.24, .5), (.24, .515), (.14, .53), (.12, .64), (.02, .67)], mat("#d2b368", .95, .2, 40, .3), n=24)
    def armee():
        from unites import epee
        r = vide(); 
        for s in (-1, 1): epee(acier("#c3c9cf"), .62)(r, (s * .25, -s * .25, .04), np.array((-s * .55, s * .55, .62)) / np.linalg.norm((.55, .55, .62)))
        cylindre((.05, .05, .34), (.1, .1, .3), .17, mat("#8a2f26", .6, .15, 9, .1), n=30); cylindre((.1, .1, .3), (.12, .12, .28), .05, or_(), n=20)
    def evoluer():
        m = mat("#f0bb35", .3, .06, 6, .03, .7); boite(0, 0, 0, .55, .55, .12, mat("#9c978c", .9, .2, 6, .4), .02); boite(0, 0, .12, .38, .38, .12, mat("#b7b1a4", .9, .2, 6, .4), .02)
        cylindre((0, 0, .26), (0, 0, .5), .07, m, n=16); cylindre((0, 0, .5), (0, 0, .82), .2, m, .004, 24)
    def cor():
        ps = [(.34 * math.cos(t), -.34 * math.cos(t), .5 - .36 * math.sin(t)) for t in np.linspace(0, 2.4, 12)]; segments(ps, np.linspace(.14, .025, 12), mat("#d9c9a4", .4, .25, 5, .1), None); cylindre(ps[0], tuple(np.array(ps[0]) + (.02, -.02, .05)), .15, or_(), .16, 24)
    def groupe():
        for x, y in ((-.18, -.18), (.18, -.0), (-.05, .2)): tour_de([(.13, 0), (.14, .08), (.1, .2), (.04, .25)], tissu("#7f8b98"), x, y, 0, 20); boule(x, y, .33, .085, acier(), n=3)
    for nom, f in dict(nourriture=nourriture, bois=bois, pierre=pierre, metal=metal, energie=energie, population=population, batir=batir, ouvrier=ouvrier, armee=armee, evoluer=evoluer, cor=cor, groupe=groupe, **{"or": or_i}).items():
        neuf(); bpy.context.scene.cycles.samples = 48; _ = f()
        cadrer(76, 76, 38, 54); im, e = separer(*rendre()); a = im[..., 3]
        ys, xs = np.where(a > .05); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        p = Image.fromarray((im * 255).astype(np.uint8), "RGBA").crop((x0, y0, x1, y1)); k = 92 / max(p.size); p = p.resize((max(1, int(p.width * k)), max(1, int(p.height * k))), Image.LANCZOS)
        o = Image.new("RGBA", (96, 96)); o.paste(p, ((96 - p.width) // 2, (96 - p.height) // 2)); o.save(os.path.join(SPRITES, f"i_{nom}.png")); fiche("i_" + nom, [48, 48, 24, 24, 1, 1])


def pictos():
    """Symboles plats de l'interface."""
    import cairocffi as cairo
    def pic(nom, f):
        s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 96, 96); c = cairo.Context(s); c.set_line_cap(1); c.set_line_join(1); c.translate(48, 48); c.scale(2, 2); f(c); s.write_to_png(os.path.join(SPRITES, f"i_{nom}.png")); fiche("i_" + nom, [48, 48, 24, 24, 1, 1])
    def trait(c, pts, h, e=5.5):
        c.new_path(); [c.line_to(*p) for p in pts]; c.set_line_width(e); c.set_source_rgb(*[int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]); c.stroke()
    cr = "#f0e4cb"
    pic("pause", lambda c: [trait(c, [(x, -10), (x, 10)], cr, 6) for x in (-7, 7)])
    pic("valider", lambda c: trait(c, [(-13, 1), (-4, 11), (14, -10)], "#a5d67a", 6))
    pic("fermer", lambda c: [trait(c, [(-10, -10 * s), (10, 10 * s)], "#e2806a", 6) for s in (1, -1)])
    pic("repli", lambda c: [trait(c, [(14, 12), (14, -4), (-12, -4)], cr, 5), trait(c, [(-4, -13), (-13, -4), (-4, 5)], cr, 5)])
    pic("supprimer", lambda c: [trait(c, [(-9, -7), (-7, 15), (7, 15), (9, -7)], "#e2806a", 4), trait(c, [(-13, -11), (13, -11)], "#e2806a", 4), trait(c, [(-4, -16), (4, -16)], "#e2806a", 4)])
    pic("cadre", lambda c: [trait(c, [(s * 15, t * 6), (s * 15, t * 13), (s * 7, t * 13)], cr, 4) for s in (-1, 1) for t in (-1, 1)])
    pic("plus", lambda c: [trait(c, [(-11, 0), (11, 0)], cr, 6), trait(c, [(0, -11), (0, 11)], cr, 6)])
    pic("drapeau", lambda c: [trait(c, [(-9, 17), (-9, -16)], cr, 4), trait(c, [(-7, -14), (12, -9), (-7, -2)], "#d9a33a", 5)])
    pic("echange", lambda c: [trait(c, [(-14, -6), (12, -6), (5, -13)], cr, 4), trait(c, [(14, 7), (-12, 7), (-5, 14)], "#d9a33a", 4)])


def affiche():
    """Image du menu : un camp au crépuscule."""
    import batiments as B, unites as U
    sc = neuf(); sc.cycles.samples = 70; sc.render.film_transparent = False; random.seed(4); np.random.seed(4)
    w = sc.world.node_tree; n = w.nodes; bg = n["Background"]; g = n.new("ShaderNodeTexGradient"); mp = n.new("ShaderNodeMapping"); co = n.new("ShaderNodeTexCoord"); r = n.new("ShaderNodeValToRGB")
    sep = n.new("ShaderNodeSeparateXYZ"); w.links.new(co.outputs["Generated"], sep.inputs[0]); w.links.new(sep.outputs[2], r.inputs[0]); w.links.new(r.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = .9
    e = r.color_ramp.elements; e[0].position = 0; e[0].color = (*hexa("#f2a65a"), 1); e[1].position = .5; e[1].color = (*hexa("#27385c"), 1)
    for p, c in ((.06, "#ee9656"), (.16, "#b5665c"), (.28, "#5b4d74")): q = e.new(p); q.color = (*hexa(c), 1)
    so = bpy.data.objects["soleil"]; so.data.energy = 5; so.data.color = (1, .62, .34); so.rotation_euler = Vector((.75, .5, -.27)).normalized().to_track_quat("-Z", "Y").to_euler()
    from mathutils import noise
    N = 90; vs = []
    for i in range(N + 1):
        for j in range(N + 1):
            x, y = -22 + 44 * i / N, -30 + 40 * j / N; d = max(0, math.hypot(x, y) - 5)
            vs.append(V(x, y, .04 * noise.noise(Vector((x, y, 0))) + d * .10 * (noise.noise(Vector((x * .11, y * .11, 3))) + .15)))
    objet(vs, [(i * (N + 1) + j, i * (N + 1) + j + 1, (i + 1) * (N + 1) + j + 1, (i + 1) * (N + 1) + j) for i in range(N) for j in range(N)], mat("#6a6b38", 1, .35, 1.3, .5), True)
    l = []
    for _ in range(60000):
        x, y = random.uniform(-7, 7), random.uniform(-6, 6.5)
        if math.hypot(x - .6, y) < 1.9: continue
        z = .04 * noise.noise(Vector((x, y, 0))); l.append(((x, y, z), (x + random.gauss(0, .04), y + random.gauss(0, .04), z + random.uniform(.05, .2)), .018))
    brins(l, mat("#84803c", .95, .4, 2, 0))
    def grouper(f, x, y, k=1.0, rot=0):
        av = set(bpy.data.objects); f(); v = vide(x, y); v.scale = (k,) * 3; v.rotation_euler = (0, 0, rot)
        for o in set(bpy.data.objects) - av - {v}:
            if o.parent is None: o.parent = v
    grouper(lambda: B.foyer(0), .6, -.2); grouper(lambda: B.hutte(0), -2.6, -2.4); grouper(lambda: B.hutte(0), 3.4, -2.6)
    D = U.soldats()
    grouper(lambda: U.mammouth(vide(), 1), -2.4, 2.4, 1, -.5)
    for q, x, y, a, i in (("lance_0", 2.2, 1.9, 2.4, 0), ("melee_0", 2.75, 1.5, 2.6, 0), ("tir_0", -.6, 2.9, 2.8, 5), ("villageois_f_0", 1.6, 2.5, 3.0, 1)): grouper(lambda: U.humain(D[q], i, vide()), x, y, 1.05, a)
    for k, (x, y) in enumerate([(-4.8, -3.2), (-5.6, -1.6), (5.2, -2.6), (6, -1), (-4, -5), (4.6, -4.6), (1.4, -4.6), (-1.2, -5), (6.6, 1.2), (-6.8, .4), (7.6, -4), (-7.6, -4.6)]): grouper(lambda: arbre([3, 4, 0][k % 3]), x, y, random.uniform(1.3, 1.9), k)
    c = sc.camera; c.data.type = "PERSP"; c.data.lens = 34; c.location = V(.4, 8.4, 1.75); c.rotation_euler = (V(-.75, -.6, 1.45) - c.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = 2340, 1080; im, _m = rendre()
    Image.fromarray((im[..., :3] * 255).astype(np.uint8)).save(os.path.join(SPRITES, "..", "menu.webp"), quality=88)


if __name__ == "__main__":
    q = sys.argv[1].split(",") if len(sys.argv) > 1 else ["arbres", "roches", "sol", "icones", "affiche"]
    def un(nom, f, w, h, ax, ay):
        neuf(); ombre_sol(); bpy.context.scene.cycles.samples = 32; f(); cadrer(w, h, ax, ay); im, e = separer(*rendre()); ecrire(nom, im); fiche(nom, [w, h, ax, ay, 1, 1])
    if "arbres" in q:
        for v in range(5): un(f"arbre_{v}", lambda: arbre(v), 146, 132, 50, 104)
        for v in range(4): un(f"touffe_{v}", lambda: touffe(v), 36, 28, 18, 18)
    if "roches" in q:
        for v in range(2):
            un(f"rocher_{v}", lambda: roche(v), 112, 80, 52, 50)
            un(f"minerai_{v}", lambda: roche(v + 2, "#5d5048", mat("#c2703a", .4, .25, 8, .1, .75)), 112, 80, 52, 50)
            un(f"filon_{v}", lambda: mine(v), 122, 92, 56, 60)
        un("baies", baies, 88, 66, 42, 44); un("petrole", petrole, 112, 62, 56, 34)
    if "sol" in q:
        texture_sol("t_herbe", "#66703a", ["#7f8a47", "#58652f", "#8f8d4c", "#4d5a2b", "#6f7d3c"], 42000, 9, 1)
        texture_sol("t_terre", "#8a7350", ["#9c845e", "#75603f", "#a8916b", "#6a5538"], 9000, 3, 2)
        texture_sol("t_sable", "#b9a273", ["#c9b487", "#a68f62"], 6000, 2.5, 3)
    if "icones" in q: icones(); pictos()
    if "affiche" in q: affiche()
