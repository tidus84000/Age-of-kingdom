"""Acte V, Vers les étoiles : la ville sous la pluie, Ama, la fusée à l'aube, le départ."""
from habits import *
import finition as F
L_, H_ = 960, 408; IPS = {"A": 24, "B": 8, "C": 8, "D": 12}; DUREE = {"A": 6., "B": 5.5, "C": 5., "D": 8.}
AMA = dict(sexe=0, age=.55, race=(.08, .17, .75), muscle=.6, taille=.6, visage=[("cheek/*-cheek-bones-incr", .5)], teint="#6b4330", iris="#2a180e", rides=.2)


def fusee():
    """Trois étages blancs et quatre propulseurs, 52 m. Origine sous les tuyères."""
    b = uni("#d6d9dc", .35, .1, bosse=.002, ech=1); n = uni("#1c1f24", .5); o = uni("#c4552a", .45); m = metal("#8c8f94", .35, .5); O = [revol([(1.9, 3), (1.9, 26), (1.9, 26.05)], b), revol([(1.92, 26), (1.92, 27.4)], n), revol([(1.9, 27.4), (1.9, 38)], b), revol([(1.92, 38), (1.92, 38.9)], o), revol([(1.9, 38.9), (2.3, 40), (2.3, 45), (2.1, 47.2), (1.5, 49.6), (.7, 51.4), (.02, 52.2)], b), revol([(1.5, 3), (1.9, 3.02)], n)]
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4; x, y = 2.95 * math.cos(a), 2.95 * math.sin(a); O += [revol([(1.05, 2.6), (1.05, 17), (.9, 18.4), (.5, 20), (.03, 21)], b, x, y), revol([(1.07, 15.2), (1.07, 16.2)], o, x, y), revol([(.45, 2.7), (.62, 1.6), (.95, .2)], m, x, y), revol([(1.07, 5), (1.07, 5.6)], n, x, y)]
    for i in range(5): a = i * 1.2566; O.append(revol([(.3, 3), (.4, 1.9), (.62, .5)], m, 1.05 * math.cos(a) * (i > 0), 1.05 * math.sin(a) * (i > 0)))
    me = groupe(O); [bpy.data.objects.remove(q) for q in O]; return me


def treillis(x, y, h, l, m, ep=.14):
    O = [boite(x + sx * l / 2, y + sy * l / 2, 0, ep, ep, h, m, biseau=0) for sx in (-1, 1) for sy in (-1, 1)]; n = int(h / l)
    for i in range(n):
        z0, z1 = i * h / n, (i + 1) * h / n; c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        for q in range(4): (a, b), (c_, d) = c[q], c[(q + 1) % 4]; O += [tube([(x + a * l / 2, y + b * l / 2, z0), (x + c_ * l / 2, y + d * l / 2, z1)], [ep * .35] * 2, m, n=6), tube([(x + a * l / 2, y + b * l / 2, z1), (x + c_ * l / 2, y + d * l / 2, z1)], [ep * .4] * 2, m, n=6)]
    me = groupe(O); [bpy.data.objects.remove(o) for o in O]; return copie(me, 0, 0, 0)


def pas_de_tir():
    ac = metal("#5a4a44", .55, .5); be = uni("#6a6c70", .8, bosse=.02, ech=1); t = treillis(-7.6, 0, 56, 4.2, ac, .3); boite(0, 0, -1.6, 26, 26, 1.6, be, biseau=.2); [boite(-4.2, 0, z, 4.6, .9, 1.1, ac) for z in (24, 37, 43)]; [treillis(x, y, 62, 1.6, ac, .16) for x, y in ((-24, 22), (26, 18))]; return t


class A_:
    """La ville, la pluie, le signal. L'agent Vega de dos."""
    def __init__(s):
        s.sc = scene(L_, H_, 12); ciel("#141b30", .35); sol = uni("#0c0e12", .07, 0, 0, .006, 3); grille("rue", -40, 40, -10, 220, 4, 4, lambda x, y: 0., sol); rg = random.Random(11); mu = [uni(c, .5, .1) for c in ("#1a1e28", "#20222a", "#161a22")]; fe = [uni(c, .4, 0, f) for c, f in (("#ffb765", .75), ("#7fb4f0", .5), ("#ffcf94", .45))]; vi = [uni(c, .3, 0, f) for c, f in (("#ff9a4c", .30), ("#4c8fd0", .22), ("#c04c9a", .22))]; ne = [uni(c, .4, 0, 4.5) for c in ("#ff2f7a", "#26d9ff", "#ffb02e", "#8a5bff", "#38ffb0")]; s.N = []
        for c in (-1, 1):
            y = -2.
            while y < 190:
                l = rg.uniform(9, 17); h = rg.uniform(16, 40) + y * .16; x = c * (8.5 + 5); boite(x, y + l / 2, 0, 10, l - .5, h, rg.choice(mu), biseau=.05); f = rg.choice(fe); V = []; X = c * 8.45
                for z in np.arange(4.2, h - 1.5, 2.9):
                    for yy in np.arange(y + 1, y + l - 1.4, 1.9):
                        if rg.random() < (.42 if y < 110 else .3): V.append((X, yy, z))
                if V: me = bpy.data.meshes.new("v"); me.from_pydata([(a, b + q, d + r) for a, b, d in V for q, r in ((0, 0), (1.2, 0), (1.2, 1.7), (0, 1.7))], [], [(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 3) for i in range(len(V))]); me.materials.append(f); copie(me, 0, 0, 0)
                if y < 120:
                    for q in range(rg.randint(1, 3)): z = rg.uniform(3.6, 13); n = rg.choice(ne); v = rg.random() < .55; o = boite(X - c * .7, y + rg.uniform(1.5, l - 1.5), z, .18 if v else 1.1, .9 if v else .14, rg.uniform(2.4, 5) if v else .5, n, biseau=.03); s.N.append((o, rg.random()))
                    boite(X - c * .03, y + l / 2, .4, .1, l - 2.4, 2.4, rg.choice(vi), biseau=0); boite(X - c * .7, y + l / 2, 3.05, 1.5, l - 1.5, .12, mu[0])
                y += l + rg.choice((0, 0, 2.5))
        # la tour du signal, au bout de la rue
        T = uni("#12141c", .4, .2); tube([(0, 150, 0), (0, 150, 40), (0, 150, 78), (0, 150, 96)], [5.2, 3.0, 1.7, .5], T, n=24); revol([(1.8, 0), (6.2, 2.0), (6.4, 3.4), (2, 5.4)], T, 0, 150, 70, 40); s.rg_ = uni("#ff2418", .4, 0, 1.); s.ro = [n for n in s.rg_.node_tree.nodes if n.type == "BSDF_PRINCIPLED"][0].inputs["Emission Strength"]; revol([(6.3, 0), (6.5, .4), (6.3, .8)], s.rg_, 0, 150, 72.4, 40); bpy.ops.mesh.primitive_uv_sphere_add(radius=1.9, location=(0, 150, 97)); bpy.context.object.data.materials.append(s.rg_); s.l = point((0, 138, 92), "#ff2a1c", 0, 2.)
        s.C = Capture(CMU + "/007/07_01.bvh", 2, None, 4).boucler(24, 40); s.V = v = acteur(sexe=0, age=.5, muscle=.5, taille=.65, graine=4, teint="#8a6048"); no = cuir("#15161a", "#2c2e36"); tunique(v, tissu("#15171c"), no, longue=.86, bottes=no); cheveux(v, 9000, .10, ("#0c0a0a", "#241e1c"), .0004, (0, .8, -1)); s.P = []; pa = tissu("#1c1e24", "#30343c")
        for i in range(6): a = acteur(sexe=i % 2, age=.5, graine=20 + i, teint="#8a6650"); tunique(a, tissu("#17191e"), pa, longue=.5, bottes=no); a["p"] = (rg.choice((-1, 1)) * rg.uniform(3.4, 6.6), rg.uniform(9, 34), rg.random(), rg.random() < .5); g = groupe([tube([(0, 0, -.75), (0, 0, .32)], [.010, .008], no), revol([(.62, 0), (.50, .14), (.28, .25), (.01, .30)], uni(("#20242e", "#7a1f2a", "#2a4a5c")[i % 3], .3), n=16)]); a["para"] = copie(g, 0, 0, 0); s.P.append(a)
        for o in [o for o in bpy.data.objects if (o.name.startswith("tube") and o.location.length == 0 and len(o.data.vertices) < 60)]: o.hide_render = o.hide_render
        lampe((-5.5, 1.5, 4), "#26c4ff", 90, .8, (0, 5, 1.2)); lampe((5.8, 3.5, 4), "#ff2f7a", 90, .8, (0, 5.5, 1.2))
    def bat(s, t): return max(0, math.sin(t * 2.6 - .6)) ** 3
    def pose(s, t):
        e = s.bat(t); s.ro.default_value = 2 + 70 * e; s.l.data.energy = 5e4 * e
        for o, ph in s.N: o.hide_render = ph > .86 and math.sin(t * 43 + ph * 90) > .55
        v = s.V; f = foulee(v, s.C); q = t * 30 / 1.0 * .9; Y = 3.4 + q * f; arret = 0; marcher(v, s.C, q, .55, Y, 0, math.pi); [w.maj((0, .05, 0)) for w in v["poils"]]
        for a in s.P: x, y, ph, sens = a["p"]; f = foulee(a, s.C); q = (t + ph) * 30 * .85; marcher(a, s.C, q, x, y + (q - ph * 25) * f * (1 if sens else -1), 0, math.pi if sens else 0, bras=True); b = a["rig"].pose.bones["Spine1"].tail; p = Vector((-.14, b.y - .20, b.z - .16)); membre(a, "RightArm", "RightForeArm", p, (-1, .5, -.6)); bpy.context.view_layer.update(); a["para"].location = a["rig"].matrix_world @ (p + Vector((0, 0, .72))); a["para"].rotation_euler = (.06, 0, a["rig"].rotation_euler.z)
        k = adouci(t / 6); viser((-.45 + .3 * k, -.4 + 3.2 * k, 1.25 + .55 * k), (.15, 30, 8.6 + 2.6 * k), 26)
    def lumiere(s): return Vector((0, 150, 97))
    def finir(s, x, z, t, i): P = s.ecran(None); e = s.bat(t); c = fond(z, None, (.020, .030, .075), (.16, .12, .24), None, larg=(.5, .5)) * (1 + 0 * e); x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 230), np.array((.045 + .16 * e, .034, .075)), .0065, t, 60, .6, 4); x = F.rayons(x, P, .5 * e); x = F.pluie(x, z, t, 1100, (.20, .24, .34)); return F.finir(x * 1.25, i, (.93, .99, 1.12), (1.05, 1., .97), 1.12)


class B_:
    """Ama ferme son casque."""
    def __init__(s):
        s.sc = scene(L_, H_, 18); ciel("#1c2230", .35); s.A = A = acteur(**AMA); cheveux(A, 12000, .018, ("#0a0706", "#1c1310"), .00026, (0, .5, .2)); sourcils(A, ("#0a0605", "#1c120c"), 900); s.m = poing(A); scaphandre(A); gant(A, s.m, tissu("#8f959c", "#b9bfc6", .75, .5), metal("#b9bec4", .25, .3)); ac = metal("#6c7278", .4, .4); no = metal("#23262b", .45)
        boite(0, 1.7, 0, 5, .15, 3.4, no); [boite(x, 1.6, 0, .10, .10, 3.4, ac) for x in (-1.7, -.85, 0, .85, 1.7)]; [boite(0, 1.6, z, 5, .06, .06, ac) for z in (1.0, 1.55, 2.1)]; rg = random.Random(2)
        for i in range(46): boite(rg.uniform(-1.7, 1.7), 1.56, rg.uniform(1.0, 2.2), rg.choice((.03, .05, .14)), .03, .025, uni(rg.choice(("#ff8a3c", "#57d0ff", "#7dff9a", "#ffe08a")), .4, 0, rg.uniform(3, 12)), biseau=0.)
        # le boîtier de poitrine et son harnais
        z = A["tete"][2]; y = min(v.co.y for v in A["corps"].data.vertices if z - .44 < v.co.z < z - .32 and abs(v.co.x) < .08) - .06; pz = z - .43; gr = uni("#aab0b7", .5, .2, bosse=.002, ech=8)
        for o in [boite(0, y, pz, .23, .10, .135, gr, biseau=.018), boite(-.055, y - .052, pz + .06, .07, .008, .045, uni("#0b1a22", .15, 0, 0), biseau=.004), boite(-.055, y - .057, pz + .075, .05, .002, .004, uni("#57d0ff", .4, 0, 5.), biseau=0), boite(-.065, y - .057, pz + .088, .03, .002, .004, uni("#57d0ff", .4, 0, 5.), biseau=0)] + [boite(.02 + .028 * i, y - .054, pz + .08, .013, .010, .013, uni(c, .4, 0, 4.), biseau=.003) for i, c in enumerate(("#ff8a3c", "#7dff9a", "#ff5038"))] + [boite(.045, y - .054, pz + .035, .07, .012, .020, no, biseau=.004)]: attache(A, o, "Spine1")
        # la braise, dans sa lanterne : ce que l'on porte depuis le premier film
        s.lan = groupe([revol([(.055, 0), (.06, .012), (.05, .02)], ac), revol([(.05, .15), (.06, .158), (.02, .20)], ac)] + [tube([(.05 * math.cos(a), .05 * math.sin(a), .01), (.05 * math.cos(a), .05 * math.sin(a), .16)], [.004, .004], ac) for a in (.4, 1.97, 3.54, 5.11)] + [tube([(-.055, 0, .265), (.055, 0, .265)], [.0095, .0095], cuir("#2a1a10", "#4a3020")), tube([(-.045, 0, .165), (-.060, 0, .21), (-.060, 0, .262), (-.05, 0, .265)], [.0028] * 4, ac), tube([(.045, 0, .165), (.060, 0, .21), (.060, 0, .262), (.05, 0, .265)], [.0028] * 4, ac)]); [bpy.data.objects.remove(o) for o in [o for o in bpy.data.objects if o.name.startswith(("revol", "tube")) and o.parent is None and o.location.length < .001]]; s.la = copie(s.lan, -.15, -.40, 1.06); s.fl = flammes(-.15, -.40, 1.075, .05, .11, 6); s.l = point((-.15, -.42, 1.15), "#ff9a48", 5, .02)
        lampe((1.5, -.7, 2.2), "#a9c8ff", 26, .6, (0, 0, 1.5)); lampe((-1.4, .8, 2.3), "#7fb4ff", 34, .4, (0, 0, 1.55)); lampe((0, -2.2, 2.9), "#ffffff", 9, .9, (0, 0, 1.5))
    def pose(s, t):
        A = s.A; zero(A); leve = adouci((t - 1.0) / .9); tourner(A, "Spine1", (1, 0, 0), .04 + .012 * math.sin(t * 2)); regard(A, .20 - .26 * leve, -.22 + .24 * leve, (-.18 * (1 - leve), .0), .22 * (1 - leve) + cligne(t, (.9, 3.4)), parole(t, 1.6, 4.9)); A["corps"].data.shape_keys.key_blocks["mouth-corner-puller"].value = .5 * adouci((t - 4.2) / .8); T = tete_monde(A); bal = .010 * math.sin(t * 1.7); g = tenir(A, s.m, (T.x - .165, T.y - .27, T.z - .165 + bal), (-.45, .3, -1.6), (.22, -.92, .22), (0, -.1, -1)); s.la.rotation_euler = (.03 * math.sin(t * 2.1), .035 * math.sin(t * 1.6 + 1), .12); p = tuple(g + s.la.rotation_euler.to_matrix() @ Vector((0, 0, -.265))); s.la.location = p
        for o in s.fl.plans: o.location.x, o.location.y = p[0], p[1]
        s.fl(t * .8, .5, 1 + .12 * math.sin(t * 8)); [setattr(o, "hide_render", True) for o in s.fl.plans[1:]]
        for o in s.fl.plans: o.location.z = p[2] + .02 + .055
        s.l.location = (p[0], p[1], p[2] + .09); s.l.data.energy = 3.6 * (1 + .12 * math.sin(t * 9) * math.sin(t * 4)); b = A["rig"].pose.bones["Spine1"].tail; membre(A, "LeftArm", "LeftForeArm", (.27, b.y - .03, b.z - .50), (1, .6, -.2)); bpy.context.view_layer.update(); [q.maj((0, 0, 0)) for q in A["poils"]]; k = adouci(t / 5.5); viser((.36 - .22 * k, -1.70 + .28 * k, 1.50), T + Vector((-.05, 0, -.135 + .02 * k)), 35.5, T, 3.2)
    def finir(s, x, z, t, i): x = F.brume(x, np.minimum(z, 20), (.022, .028, .040), .04, t, 8, .5); x = F.neige(x, z, t, 60, (.03, .03), (.5, .5, .55), 2.4, 4, .8, 4., 1 / 90, .0008); return F.finir(x * 1.4, i, (.95, .99, 1.08), (1.05, 1., .94))


class C_:
    """L'aube sur le pas de tir ; tout le monde est venu."""
    def __init__(s):
        s.sc = scene(L_, H_, 10); ciel("#7d86a8", .55); f = lambda x, y: .8 * noise.noise(Vector((x * .03, y * .03, 1))) * min(1, max(0, (90 - y) / 60)) + 2.6 * max(0, 1 - max(0, y) / 26) - 2.6 * 0; grille("terre", -260, 260, -4, 520, 220, 220, f, uni("#39402c", .95, bosse=.06, ech=1.5)); s.fu = copie(fusee(), 0, 150, .8); n0 = set(bpy.data.objects); pas_de_tir(); [setattr(o.location, "y", o.location.y + 150) for o in bpy.data.objects if o not in n0]; s.va = [(fumee(x, 149, .5, 26, 13, "#d8d4d6", .55, i, .10), i) for i, x in enumerate((-13, 14, 1))]; rg = random.Random(6); C = [tissu(a, b) for a, b in (("#3a4660", "#5a6a8a"), ("#6a3a30", "#96584a"), ("#3c4a3a", "#5e7058"), ("#54505a", "#807a86"), ("#7a6440", "#a88e60"))]; m = []
        for i in range(8): a = acteur(sexe=i % 2, age=.45 + .05 * (i % 4), graine=40 + i, teint=("#8a6248", "#c09478", "#5c3a28", "#b08468")[i % 4], taille=.45 + .1 * (i % 3)); tunique(a, tissu("#22262e"), C[i % 5], longue=.25 + .1 * (i % 3)); cheveux(a, 3500, .10, (("#120c08", "#2c1e14"), ("#3a2416", "#6a4428"), ("#6a6462", "#a09a96"))[i % 3], .0007, (0, .8, -1)); zero(a); bras_ballants(a, .15); bpy.context.view_layer.update(); [q.maj((0, 0, 0)) for q in a["poils"]]; m.append(a)
        s.G = []
        for i, a in enumerate(m): me = figurant(a); s.G.append(me)
        [effacer(a) for a in m]; pl = [(rg.uniform(-14, 14), rg.uniform(3.2, 20)) for _ in range(150)]; pl = [p for i, p in enumerate(pl) if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > .42 for q in pl[:i]) and not (abs(p[0] + .4) < 1.7 and p[1] < 7)]; s.P = [(copie(rg.choice(s.G), x, y, f(x, y), math.pi + rg.uniform(-.25, .25), rg.uniform(.93, 1.05)), rg.random() * 6) for x, y in pl]; me = rg.choice(s.G); s.en = copie(s.G[1], -1.25, 3.6, f(-1.25, 3.6) + .78, math.pi, .60); s.pa = copie(s.G[3], -1.21, 3.72, f(-1.2, 3.7), math.pi, 1.02); soleil((-.9, -.55, -.16), "#ffb27c", 5.); s.pr = [point((x, 128, 3), "#dfeaff", 26000, 1.) for x in (-20, 20)]
    def pose(s, t):
        for (f, i) in s.va: f(t + i, .10)
        for o, ph in s.P: o.rotation_euler.x = .012 * math.sin(t * 1.3 + ph)
        s.en.rotation_euler.x = -.04; k = adouci(t / 5); viser((-.5 + .7 * k, -1.8 + .8 * k, 3.75 + .45 * k), (.2, 60, 11.6 - .5 * k), 33)
    def lumiere(s): return Vector((330, 520, 64))
    def finir(s, x, z, t, i): P = s.ecran(None); c = fond(z, None, (.17, .24, .46), (1.02, .56, .40), (P[0] / L_, P[1] / H_), (2.4, 1.4, .7), (.22, .35)); x = F.poser_ciel(x, z, c, 1500); x = F.brume(x, np.minimum(z, 600), c * .75, .0030, t, 50, .5, 4); return F.finir(F.rayons(x, P, .25) * .95, i, (.95, .98, 1.10), (1.06, 1., .90), 1.08)


class D_:
    """Le départ, puis les étoiles."""
    def __init__(s):
        s.sc = scene(L_, H_, 10); ciel("#4a5478", .4); grille("terre", -300, 300, -80, 500, 4, 4, lambda x, y: -1.6, uni("#2c3024", .95, bosse=.05, ech=1.)); s.fu = copie(fusee(), 0, 0, .8); pas_de_tir(); s.fl = [flammes(x, y, 0, 7.5, 34, i) for i, (x, y) in enumerate(((0, 0), (.8, -1.2)))]; s.va = [(fumee(x, y, -2, l, h, "#e2d6cc", 1.0, i, .30, "#ffa050", 3.4), x, l, h, i) for i, (x, y, l, h) in enumerate(((-22, -12, 40, 20), (23, -11, 40, 22), (0, -10, 34, 15), (-34, -9, 44, 30), (36, -10, 46, 32)))]; s.l = point((0, -5, 0), "#ffb060", 0, 3.); s.l2 = point((0, -26, 10), "#ffa050", 0, 6.); soleil((-.9, .55, -.18), "#ffb27c", 2.6)
    CIEL = []
    def vise(s, t): return 17 + min(s.haut(t) * .96, 900)
    def haut(s, t): u = max(0, t - 1.5); return 1.5 * u + 3.1 * u ** 2.25
    def pose(s, t):
        z = s.haut(t); a = adouci((t - .35) / .8); s.fu.location = (0, 0, .8 + z); s.fu.rotation_euler = (0, .006 * math.sin(t * 9) * a, .0)
        for i, f in enumerate(s.fl): H = 34; L = max(.02, a) * (.42 + .58 * min(1, z / 24)) * (1 + .06 * math.sin(t * 37 + i)); f(-t * 2.4, 3.2, 1.); [(setattr(o, "rotation_euler", (0, math.pi, q * 1.571)), setattr(o, "scale", (7.5, H * L, 1)) if False else None, setattr(o, "hide_render", a < .02)) for q, o in enumerate(f.plans)]
        for i, f in enumerate(s.fl):
            for q, o in enumerate(f.plans): L = 34 * max(.02, a) * (.42 + .58 * min(1, z / 24)); o.scale = (6.0, L, 1); o.rotation_euler = (-math.pi / 2, 0, q * 1.571); o.location = (0, 0, 1.4 + z - L / 2)
        s.l.location.z = max(1.5, z - 6); s.l.data.energy = 1.8e5 * a; s.l2.data.energy = 1.6e5 * a * math.exp(-z / 60)
        for f, x, l, h, i in s.va: e = adouci((t - .4 - .12 * i) / 2.6); f(t * 1.7 + i, .10); o = f.objet; o.hide_render = e <= .01; o.scale = (l * (.25 + 1.0 * e), h * (.15 + 1.0 * e), 1); o.location.x = x * (.35 + .95 * e); o.location.z = -2 + h * (.15 + 1.0 * e) / 2
        j = .10 * a * math.exp(-z / 90); k = adouci(t / 8); viser((7 - 3 * k + j * math.sin(t * 57), -66 + 4 * k, 2.2 + j * math.sin(t * 71)), (0, 0, s.vise(t)), 25)
    def lumiere(s): return Vector((0, 0, s.haut(9) * 0 + s.fu.location.z - 2))
    def finir(s, x, z, t, i):
        if not s.CIEL: s.CIEL.append(F.etoiles(H_ * 2, L_, 7, 2600, 2.2))
        P = s.ecran(None); a = adouci((t - .35) / .8); inc = math.atan2(s.vise(t) - 2, 66); n = adouci((inc - .40) / .55); c = fond(z, None, (.13, .19, .40), (.95, .52, .38), None) * (1 - n) + np.array((.006, .010, .030)) * n; v = int((1.5 - inc) * 0 + (inc - .3) * 300) % H_; e = s.CIEL[0][H_ - v:2 * H_ - v]; c = c + (e if e.ndim == 3 else e[..., None]) * n; x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 300), np.array((.55, .36, .28)) * (1 - n) * (.6 + .6 * a), .0030, t, 50, .6, 4); x = F.rayons(x, P, .40 * a * (1 - .5 * n)); x = F.neige(x, z, t, 220 if a > .5 and n < .5 else 0, (3., 1.8), (2.4, 1.1, .35), 1.9, 9, 6, 60., 1 / 50, .012) if a > .5 and n < .5 else x; return F.finir(x * 1.05, i, (.95, .98, 1.10), (1.06, 1., .92))


PLANS = {"A": A_, "B": B_, "C": C_, "D": D_}; ORDRE = "ABCD"; ACTE, TITRE = "ACTE V", "VERS LES ÉTOILES"
VOIX = [("B", 1.6, ["Dix mille ans qu'on la porte.", .35, "On ne va pas la lâcher maintenant."], 4, .95, "Commandante Ama", "Dix mille ans qu'on la porte. On ne va pas la lâcher maintenant.")]


def ambiance(s):
    d = s.debut; T = s.total; s.pluie([(0, .6), (d["B"], .7), (d["B"] + .25, 0), (T, 0)], .4); s.moteur([(0, .15), (d["B"], .2), (d["B"] + .2, .28), (d["C"], .2), (d["C"] + .3, 0), (T, 0)], 48, .4); [s.pas(.3 + i * .52, .45) for i in range(11)]; [s.sourd(.85 + i * 2.417, .55, 60, 5.) for i in range(3)]
    s.vent([(0, 0), (d["C"], 0), (d["C"] + .5, .45), (d["D"], .4), (d["D"] + 1, .1), (T, 0)]); s.feu([(0, 0), (d["B"], 0), (d["B"] + .3, .45), (d["C"], .35), (d["C"] + .2, 0), (T, 0)], .5); [s.bip(d["C"] + .6 + i, .18, 880) for i in range(4)]; s.bip(d["D"] + .15, .22, 1320, .35)
    q = [(0, 0), (d["D"] + .3, 0), (d["D"] + 1.0, 1.1), (d["D"] + 3.5, 1.2), (d["D"] + 6.0, .35), (T, 0)]; s.grondement(q, .9, 28, 190); s.grondement(q, .35, 300, 2400); s.musique("age_9.ogg", [(0, 0), (.6, .6), (d["B"], .5), (d["B"] + 1.4, .25), (d["C"], .4), (d["C"] + .6, .8), (d["D"] + .4, .6), (d["D"] + 1.2, .35), (d["D"] + 5, 1.), (T - 1.2, .8), (T, 0)])
