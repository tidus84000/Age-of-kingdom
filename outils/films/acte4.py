"""Acte IV, Le grand incendie : les bombardiers à l'aube, Iris, la ligne, la lumière d'Ilin."""
from habits import *
import finition as F
L_, H_ = 960, 408; IPS = {"A": 8, "B": 8, "C": 12, "D": 8}; DUREE = {"A": 6., "B": 5.5, "C": 5.5, "D": 7.}
IRIS = dict(sexe=0, age=.50, race=(.1, .5, .4), muscle=.6, taille=.55, visage=[("cheek/*-cheek-bones-incr", .5)], teint="#8f6548", iris="#3a2412", rides=.1); ILIN = dict(sexe=0, age=.80, race=(.35, .6, .05), poids=.4, taille=.5, visage=[("eyes/*-eye-bag-incr", .6), ("cheek/*-cheek-inner-decr", .5), ("mouth/mouth-laugh-lines-in", .5)], teint="#c0987e", iris="#54707a", rides=.6)


def aile(x, env, corde, z, m, ep=.12, fl=0., fin=.45, dy=0.):
    """Aile symétrique, profil épais, effilée. x : bord d'attaque ; le nez de l'avion est vers +x."""
    vs, fs = [], []; n, p = 16, 14
    for j in range(-n, n + 1):
        u = abs(j) / n; c = corde * (1 - (1 - fin) * u) * (math.sqrt(max(0., 1 - max(0, (u - .86) / .14) ** 2)) * .92 + .08)
        for i in range(p): a = 2 * math.pi * i / p; vs.append((x - corde * .30 - c * .5 * math.cos(a) * 1. + (corde - c) * .1, j / n * env / 2, z + fl * u + ep * corde * .5 * math.sin(a) * (1 - .5 * u) * (.55 + .45 * -math.cos(a) * -1 if False else 1)))
    for j in range(2 * n): fs += [(j * p + i, j * p + (i + 1) % p, (j + 1) * p + (i + 1) % p, (j + 1) * p + i) for i in range(p)]
    me = bpy.data.meshes.new("aile"); me.from_pydata(vs, [], fs); me.materials.append(m); o = bpy.data.objects.new("aile", me); bpy.context.scene.collection.objects.link(o)
    for q in me.polygons: q.use_smooth = True
    return o


def bombardier():
    m = metal("#5a6058", .45, .4); s = metal("#2c2e2e", .5, .4); v = uni("#101820", .08, .2); O = [tube([(-11 + 21 * u, 0, .9 * max(0, .35 - u)) for u in np.linspace(0, 1, 40)], [1.15 * (math.sin(min(1, u * 1.75) * math.pi / 2) ** .8 if u < .57 else math.sqrt(max(.001, 1 - ((u - .57) / .43) ** 2.6))) + .06 for u in np.linspace(0, 1, 40)], m, n=22), aile(3.4, 31, 4.3, .1, m, .15, 1.0), aile(-8.6, 11, 2.5, .8, m, .10)]
    for y in (-3.7, 3.7): f = tube([(-10.6, y, -.6), (-10.4, y, .8), (-10.6, y, 2.6)], [.16, .16, .10], m); f.scale.x = 1; O.append(boite(-10.0, y, -.5, 1.9, .16, 3.0, m, biseau=.07))
    H = []
    for y in (-8.6, -4.4, 4.4, 8.6): z = .25 + abs(y) / 15.5; O.append(tube([(-.2, y, z), (1.2, y, z), (4.4, y, z), (5.0, y, z)], [.12, .55, .62, .40], m, n=18)); H.append((5.15, y, z))
    O.append(tube([(6.6, 0, .75), (7.6, 0, 1.15), (8.6, 0, .85)], [.5, .62, .4], v)); O.append(tube([(9.0, 0, -.15), (10.15, 0, -.05)], [.62, .12], v)); O.append(tube([(-1, 0, 1.0), (.2, 0, 1.45), (1.2, 0, 1.0)], [.35, .55, .35], v)); me = groupe(O); [bpy.data.objects.remove(o) for o in O]; k = N("helice"); e = k.n("BsdfDiffuse"); e.inputs[0].default_value = (.02, .02, .02, 1); t = k.n("BsdfTransparent"); x = k.n("MixShader"); x.inputs[0].default_value = .22; k.l(t.outputs[0], x.inputs[1]); k.l(e.outputs[0], x.inputs[2]); k.l(x.outputs[0], k.out.inputs[0]); dq = revol([(1.75, 0), (1.75, .02)], k.m, n=40); pa = boite(0, 0, 0, 3.4, .22, .05, s); return me, H, dq.data, pa.data, [bpy.data.objects.remove(o) for o in (dq, pa)]


def nuages(n, x0, x1, y0, y1, z, graine, taille=(30, 70), c="#d8c8c4"):
    """Mer de nuages : nappe bosselée très douce."""
    k = N("nuage"); p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); p.inputs["Base Color"].default_value = (*lin(c), 1); p.inputs["Roughness"].default_value = 1.; p.inputs["Subsurface Weight"].default_value = .6; p.inputs["Subsurface Radius"].default_value = (1, .8, .7); p.inputs["Subsurface Scale"].default_value = 3.; co = k.n("TexCoord").outputs["Object"]; k.l(k.relief(k.bruit(.35, 8, co, .4), .8, 1.6), p.inputs["Normal"])
    def f(x, y): q = Vector((x * .011, y * .011, graine)); a = noise.noise(q) * .6 + abs(noise.noise(q * 2.3)) * .7 + abs(noise.noise(q * 5.1)) * .35 + abs(noise.noise(q * 11)) * .16; return z + 26 * a
    return grille("nuages", x0, x1, y0, y1, n, n, f, k.m)


class A_:
    """La formation, au-dessus des nuages."""
    def __init__(s):
        s.sc = scene(L_, H_, 12); ciel("#8a86a4", .7); nuages(420, -420, 420, 10, 900, -62, 3.1); me, H, dq, pa, _ = bombardier(); s.P = []; rg = random.Random(3)
        for i, (x, y, z) in enumerate(((0, 40, 1), (-22, 62, 6), (21, 66, -3), (-46, 88, 11), (-2, 92, 9), (43, 96, 1), (-74, 120, 16), (-26, 126, 14), (24, 130, 8), (70, 134, 4), (-52, 165, 20), (0, 170, 17), (52, 176, 12), (-90, 180, 24))):
            o = copie(me, x, y, z); o["b"] = (x, y, z); q = []
            for h in H: d = bpy.data.objects.new("d", dq); bpy.context.scene.collection.objects.link(d); d.parent = o; d.location = h; d.rotation_euler = (0, math.pi / 2, 0); e = bpy.data.objects.new("e", pa); bpy.context.scene.collection.objects.link(e); e.parent = o; e.location = (h[0] + .05, h[1], h[2]); q.append(e)
            s.P.append((o, q, rg.uniform(0, 6.28)))
        soleil((.55, -1, -.10), "#ffb27a", 8.)
    def pose(s, t):
        for o, q, ph in s.P:
            x, y, z = o["b"]; o.location = (x + .5 * math.sin(t * .7 + ph), y - 3.4 * t, z + .5 * math.sin(t * .9 + ph * 2)); o.rotation_euler = (.03 * math.sin(t * .8 + ph), .02 * math.sin(t * .6 + ph), -math.pi / 2 + .22)
            for e in q: e.rotation_euler = (t * 31 + ph, math.pi / 2, 0); e.rotation_euler = (math.pi / 2 * 0 + t * 31, 0, math.pi / 2)
        k = adouci(t / 6); viser((-10 + 8 * k, -2, -6 + 5.5 * k), (2 + 2 * k, 70, 5), 32)
    def lumiere(s): return Vector((-480, 900, 82))
    def finir(s, x, z, t, i): P = s.ecran(None); c = fond(z, None, (.24, .30, .52), (1.05, .54, .36), (P[0] / L_, P[1] / H_), (3.0, 1.7, .8), (.18, .34)); x = F.poser_ciel(x, z, c, 1500); x = F.brume(x, np.minimum(z, 900), c * .8, .0021, t, 60, .5, 4); return F.finir(F.rayons(x, P, .3) * .80, i, (.95, .98, 1.12), (1.06, 1., .90), 1.1)


class B_:
    """Iris, sur la piste, au premier coup de sirène."""
    def __init__(s):
        s.sc = scene(L_, H_, 14); ciel("#4a4660", .5); s.A = A = acteur(**IRIS); c = cuir("#4a2f1c", "#7c5434"); tunique(A, tissu("#4a4a3c"), c, longue=.62, bottes=cuir("#1a1410"), ecart=.026); crane(A, cuir("#3a2415", "#6a452a", 2.), (1.05, 1.03, 1.03), -.075, .055); lunettes(A); cheveux(A, 9000, .05, ("#100a07", "#2c1c12"), .00026, (0, .6, -.6)); sourcils(A, ("#120b07", "#2a1a10"), 900); vetement(A, ["helper-tights"], lambda p: A["tete"][2] - .24 < p.z < A["tete"][2] - .09 and abs(p.x) < .11, .034, tissu("#c9bea6", "#ece4d2", trame=.5), .014, "echarpe", .03); cl = vetement(A, ["helper-tights"], lambda p: A["tete"][2] - .30 < p.z < A["tete"][2] - .17 and abs(p.x) < .17, .042, cuir("#8a6a44", "#b08a5c"), .010, "col"); A["poils"].append(Poils(cl, 16000, .022, poil("#a88a62", "#dcc49a"), A["rng"], couche=(0, 0, .2), couchage=.3, ray=.0003, meches=900)); A["rig"].location = (0, 0, 0)
        grille("piste", -60, 60, -3, 140, 40, 40, lambda x, y: 0., uni("#2c2d30", .5, bosse=.01, ech=2)); me, H, dq, pa, _ = bombardier()
        for x, y, r in ((-9, 17, .7), (14, 26, 2.5)): copie(me, x, y, 2.3, r, .62)
        s.fu = [(fumee(x, y, 0, l, h, "#241c1a", .95, i, .22, "#ff6a20", 1.4), i) for i, (x, y, l, h) in enumerate(((10, 62, 20, 34), (-26, 80, 26, 44), (34, 95, 26, 40)))]; s.f = point((9, 40, 4), "#ff7a2c", 9000, 2.); s.cl = lampe((1.6, -1.0, 2.1), "#ff9a5c", 34, .5, (0, 0, 1.55)); lampe((-1.8, .9, 2.4), "#8fa8e0", 60, .5, (0, 0, 1.5)); viser((.4, -1.5, 1.6), (0, 0, 1.55), 55); s.T = [boite(rgx, 30 + 12 * j, 0, .2, .2, .12, uni("#ff5a3c", .4, 0, 20.)) for j in range(8) for rgx in (-5, 5)]
    def ecl(s, t): return max(0, 1 - abs(t - 1.7) / .16) + .8 * max(0, 1 - abs(t - 4.4) / .2)
    def pose(s, t):
        A = s.A; zero(A); leve = adouci((t - .7) / .8); suit = adouci((t - 3.2) / 1.6); tourner(A, "Spine1", (1, 0, 0), .05 + .014 * math.sin(t * 2.3)); regard(A, .16 - .42 * leve, -.25 + .20 * leve + .42 * suit, (.10 * leve, .10 * suit), .06 + cligne(t, (.8, 3.1)), parole(t, 1.9, 4.6)); bras_ballants(A); A["corps"].data.shape_keys.key_blocks["eyebrows-left-inner-up"].value = A["corps"].data.shape_keys.key_blocks["eyebrows-right-inner-up"].value = .45 * leve; bpy.context.view_layer.update(); [q.maj((-.3 - .2 * math.sin(t * 5), 0, 0)) for q in A["poils"]]; [f(t, .12) for f, i in s.fu]; e = s.ecl(t); s.cl.data.energy = 34 + 130 * e; s.f.data.energy = 9000 * (1 + 2.5 * e + .2 * math.sin(t * 12)); T = tete_monde(A); k = adouci(t / 5.5); viser((.52 - .24 * k, -1.30 + .16 * k, 1.42), T + Vector((.02, 0, -.05)), 52, T, 2.8)
    def finir(s, x, z, t, i): e = s.ecl(t); c = fond(z, None, (.10, .09, .17), (.62, .26, .14), (.7, .8), (.7, .28, .08), (.5, .4)) * (1 + 1.6 * e); x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 200), np.array((.30, .15, .10)) * (1 + 1.5 * e), .0085, t, 40, .8, 5); x = F.neige(x, z, t, 200, (-.7, .7), (2.6, .8, .2), 2.6, 9, 1.4, 14., 1 / 60, .0028); x = F.neige(x, z, t, 160, (-.4, -.25), (.10, .09, .09), 2.6, 5, 1.2, 10., 1 / 80, .004); return F.finir(x * 1.25, i, (.94, .98, 1.10), (1.06, 1., .92))


class C_:
    """La ligne."""
    EXPL = ((.35, -9, 24), (1.25, 8, 19), (2.15, -3, 34), (2.95, 14, 27), (3.7, -12, 21), (4.45, 4, 17))
    def __init__(s):
        s.sc = scene(L_, H_, 9); ciel("#5a5450", .45); f = lambda x, y: .55 * noise.noise(Vector((x * .16, y * .16, 2))) + .22 * noise.noise(Vector((x * .5, y * .5, 5))) - 1.1 * math.exp(-((y - 4.5 - 1.2 * math.sin(x * .2)) / 1.1) ** 2) - sum(1.2 * math.exp(-((x - a) ** 2 + (y - b) ** 2) / 3.2) - .4 * math.exp(-(math.hypot(x - a, y - b) - 2.4) ** 2 / .5) for a, b in ((-8, 16), (6, 13), (12, 24), (-15, 27), (1, 28))); s.f = f; terre = uni("#4a3c2e", .9, bosse=.10, ech=2.5); grille("sol", -60, 60, -6, 150, 420, 420, f, terre); s.C = Capture(CMU + "/009/09_01.bvh", 2, None, 3).boucler(18, 34); s.L = []; rg = random.Random(7); ol = tissu("#4a4c38", "#66684c"); ca = metal("#4c5040", .6, .4); fu_ = cuir("#3a2416", "#5a3a24"); ac = metal("#2c2e30", .4)
        for i in range(11):
            a = acteur(sexe=1, age=.5, muscle=.6, graine=i, teint="#9a7658"); tunique(a, ol, ol, longue=.45, bottes=cuir("#1c140e"), ecart=.024); casque_guerre(a, ca, "bord"); q = boite(0, 0, 0, .30, .14, .36, tissu("#5a5440"), biseau=.04); a["sac"] = q; g = groupe([tube([(0, .42, -.05), (0, .12, 0)], [.035, .026], fu_), tube([(0, .15, 0), (0, -.45, .02)], [.024, .018], fu_), tube([(0, -.1, .03), (0, -.78, .03)], [.011, .010], ac)]); a["fu"] = copie(g, 0, 0, 0); a["p"] = (rg.uniform(-9, 9), rg.uniform(3.5, 16) if i > 2 else 1.2 + i * 1.5, rg.random()); s.L.append(a)
        for o in [o for o in bpy.data.objects if o.name.startswith("tube") and not o.parent]: bpy.data.objects.remove(o)
        bo = cuir("#2a2018", "#4a3a2c")
        for x in np.arange(-24, 24, 2.6): z = f(x, 9 + 1.5 * math.sin(x)); tube([(x - .1, 9 + 1.5 * math.sin(x), z - .2), (x + .1, 9 + 1.5 * math.sin(x), z + 1.25)], [.05, .04], bo)
        for h in (.45, .8, 1.15): tube([(x, 9 + 1.5 * math.sin(x) + .06 * math.sin(x * 9), f(x, 9 + 1.5 * math.sin(x)) + h + .06 * math.cos(x * 7 + h * 9)) for x in np.arange(-24, 24, .25)], [.008] * 192, ac, n=5)
        for x, y, h in ((-13, 30, 7), (10, 38, 8), (19, 26, 6), (-22, 44, 9)): tube([(x, y, f(x, y) - .3), (x + .3, y, f(x, y) + h * .5), (x + .1 * h, y, f(x, y) + h)], [.28, .18, .05], bo); tube([(x + .25, y, f(x, y) + h * .45), (x + 1.5, y, f(x, y) + h * .72)], [.10, .03], bo)
        # le char
        O = [boite(0, 0, .55, 5.6, 2.5, .75, ca, biseau=.12), boite(-.3, 0, 1.25, 2.6, 2.0, .75, ca, biseau=.2), tube([(1.0, 0, 1.6), (4.2, 0, 1.75)], [.10, .075], ac)]
        for y in (-1.35, 1.35): O.append(boite(0, y, .1, 5.9, .55, 1.0, ac, biseau=.35)); O += [revol([(.34, 0), (.34, .1)], ca, -2.2 + .88 * q, y - .05, .42, 20) for q in range(0)]
        s.char = copie(groupe(O), 0, 0, 0); [bpy.data.objects.remove(o) for o in O]; s.E = []
        for i, (q, x, y) in enumerate(s.EXPL): l = point((x, y, f(x, y) + 1.6), "#ffa050", 0, .8); fl = flammes(x, y, f(x, y) - .3, 5.5, 5.0, i); fm = fumee(x, y + .3, f(x, y) - .4, 8, 11, "#2c2520", .95, i, .35, None, 1.8); g = grille("gerbe", 0, 1, 0, 1, 16, 16, lambda a, b: 0., terre); M = np.random.default_rng(i); s.E.append((q, l, fl, fm, (x, y, f(x, y)), g, M.uniform(0, 6.28, 64), M.uniform(1.2, 4.5, 64), M.uniform(5, 11, 64), M.uniform(.05, .2, 64)))
        soleil((-.5, -1, -.30), "#ffb48a", 3.2)
    def pose(s, t):
        for a in s.L:
            v = foulee(a, s.C); x, y, ph = a["p"]; q = (t + ph * 3) * 40 / .97 * len(s.C.im) / 30 * .8; Y = y + (q - ph * 3 * 33) * v * .62; marcher(a, s.C, q, x + .4 * math.sin(t + ph * 9), Y, s.f(x, Y), math.pi + .12 * math.sin(ph * 20), penche=.34, bras=False); r = a["rig"]; b = r.pose.bones["Spine1"].tail; p = Vector((-.08, b.y - .24, b.z - .26 + .03 * math.sin(q * .5))); membre(a, "RightArm", "RightForeArm", p + Vector((-.10, .16, -.02)), (-1, .5, -.5)); membre(a, "LeftArm", "LeftForeArm", p + Vector((.14, -.14, .08)), (1, .4, -.7)); bpy.context.view_layer.update(); a["fu"].location = r.matrix_world @ p; a["fu"].rotation_euler = (.35, 0, r.rotation_euler.z + .5); a["sac"].location = r.matrix_world @ (b + Vector((0, .20, -.24))); a["sac"].rotation_euler = (.35, 0, r.rotation_euler.z)
        x, y = -7.5 + .3 * t, 15 + 1.5 * t; s.char.location = (x, y, s.f(x, y) + .1); s.char.rotation_euler = (.04 * math.sin(t * 2), -.10 + .05 * math.sin(t * 1.4), math.pi / 2 - .15); sec = 0.
        for q, l, fl, fm, (x, y, z), g, an, vr, vz, ta in s.E:
            u = t - q; vif = 0 <= u; l.data.energy = 60000 * math.exp(-u * 7) if vif else 0; [setattr(o, "hide_render", not (0 <= u < .42)) for o in fl.plans]; fm.objet.hide_render = not vif
            if 0 <= u < .42: fl(u * 2 + q, 3.0 * (1 - u / .5), .35 + 1.2 * math.sqrt(u / .42))
            if vif: e = 1 - math.exp(-u * 3.2); fm(u * 1.4 + q, .06); fm.objet.scale = (8 * (.25 + .85 * e), 11 * (.2 + .9 * e), 1); fm.objet.location.z = z - .4 + 11 * (.2 + .9 * e) / 2; sec += math.exp(-u * 4)
            g.hide_render = not (0 <= u < 2.2); P = np.zeros((256, 3), np.float32) - 50
            if 0 <= u < 2.2: X = x + np.cos(an) * vr * u; Y = y + np.sin(an) * vr * u; Z = z + vz * u - 4.9 * u * u; T = ta * (Z > z - .3); P = np.stack([np.stack([X + T * a, Y + T * c, Z + T * d], 1) for a, c, d in ((-1, 0, 0), (0, 1, -.6), (1, .2, .3), (0, -.6, 1))], 1).reshape(-1, 3).astype(np.float32)
            if g.data.vertices and len(g.data.polygons) != 128: g.data.clear_geometry(); g.data.from_pydata(P.tolist(), [], [t_ for i in range(64) for t_ in ((i * 4, i * 4 + 1, i * 4 + 2), (i * 4, i * 4 + 2, i * 4 + 3))])
            else: g.data.vertices.foreach_set("co", P.ravel())
            g.data.update()
        k = t / 5.5; j = .06 * min(1.5, sec); viser((-1.2 + 1.6 * k + j * math.sin(t * 61), -2.2 + 2.4 * k, 1.25 + .12 * math.sin(t * 7) + j * math.cos(t * 53)), (.5 + 1.2 * k, 22, 1.5 + j), 30)
    def ecl(s, t): return sum(math.exp(-(t - q) * 9) for q, _, _ in s.EXPL if t >= q)
    def finir(s, x, z, t, i): e = min(1.4, s.ecl(t)); c = fond(z, None, (.20, .19, .20), (.62, .40, .27), (.62, .55), (.7, .38, .18), (.4, .35)) * (1 + .5 * e); x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 200), np.array((.46, .30, .20)) * (1 + .7 * e), .018, t, 60, .9, 5); x = F.neige(x, z, t, 900, (1.6, -.5), (.10, .08, .07), 1.9, 5, 1.3, 14., 1 / 60, .006); x = F.neige(x, z, t, 240, (1., .9), (2.6, .9, .25), 1.9, 9, 1.6, 16., 1 / 50, .003); return F.finir(x * 1.05, i, (.97, .99, 1.06), (1.06, 1., .90), .85)


class D_:
    """Le cœur s'allume."""
    def __init__(s):
        s.sc = scene(L_, H_, 14); ciel("#0c1420", .3); mu = uni("#3c4448", .55, .3, bosse=.004, ech=3); sol = uni("#22282c", .22, .2); boite(0, 4, -.1, 16, 18, .1, sol); boite(0, 8.6, 0, 16, .3, 6, mu); ac = metal("#8a9298", .3, .3); no = metal("#2a2e32", .4)
        for x in np.arange(-7, 7.1, 1.4): boite(x, 8.4, 0, .16, .16, 6, no)
        revol([(1.5, 0), (1.5, .22), (1.25, .30), (1.2, .55), (.62, .62), (.60, .70)], ac, 0, 5, 0, 60); revol([(.60, 3.1), (1.0, 3.2), (1.2, 3.35), (1.2, 4.2), (.5, 4.5), (.4, 6.)], ac, 0, 5, 0, 60)
        for i in range(6): a = i * math.pi / 3 + .3; tube([(1.05 * math.cos(a), 5 + 1.05 * math.sin(a), .5), (1.32 * math.cos(a), 5 + 1.32 * math.sin(a), 1.9), (1.05 * math.cos(a), 5 + 1.05 * math.sin(a), 3.3)], [.06, .06, .06], ac)
        k = N("coeur"); e = k.n("Emission"); co = k.n("TexCoord").outputs["Object"]; s.mp = k.n("Mapping"); k.l(co, s.mp.inputs["Vector"]); k.l(k.rampe(k.bruit(3.2, 6, s.mp.outputs[0], 1.4), (.35, (.02, .18, .9)), (.55, (.15, .65, 1.)), (.7, (.85, .97, 1.))), e.inputs[0]); s.e = e.inputs[1]; k.l(e.outputs[0], k.out.inputs[0]); bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=40, radius=.52, location=(0, 5, 1.9)); s.co = bpy.context.object; s.co.data.materials.append(k.m); [setattr(p, "use_smooth", True) for p in s.co.data.polygons]; s.l = point((0, 4.3, 1.9), "#7fc4ff", 0, .5); s.an = [tube([(r * math.cos(a), 0, r * math.sin(a)) for a in np.linspace(0, 6.2832, 61)], [.018] * 61, ac) for r in (.74, .86, .98)]
        for o in s.an: o.location = (0, 5, 1.9)
        s.A = A = acteur(**ILIN); bl = tissu("#b9bec2", "#e6e9ea", trame=.7); tunique(A, tissu("#2c3036"), tissu("#4a5058"), longue=.6); b_ = vetement(A, ["helper-tights"], lambda p: p.z > A["tete"][2] * .52 and (abs(p.x) > .05 or p.y > -.02), .034, bl, .010, "blouse", .02); vetement(A, ["helper-skirt"], lambda p: p.z > A["tete"][2] * .32 and (abs(p.x) > .05 or p.y > 0), .036, bl, .008, "pan", .02); cheveux(A, 14000, .13, ("#7c7a7a", "#c9c6c2"), .00022, (0, 1.7, 0), .014); sourcils(A, ("#55504c", "#8a8580"), 700); A["rig"].location = (.56, 1.25, 0); s.G = []
        for x, y, r in ((-2.8, 3.2, -.9), (2.9, 3.5, .9), (-3.6, 5.2, -1.5)): a = acteur(sexe=1 if x > 0 else 0, age=.6, graine=int(y * 9), teint="#a8826a"); tunique(a, tissu("#2c3036"), bl, longue=.32); a["p"] = (x, y, math.pi + r); cheveux(a, 5000, .07, ("#1c120c", "#4a3020"), .0005, (0, .8, -1)); s.G.append(a)
        for x in (-2.7, 2.7): boite(x, 2.6 if x < 0 else 2.9, 0, 1.3, .6, .95, no); [boite(x - .45 + .16 * q, 2.3 if x < 0 else 2.6, .96, .05, .05, .03, uni(("#ff5038", "#4cff8a", "#ffc04a")[q % 3], .4, 0, 12.), biseau=0.) for q in range(6)]
        s.r = lampe((3.5, 6.5, 4.8), "#ff5038", 60, .6, (0, 3, 1)); s.cl = lampe((-1.5, -.1, 2.2), "#a9c4ea", 42, .7, (.62, 1.7, 1.5)); viser((-.2, -.4, 1.5), (0, 5, 1.8), 40)
    def pose(s, t):
        mo = adouci((t - .4) / 3.4); fin_ = adouci((t - 5.0) / .9); f = (.12 + .88 * mo ** 2) * (1 + .12 * math.sin(t * (9 + 20 * mo))); s.e.default_value = 1.2 + 6 * f + 150 * fin_; s.l.data.energy = 20 + 330 * f + 9000 * fin_; s.mp.inputs["Location"].default_value = (t * .6, t * .9, -t * .7); s.co.scale = (.62 + .38 * mo + .05 * math.sin(t * 21) * mo,) * 3; v = .8 * t + 1.6 * t * t * .5
        for i, o in enumerate(s.an): o.rotation_euler = ((.5 + i) * v * .7, i * 1.1, v * (1.1 - .5 * i))
        s.r.data.energy = 60 * (.5 + .5 * math.sin(t * 6.28)); A = s.A; tour = adouci((t - 1.5) / .8); zero(A); A["rig"].rotation_euler = (0, 0, math.pi + .35 + 1.45 * tour); tourner(A, "Spine1", (1, 0, 0), .05 + .012 * math.sin(t * 1.9)); regard(A, .03, .10 + .22 * tour - .75 * adouci((t - 4.7) / .6), (0, .10 * tour), .06 + cligne(t, (1.6, 3.6)), parole(t, 2.1, 5.0)); bras_ballants(A, .13)
        for i, a in enumerate(s.G): zero(a); a["rig"].location = (a["p"][0], a["p"][1], 0); a["rig"].rotation_euler = (0, 0, a["p"][2] + .05 * math.sin(t + i)); b = a["rig"].pose.bones["Spine1"].tail; [membre(a, g + "Arm", g + "ForeArm", (u * (.16 + .05 * math.sin(t * 2 + i)), b.y - .36, b.z - .34 + .55 * fin_), (u, .4, -.6)) for g, u in (("Right", -1), ("Left", 1))]
        bpy.context.view_layer.update(); [q.maj((0, 0, 0)) for a in [A] + s.G for q in a["poils"]]; k = adouci(t / 7); T = tete_monde(A); viser((-.42 + .30 * k, -.75 + .45 * k, 1.44 + .03 * k), (.02 + .16 * k, 4, 1.66), 33 + 4 * k, (T + Vector((0, .5, 0))) if t < 9 else None, 4.)
    def lumiere(s): return Vector((0, 5, 1.9))
    def finir(s, x, z, t, i): P = s.ecran(None); mo = adouci((t - .4) / 3.4); bl = adouci((t - 5.3) / 1.0); x = F.brume(x, np.minimum(z, 30), np.array((.030, .055, .095)) * (1 + 5 * mo), .035, t, 10, .7, 5); x = F.neige(x, z, t, 160, (.05, .10), (.4, .7, 1.1), 2.2, 4, 1., 7., 1 / 90, .0014); x = F.rayons(x, P, .22 + .3 * mo); y = F.finir(x * 1.15, i, (.93, 1., 1.12), (.98, 1., 1.04)); return y * (1 - bl) + np.array((.965, .985, 1.)) * bl * (1 - .72 * adouci((t - 6.0) / .9))


PLANS = {"A": A_, "B": B_, "C": C_, "D": D_}; ORDRE = "ABCD"; ACTE, TITRE = "ACTE IV", "LE GRAND INCENDIE"
VOIX = [("B", 1.9, ["Ils arrivent.", .5, "Et ils n'ont pas fini d'arriver."], 3, .95, "Lieutenante Iris", "Ils arrivent. Et ils n'ont pas fini d'arriver."), ("D", 2.0, ["Si je l'allume...", .3, "qui saura l'éteindre ?"], 4, .92, "Professeure Ilin", "Si je l'allume… qui saura l'éteindre ?")]


def ambiance(s):
    d = s.debut; T = s.total; s.moteur([(0, .2), (3, 1), (d["B"], .9), (d["B"] + .3, .35), (d["C"], .45), (d["C"] + .3, .15), (d["D"], .1), (d["D"] + .2, 0), (T, 0)], 58, .55); s.vent([(0, .5), (d["B"], .5), (d["B"] + .3, .35), (d["D"], .3), (d["D"] + .2, 0), (T, 0)])
    x = np.arange(int(R_ * 5.2)) / R_; f = 420 + 230 * np.sin(2 * np.pi * x / 2.6 - 1.5); s.poser(np.sin(2 * np.pi * np.cumsum(f) / R_) * np.minimum(1, x) * np.minimum(1, (5.2 - x) * 2) * .5 + 0, d["B"] + .1, .16)
    for q, v in ((1.65, .45), (4.35, .4)): s.explosion(d["B"] + q, v)
    for q, a, b in C_.EXPL: s.explosion(d["C"] + q, min(1.1, 20 / math.hypot(a, b)))
    for i in range(34): s.pas(d["C"] + .1 + i * .16, .12)
    s.fichier("voix/clameur_0.ogg", d["C"] + .5, .28, 1., True); s.grondement([(0, 0), (d["D"], 0), (d["D"] + 1, .3), (d["D"] + 5, 1.1), (d["D"] + 6.2, .5), (T, 0)], .6, 45, 210); [s.bip(d["D"] + .4 + i, .20, 940) for i in range(5)]
    y = np.arange(int(R_ * 5.)) / R_; s.poser(np.sin(2 * np.pi * np.cumsum(180 + 900 * (y / 5) ** 3) / R_) * (y / 5) ** 2 * .5, d["D"] + .6, .28); s.musique("age_6.ogg", [(0, 0), (.6, .55), (d["B"], .5), (d["B"] + 1.6, .25), (d["C"], .4), (d["C"] + .4, .75), (d["D"], .5), (d["D"] + .5, .2), (d["D"] + 5.2, .35), (T - 1, .55), (T, 0)])


R_ = 44100
