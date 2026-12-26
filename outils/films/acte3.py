"""Acte III, Les nouveaux mondes : la carte, le galion, la vallée noire, la ville qui s'allume."""
from habits import *
import finition as F
L_, H_ = 960, 408; IPS = {"A": 8, "B": 8, "C": 8, "D": 8}; DUREE = {"A": 6., "B": 6., "C": 5.5, "D": 7.}
LENA = dict(sexe=0, age=.47, race=(.15, .7, .15), muscle=.55, taille=.55, visage=[("cheek/*-cheek-bones-incr", .4), ("nose/nose-hump-decr", .3) if False else ("chin/chin-triangle", .4)], teint="#c09274", iris="#5f7a4a", rides=.05); SOL = dict(sexe=0, age=.58, race=(.3, .4, .3), taille=.5, teint="#a2785c", iris="#3a2616", rides=.2)


def carte():
    """Une vieille carte, dessinée à la main."""
    k = N("carte"); co = k.n("TexCoord").outputs["UV"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); mp = k.n("Mapping"); mp.inputs["Scale"].default_value = (3.2, 2.1, 1); k.l(co, mp.inputs["Vector"]); n = k.bruit(1.1, 9, mp.outputs[0], .5); papier = k.rampe(k.bruit(6, 8, co, .5), (.3, lin("#8f6f45")), (.7, lin("#c9ab78")))
    cote = k.rampe(n, (.50, (0, 0, 0)), (.512, (1, 1, 1)), (.518, (1, 1, 1)), (.535, (0, 0, 0))); terre_ = k.rampe(n, (.52, (0, 0, 0)), (.54, (.32,) * 3)); c = k.melange(terre_, papier, lin("#7a4a28")); c = k.melange(cote, c, lin("#2a170c"))
    w = k.n("TexBrick"); w.offset = 0; w.inputs["Scale"].default_value = 1.; w.inputs["Brick Width"].default_value = .125; w.inputs["Row Height"].default_value = .19; w.inputs["Mortar Size"].default_value = .0016; k.l(co, w.inputs["Vector"]); c = k.melange(k.maths("MULTIPLY", w.outputs[1], .45), c, lin("#4a2c18")); k.l(c, p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .85; return k.m


class A_:
    """Lena, la carte et la bougie."""
    def __init__(s):
        s.sc = scene(L_, H_, 14); ciel("#26344c", .5); b = cuir("#3a2618", "#6b4a30"); boite(0, -.62, .74, 1.7, .95, .05, b); s.A = A = acteur(**LENA); tunique(A, tissu("#2c2a28"), tissu("#c2b49a", "#e2d8c4", trame=.6), longue=.4); g = vetement(A, ["helper-tights"], lambda p: p.z > A["tete"][2] * .60 and abs(p.x) > .045 and abs(p.x) < .19, .028, cuir("#3a2417", "#6a472c"), .008, "gilet"); cheveux(A, 17000, .10, ("#24140c", "#6a4227"), .00024, (0, 1., -.12)); sourcils(A, ("#22140c", "#3e2818"), 900); bpy.context.view_layer.update()
        m = grille("carte", -.42, .42, -.92, -.40, 60, 40, lambda x, y: .797 + .012 * noise.noise(Vector((x * 5, y * 5, 1))) + .05 * max(0, abs(x) - .34) ** 1.0 * 1.2, carte()); uv = m.data.uv_layers.new(name="UVMap"); 
        for l in m.data.loops: v = m.data.vertices[l.vertex_index].co; uv.data[l.index].uv = ((v.x + .42) / .84, (v.y + .92) / .52)
        cire = uni("#e6d7b4", .4); cire.node_tree.nodes["Principled BSDF"].inputs["Subsurface Weight"].default_value = .5 if "Principled BSDF" in cire.node_tree.nodes else 0; revol([(.022, 0), (.021, .10), (.016, .105), (.004, .102)], cire, -.27, -.60, .80, 24); revol([(.06, 0), (.065, .008), (.03, .012)], metal("#8a6a34"), -.27, -.60, .79, 24); viser((.34, -1.5, 1.28), (0, 0, 1.3), 50); s.fl = flammes(-.27, -.60, .90, .030, .062, 4); s.l = point((-.27, -.60, .945), "#ff9c4c", 7.5, .012); s.l2 = point((-.20, -.52, 1.10), "#ffa75c", 6, .06)
        boite(0, 2.2, 0, 7, .2, 3.4, cuir("#2c1c12", "#4c3422", .4)); v = uni("#4a6a9a", .2, 0, .9); boite(-1.25, 2.06, 1.15, .9, .04, 1.1, v); [boite(-1.25 + d, 2.02, 1.15, .035, .05, 1.1, b) for d in (-.45, -.15, .15, .45)]; [boite(-1.25, 2.02, z, .95, .05, .035, b) for z in (1.15, 1.5, 1.87, 2.22)]; [tube([(x, 1.9, .9), (x + .02, 1.9, 1.35)], [.05, .035], uni(c, .8)) for x, c in ((1.3, "#7a5a3a"), (1.1, "#5a3a26"))]; boite(1.2, 1.9, .5, 1.5, .4, .42, b); lampe((2.4, 1.4, 2.3), "#8fb0f0", 60, .5, (0, 0, 1.2)); A["rig"].location = (0, .05, 0)
    def pose(s, t):
        A = s.A; zero(A); leve = adouci((t - 2.9) / .8); b0 = .52 - .12 * leve; tourner(A, "LowerBack", (1, 0, 0), b0 + .01 * math.sin(t * 1.8)); tourner(A, "Neck", (1, 0, 0), .05 - .24 * leve); regard(A, .06 * (1 - leve) - .16, -.12 + .10 * math.sin(t * .7) * (1 - leve) + .16 * leve, (-.30 * (1 - leve), .06 * math.sin(t * 1.4) * (1 - leve)), .34 * (1 - leve) + cligne(t, (1.4, 2.95, 4.9)), parole(t, 2.0, 5.2)); A["corps"].data.shape_keys.key_blocks["mouth-corner-puller"].value = .55 * leve; b = A["rig"].pose.bones["Spine1"].tail
        g = adouci(t / 2.6); membre(A, "RightArm", "RightForeArm", (-.16 + .22 * g, -.62 + .06 * math.sin(t * 1.2), .90), (-1, .3, .1)); pointer(A, "RightHand", (.25, -.85, -.42)); membre(A, "LeftArm", "LeftForeArm", (.30, -.55, .885), (1, .2, .1)); pointer(A, "LeftHand", (-.1, -.95, -.15)); bpy.context.view_layer.update(); [q.maj((0, 0, 0)) for q in A["poils"]]
        v = 1 + .10 * math.sin(t * 9) * math.sin(t * 4.1); s.fl(t * .6, .5, 1 + .1 * math.sin(t * 7)); [setattr(o, "hide_render", True) for o in s.fl.plans[1:]]; s.l.data.energy = 5.5 * v; s.l2.data.energy = 7.5 * v; k = adouci(t / 6); T = tete_monde(A); viser((.42 - .24 * k, -1.72 + .22 * k, 1.52 - .08 * k), T + Vector((-.05, 0, -.10 + .03 * k)), 40 + 10 * k, T, 3.2)
    def lumiere(s): return Vector((-.27, -.60, .93))
    def finir(s, x, z, t, i): x = F.brume(x, z, (.030, .026, .026), .03, t, 8, .6); x = F.neige(x, z, t, 90, (.03, .02), (.5, .38, .25), 2.4, 4, .8, 4., 1 / 90, .0009); return F.finir(x * 1.35, i, (.95, 1., 1.08), (1.05, 1., .92))


def navire():
    """Un galion, voiles gonflées. Vers +x."""
    b = cuir("#3a2416", "#6b472c", .5); b2 = cuir("#6a4526", "#94683c", .5); o_ = metal("#b98a3a", .35, .3); O = []; n, m = 70, 18
    def pt(u, v):  # u : poupe → étrave, v : quille → pavois
        x = -15 + 30 * u; l = 4.2 * (1 - max(0, (u - .62) / .38) ** 2.2) * (.72 + .28 * min(1, u / .25)); h = -2.6 + 5.6 * v + (3.8 * max(0, .34 - u) / .34 if v > .55 else 0) * (v - .55) / .45 + 1.6 * max(0, (u - .82) / .18) ** 2 * v; return x + 1.8 * v * max(0, (u - .85) / .15), l * math.sin(min(1, .18 + v * 1.15) * 1.45) * (1 - .16 * max(0, v - .6) / .4), h
    vs = [pt(i / (n - 1), j / (m - 1)) for i in range(n) for j in range(m)]; vs += [(x, -y, z) for x, y, z in vs]; k = n * m; fs = [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(n - 1) for j in range(m - 1)]; fs += [tuple(q + k for q in f)[::-1] for f in fs]; fs += [(j, k + j, k + j + 1, j + 1) for j in range(m - 1)]; me = bpy.data.meshes.new("coque"); me.from_pydata(vs, [], fs); [me.materials.append(q) for q in (b, b2)]
    for i, f in enumerate(me.polygons): f.use_smooth = True; f.material_index = 1 if (i % (m - 1)) in (10, 13) and i < 2 * (n - 1) * (m - 1) else 0
    c = bpy.data.objects.new("coque", me); bpy.context.scene.collection.objects.link(c); O.append(c); O.append(boite(0, 0, 2.0, 24, 6.6, .15, b2)); O.append(boite(-12.2, 0, 3.6, 5.4, 6.0, 2.2, b)); fe = uni("#ffb45a", .4, 0, 5.)
    for y in (-2, -.7, .7, 2): O.append(boite(-15.02, y, 4.2, .1, .8, .9, fe))
    for i in range(8):
        for s in (-1, 1): O.append(boite(-7 + i * 2., s * 3.95, .55, .7, .25, .7, uni("#0c0806", .9))); O.append(tube([(-7 + i * 2., s * 3.6, .85), (-7 + i * 2., s * 4.9, .85)], [.22, .17], metal("#2a2c30", .5)))
    v = tissu("#b9a584", "#e6d8ba", .9, .2)
    def voile(x, y0, z0, l, h, g=1.7):
        q = grille("v", 0, 1, 0, 1, 18, 14, lambda a, c_: 0., v)
        for w in q.data.vertices: a, c_ = w.co.x * 2 - 1, w.co.y; w.co = (x + g * (1 - a * a) * math.sin(math.pi * (.12 + c_ * .82)) + .1 * noise.noise(Vector((a * 3, c_ * 3, x))), a * l / 2 * (1 - .14 * c_) + y0, z0 + h * c_)
        O.append(q); O.append(tube([(x - .1, -l / 2 * .92, z0 + h), (x - .1, l / 2 * .92, z0 + h)], [.13, .13], b))
    for x, h, l in ((-8.5, 17, 7), (0, 23, 10), (8.5, 19, 8.5)): O.append(tube([(x - .3, 0, 2), (x - .5, 0, h + 3)], [.34, .12], b)); voile(x, 0, 5.2, l, h * .34); voile(x, 0, 5.6 + h * .36, l * .8, h * .29, 1.3); voile(x, 0, 6 + h * .67, l * .56, h * .20, .8); [O.append(tube([(x + .8 * q, s * 3.9, 2.6), (x - .4, 0, h * .78)], [.035, .02], cuir())) for s in (-1, 1) for q in (-1.6, -.8, 0, .8)]
    O.append(tube([(13, 0, 4.4), (22, 0, 8.2)], [.32, .12], b)); f = grille("foc", 0, 1, 0, 1, 10, 10, lambda a, c_: 0., v)
    for w in f.data.vertices: a, c_ = w.co.x, w.co.y; w.co = (20.5 - 11 * c_ - 8.5 * a * (1 - c_), .7 * math.sin(a * 3) * (1 - c_), 7.8 + 9.5 * c_ - 2.4 * a * (1 - c_))
    O.append(f); [O.append(revol([(.16, 0), (.24, .2), (.24, .6), (.1, .8)], fe, -15.2, y, 7.4, 12)) for y in (-1.6, 0, 1.6)]; return copie(groupe(O), 0, 0, 0), [bpy.data.objects.remove(o) for o in O]


class B_:
    """Le galion vers le soleil."""
    def __init__(s):
        s.sc = scene(L_, H_, 10); ciel("#c98f6c", .55); s.mer = mer(-260, 260, 1.5, 620, 330, 420, "#123647", 1.0, 26., .55); s.n, _ = navire(); viser((0, 0, 3), (0, 40, 4), 40); soleil((.25, -1, -.13), "#ffb06a", 7.); point((0, 0, 0), "#ffb45a", 0)
        s.I = [grille("ile", x - 90, x + 90, y - 40, y + 40, 90, 40, (lambda x0, y0: lambda a, b: -3 + 34 * max(0, noise.multi_fractal(Vector((a * .012, b * .012, 4)), .9, 2.1, 6) - .35) * math.exp(-((a - x0) / 46) ** 2 - ((b - y0) / 20) ** 2) * 2)(x, y), uni("#2c2a2c", .95)) for x, y in ((130, 540), (-190, 580))]
    def pose(s, t):
        s.mer(t); x = -11 + 2.5 * t; y = 84; h = s.mer.f; z = float(h(np.array(x), np.array(y), t)); a = float(h(np.array(x + 9), np.array(y), t) - h(np.array(x - 9), np.array(y), t)) / 18; b = float(h(np.array(x), np.array(y + 3), t) - h(np.array(x), np.array(y - 3), t)) / 6; s.n.location = (x, y, z * .7 - .2); s.n.rotation_euler = (b * .5 + .07 + .03 * math.sin(t * 1.1), -a * .7 - .02, -.38); k = adouci(t / 6); viser((-6 + 5 * k, 0, 2.6 + .5 * math.sin(t * .8) + 1.0 * k), (-3 + 7 * k, 84, 11.5), 42)
    def lumiere(s): return Vector((-128, 512, 64))
    def finir(s, x, z, t, i): P = s.ecran(None); c = fond(z, None, (.30, .34, .52), (1.15, .56, .30), (P[0] / L_, P[1] / H_), (3.4, 1.9, .85), (.15, .32)); r = F.bruit(*z.shape, 300, 12, -t * 6); c = c * (.80 + .5 * np.clip(r - .35, 0, 1)[..., None]); x = F.poser_ciel(x, z, c, 1500); x = F.brume(x, np.minimum(z, 420), c * .72, .0032, t, 20, .5, 4); x = F.neige(x, z, t, 160, (3.2, .3), (1.2, .85, .6), 2., 5, 1.4, 12., 1 / 60, .003); return F.finir(F.rayons(x, P, .28) * .78, i, (.95, .98, 1.10), (1.06, 1., .90), 1.1)


def immeuble(x, y, z, l, p, h, mur_, allume, graine, R=None):
    """Façade à fenêtres. Renvoie le réglage des vitres."""
    O = [boite(x, y, z, l, p, h, mur_, biseau=0.), boite(x, y - .05, z + h, l + .5, p + .5, .35, mur_, biseau=0.)]; return O


def vitres(facades, taux, graine, coul="#ffc070", pas_=(1.5, 2.3), dim=(.62, 1.15)):
    """Fenêtres de toute une rue en un seul maillage ; chacune s'allume à son heure (attribut « heure »)."""
    rg = np.random.default_rng(graine); vs, fs, H = [], [], []
    for x, y, z, l, h in facades:
        for i in range(max(1, int(l / pas_[0]))):
            for j in range(max(1, int((h - 1.2) / pas_[1]))):
                a = x - l / 2 + (i + .5) * l / max(1, int(l / pas_[0])); b = z + 1.2 + j * pas_[1]; k = len(vs); vs += [(a - dim[0] / 2, y, b), (a + dim[0] / 2, y, b), (a + dim[0] / 2, y, b + dim[1]), (a - dim[0] / 2, y, b + dim[1])]; fs.append((k, k + 1, k + 2, k + 3)); H.append(rg.random() if rg.random() < taux else 9.)
    me = bpy.data.meshes.new("vitres"); me.from_pydata(vs, [], fs); a = me.attributes.new("heure", "FLOAT", "FACE"); a.data.foreach_set("value", np.array(H, np.float32)); k = N("vitre"); p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); p.inputs["Base Color"].default_value = (.02, .025, .035, 1); p.inputs["Roughness"].default_value = .15; v = k.n("Value"); at = k.n("Attribute", attribute_name="heure"); g = k.maths("LESS_THAN", at.outputs["Fac"], v.outputs[0]); p.inputs["Emission Color"].default_value = (*lin(coul), 1); k.l(k.maths("MULTIPLY", g, k.maths("ADD", 2.2, k.maths("MULTIPLY", at.outputs["Fac"], 3.5))), p.inputs["Emission Strength"]); me.materials.append(k.m); o = bpy.data.objects.new("vitres", me); bpy.context.scene.collection.objects.link(o); return v.outputs[0]


class C_:
    """Les usines de la Cendre, la nuit."""
    def __init__(s):
        s.sc = scene(L_, H_, 10); ciel("#3a3430", .35); br = pierre("#5a352a", blocs=(.6, .22)); so = uni("#25211f", .8, bosse=.03, ech=3); grille("sol", -80, 80, -8, 160, 200, 200, lambda x, y: .06 * noise.noise(Vector((x * .5, y * .5, 1))), so); viser((0, -4, 1.7), (0, 40, 9), 34); s.F = []; fa = []
        for i, (x, y, l, h) in enumerate(((-24, 46, 26, 11), (8, 58, 30, 13), (36, 44, 20, 10), (-6, 86, 40, 15))):
            boite(x, y + 7, 0, l, 14, h, br, biseau=0.); fa.append((x, y - .04, 0, l - 1.5, h)); n = int(l / 5)
            for j in range(n): q = grille("toit", 0, 1, 0, 1, 2, 2, lambda a, b: 0., so); w = l / n; [setattr(v, "co", (x - l / 2 + j * w + v.co.x * w, y + v.co.y * 14, h + 2.4 * v.co.x)) for v in q.data.vertices]
        s.v = vitres(fa, .85, 3, "#ff9a3c", (2.1, 3.0), (1.3, 2.0)); s.v.default_value = 2.
        for i, (x, y, h) in enumerate(((-30, 55, 30), (-19, 57, 34), (3, 70, 38), (17, 69, 33), (39, 54, 28), (-9, 95, 42))): revol([(1.7, 0), (1.05, h), (1.35, h + .2), (1.35, h + 1.2), (.9, h + 1.2)], br, x, y, 0, 24); s.F.append((fumee(x + 4, y + .5, h, 30, 44, "#120e0c", .95, i, .16, "#ff7a30", 1.7), i))
        for x, y in ((-24, 45), (8, 57), (36, 43)): lampe((x, y - 6, 9), "#ff8a3c", 2600, 5, (x, y - 14, 0))
        s.C = Capture(CMU + "/007/07_01.bvh", 2, None, 4).boucler(24, 40); s.L = []; rg = random.Random(4)
        for i in range(13):
            a = acteur(sexe=1 if i % 3 else 0, age=.4 + .05 * (i % 6), graine=i, teint="#8a6a54"); tunique(a, tissu("#2e2a28", "#443e3a"), tissu(("#3a3430", "#2a3038", "#4a3a2c")[i % 3]), longue=.42 if i % 3 else .12, bottes=cuir("#1a1410")); cs = crane(a, tissu("#26221f"), (1.06, 1.05, 1.0), .015, -.2); re = revol([(.108, 0), (.15, .004), (.108, .012)], tissu("#26221f"), 0, a["tete"][1] + .06, a["tete"][2] + .055); re.scale.y = 1.25; attache(a, re); a["p"] = (rg.uniform(-6.5, 6.5) + (1.6 if i % 2 else -1.6), 6 + i * 1.45, rg.random()); s.L.append(a)
        for y in (6, 20, 34): point((-8.5, y, 5), "#ffb060", 420, .15); tube([(-8.5, y, 0), (-8.5, y, 5)], [.07, .05], metal("#2a2a2c"))
    def pose(s, t):
        for a in s.L: v = foulee(a, s.C); x, y, ph = a["p"]; q = (t + ph * 2) * 13 * (.95 + .1 * ph); marcher(a, s.C, q, x, y + 1.2 - q * v * .9 + ph * 20 * v, 0, .06 * math.sin(ph * 9), penche=.14); tourner(a, "Neck", (1, 0, 0), .14)
        for f, i in s.F: f(t, .22)
        k = adouci(t / 5.5); viser((-1.5 + 2.2 * k, -2.5 + 1.5 * k, 1.9 + .5 * k), (1.5, 40, 9.0 + 2.5 * k), 25)
    def finir(s, x, z, t, i): c = fond(z, None, (.030, .032, .045), (.30, .14, .07), (.5, .75), (.35, .14, .05), (.8, .3)); x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 240), (.20, .100, .056), .0068, t, 28, .8, 5); x = F.neige(x, z, t, 700, (.7, -.35), (.09, .07, .06), 2., 6, 1.3, 20., 1 / 80, .005); x = F.neige(x, z, t, 150, (.5, .6), (2.4, .7, .15), 2., 9, 2., 22., 1 / 60, .0035); return F.finir(x * 1.5, i, (.95, 1., 1.06), (1.06, 1., .92))


class D_:
    """La ville s'allume."""
    def __init__(s):
        s.sc = scene(L_, H_, 10); ciel("#26365a", .55); rg = random.Random(12); fa = []; mu = [pierre(c, blocs=(.7, .28)) for c in ("#6a4436", "#7d7466", "#4e4a4c", "#85604a")]; to = uni("#22242c", .8); f = lambda x, y: -14 - .05 * max(0, y - 30) if y > 9 else 0.; grille("sol", -160, 160, 9, 380, 60, 60, lambda x, y: -14., uni("#15161c", .9))
        for r in range(17):
            y = 40 + r * 12.; zb = -15 + r * 1.05; x = -60 - r * 7.5
            while x < 60 + r * 7.5:
                l = rg.uniform(6, 12); h = rg.uniform(6, 11) + r * .3; boite(x + l / 2, y + 3.5, zb - 4, l, 7, h + 4, mu[rg.randrange(4)], biseau=0.); toit(x + l / 2, y + 3.5, zb + h, l, 7, 2.4, to); boite(x + l * rg.uniform(.2, .8), y + 4.6, zb + h + 1, .9, .7, 2.6, mu[0], biseau=0.); fa.append((x + l / 2, y - .05, zb, l - .8, h)); x += l + rg.uniform(.1, 1.6)
        s.v = vitres(fa, .85, 5, pas_=(1.25, 2.1), dim=(.6, 1.05)); u = pierre("#a89a80", blocs=(1., .5)); boite(6, 132, -14, 46, 14, 34, u, biseau=0.); boite(6, 128, -14, 12, 14, 50, u, biseau=0.); revol([(6.5, 0), (6.5, 5), (6.2, 8), (4.6, 12), (2.2, 14.4), (.9, 15), (.8, 19), (.02, 24)], metal("#5a7a6c", .5, .4), 6, 128, 36, 40); s.v2 = vitres([(6, 124.9, -9, 44, 28), (6, 120.9, -9, 11, 40)], 1., 8, "#ffd089", (2.0, 3.4), (.75, 1.9)); s.fa = point((6, 119, 26), "#ffd089", 0, 1.); s.lum = [point((rg.uniform(-60, 70), 30 + i * 9, -4), "#ffb868", 0, 1.) for i in range(16)]
        boite(0, 5.6, -1, 60, 7, 1, pierre("#5a5650")); [boite(x, 9, 0, .12, .12, 1.0, metal("#2a2c30")) for x in np.arange(-14, 14, .55)]; boite(0, 9, 1.0, 30, .16, .10, metal("#2a2c30")); s.A = A = acteur(**SOL); tunique(A, tissu("#2a2c34"), tissu("#3e4650", "#5c6672"), longue=.10, bottes=cuir("#1a1410")); cheveux(A, 9000, .10, ("#1a100a", "#4a3020"), .0005, (0, .9, -.8)); A["rig"].location = (-2.1, 7.6, 0); B = s.B = acteur(sexe=0, age=.2, taille=.45, teint="#b08a70"); tunique(B, tissu("#4a3a34"), tissu("#7a3e34"), longue=.2, bottes=cuir()); cheveux(B, 8000, .13, ("#2a1a10", "#6a4a30"), .0005, (0, .4, -1.6)); B["rig"].location = (-1.35, 7.75, 0); lampe((-7, 3, 5), "#7f9ce0", 520, 2, (-1.5, 7.6, 1.2)); viser((0, 0, 2.4), (0, 60, -2), 34)
        for x, y, h in ((-40, 95, 8), (48, 110, 10), (-15, 165, 9)): fumee(x, y, -2, 14, 26, "#2c3040", .35, x, .1)
    def pose(s, t):
        a = adouci((t - .7) / 4.2); s.v.default_value = a * 1.02 if a > 0 else -1; s.v2.default_value = adouci((t - 2.6) / 1.6) * 1.05 - .01; s.fa.data.energy = 26000 * adouci((t - 2.9) / 1.3); [setattr(l.data, "energy", 2600 * adouci((t - .8 - i * .2) / 1.)) for i, l in enumerate(s.lum)]
        A, B = s.A, s.B; zero(A); zero(B); A["rig"].rotation_euler = (0, 0, math.pi + .10); B["rig"].rotation_euler = (0, 0, math.pi - .1); bras_ballants(A, .10); bras_ballants(B, .08); b = A["rig"].pose.bones["Spine1"].tail; w = A["rig"].matrix_world.inverted() @ (B["rig"].matrix_world @ B["rig"].pose.bones["Spine1"].tail); membre(A, "LeftArm" if w.x > 0 else "RightArm", "LeftForeArm" if w.x > 0 else "RightForeArm", w + Vector((0, .02, .06)), (0, .8, -.4)); tourner(A, "Head", (0, 0, 1), .10 + .18 * adouci((t - 3.4) / 1.)); tourner(B, "Head", (1, 0, 0), -.10); bpy.context.view_layer.update(); [q.maj((.1 * math.sin(t * 1.6), 0, 0)) for q in A["poils"] + B["poils"]]; k = adouci(t / 7); viser((-1.0 + .4 * k, 3.0 - .9 * k, 1.75 + .75 * k), (.6 + 1.0 * k, 60, -1.0 - .6 * k), 30)
    def finir(s, x, z, t, i): c = fond(z, None, (.018, .030, .075), (.17, .16, .24), (.55, .55), (.10, .06, .05), (.6, .2)) + F.etoiles(*z.shape, 4, 500) * .5; x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 300), (.085, .085, .125), .0062, t, 14, .7, 5); return F.finir(F.halo(x, .10) * 1.55, i, (.94, 1., 1.12), (1.06, 1., .90))


PLANS = {"A": A_, "B": B_, "C": C_, "D": D_}; ORDRE = "ABCD"; ACTE, TITRE = "ACTE III", "LES NOUVEAUX MONDES"
VOIX = [("A", 1.9, ["Personne n'a jamais dessiné cette île.", .35, "Personne... sauf eux."], 2, .95, "Lena", "Personne n'a jamais dessiné cette île. Personne… sauf eux."), ("D", 1.3, ["Regarde.", .4, "Un feu qui ne brûle rien."], 0, .92, "Ingénieure Sol", "Regarde. Un feu qui ne brûle rien.")]


def ambiance(s):
    d = s.debut; T = s.total; s.vent([(0, .12), (d["B"], .12), (d["B"] + .3, .8), (d["C"], .7), (d["C"] + .3, .25), (d["D"], .2), (T, .15)]); s.feu([(0, .10), (d["B"], .10), (d["B"] + .1, 0), (T, 0)]); s.mer([(0, 0), (d["B"], 0), (d["B"] + .3, 1), (d["C"] - .1, 1), (d["C"] + .3, 0), (T, 0)]); s.grondement([(0, 0), (d["C"], 0), (d["C"] + .3, 1), (d["D"], .9), (d["D"] + .4, .15), (T, 0)], .5, 40, 260)
    for i in range(7): s.sourd(d["C"] + .3 + i * .76, .7, 62); s.fichier("marteau_%d.ogg" % (i % 3), d["C"] + .6 + i * .76, .35, 1.3, True)
    for i in range(16): s.bip(d["D"] + 1. + i * .27, .05, 1900 + 60 * (i % 5), .03)
    s.musique("age_4.ogg", [(0, 0), (.6, .35), (1.8, .22), (d["B"], .3), (d["B"] + 1, .75), (d["C"], .5), (d["C"] + .5, .25), (d["D"], .3), (d["D"] + 3, .65), (T - 1, .7), (T, 0)])
