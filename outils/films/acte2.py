"""Acte II, Le glaive et le temple : la route de l'or, la flamme du temple, le rempart, l'armée de la Cendre."""
from habits import *
import finition as F
L_, H_ = 960, 408; IPS = {"A": 12, "B": 8, "C": 8, "D": 8}; DUREE = {"A": 5.5, "B": 6.5, "C": 6., "D": 7.}
KARO = dict(sexe=0, age=.55, race=(.2, .5, .3), taille=.5, teint="#a87650", iris="#3a2412"); ANSELME = dict(sexe=1, age=.86, race=(.1, .8, .1), poids=.6, taille=.5, visage=[("cheek/*-cheek-volume-incr", .5), ("eyes/*-eye-bag-incr", .6), ("nose/nose-hump-incr", .3), ("mouth/mouth-laugh-lines-in", .6)], teint="#b98d70", iris="#47586a", rides=.7)
AUDE = dict(sexe=0, age=.60, race=(.05, .9, .05), muscle=.7, taille=.65, visage=[("cheek/*-cheek-bones-incr", .6), ("chin/chin-width-incr", .2), ("eyes/*-eye-bag-incr", .3)], teint="#bb8f74", iris="#5c7a86", rides=.35)


def temple_ruine(x, y, z, k=1.):
    m = pierre("#b39a74"); 
    for i in range(6): revol([(.52, 0), (.52, .25), (.40, .32), (.35, (4.6 if i not in (2, 5) else 2.4)), (.44, (4.7 if i not in (2, 5) else 2.5))], m, x + i * 1.9 * k, y, z, 28, cannele=.05)
    boite(x + 1.0, y, z + 4.7, 3.6, 1., .55, m); boite(x + 5 * .95, y + .4, z - .3, 13, 5, .35, m)


class A_:
    """La caravane sur la crête, au couchant."""
    def __init__(s):
        s.sc = scene(L_, H_, 8); ciel("#e0b48c", .5); f = lambda x, y: .55 * noise.noise(Vector((x * .05, y * .05, 3))) + .05 * noise.noise(Vector((x * .5, y * .5, 5))) + (1.2 if y < 6 else 1.2 - .10 * (y - 6) if y < 40 else -2.2); s.f = f
        grille("sol", -70, 70, -16, 220, 380, 380, f, uni("#8a6a44", .95, bosse=.05, ech=3)); montagnes(520, 90, 600, 8.1, uni("#7a5a48", .9)); temple_ruine(15, 34, f(20, 34) - .3); s.C = Capture(CMU + "/007/07_01.bvh", 2, None, 4).boucler(24, 40); s.L = []; dx = 0
        for i in range(8):
            a = acteur(sexe=i % 2, age=.5 + .05 * (i % 4), race=(.2, .5, .3), taille=.45 + .05 * (i % 3), teint="#94684a", graine=i); c = ("#6a4630", "#8a5a34", "#5a4a3a", "#74382a")[i % 4]; tunique(a, tissu("#5a4634", "#7a6248"), tissu(c), longue=.22); coiffe(a, tissu(("#c0a47c", "#8a4a30")[i % 2])); cape(a, tissu(("#6b3426", "#7c6446", "#4d5548")[i % 3])); a["x"] = 5.0 - dx; a["y"] = .5 * math.sin(i * 2.3); a["ph"] = i * .37; dx += 1.45 + .35 * math.sin(i * 1.9); s.L.append(a)
            if i in (0, 5): a["b"] = tube([(0, 0, -1.1), (0, 0, .75)], [.016, .013], cuir())
            elif i % 2: a["sac"] = boite(0, 0, -.2, .52, .34, .46, cuir("#5a3d28", "#9a7450"), biseau=.07)
            else: a["jarre"] = revol([(.05, 0), (.14, .10), (.16, .22), (.09, .36), (.07, .42), (.09, .44)], uni("#a8623a", .7))
        # une charrette tirée à la main
        b = cuir("#4a3422", "#7a5a3c"); s.ch = bpy.data.objects.new("ch", None); bpy.context.scene.collection.objects.link(s.ch); boite(0, 0, .62, 1.7, .95, .10, b, parent=s.ch); [boite(0, y, .72, 1.7, .05, .32, b, parent=s.ch) for y in (-.45, .45)]; [boite(1.5, y, .66, 1.5, .05, .05, b, parent=s.ch) for y in (-.32, .32)]; s.r = []
        for y in (-.56, .56):
            w = tube([(.55 * math.cos(a), 0, .55 * math.sin(a)) for a in np.linspace(0, 6.2832, 41)], [.035] * 41, b); w.location = (-.05, y, .56); w.parent = s.ch; s.r.append(w)
            for q in range(5): e = tube([(-.53 * math.cos(q * .628), 0, -.53 * math.sin(q * .628)), (.53 * math.cos(q * .628), 0, .53 * math.sin(q * .628))], [.018, .018], b); e.parent = w
        for i, (x, y, r) in enumerate(((-.5, -.15, .30), (.05, .15, .34), (.5, -.1, .28), (-.2, .0, .30))): o = boite(x, y, .72 + (.3 if i == 3 else 0), r * 2, r * 1.6, r * 1.5, uni(("#9a7450", "#7a3426", "#b08a52", "#6a5a44")[i], .9), .3 * i, s.ch, .08)
        soleil((.75, -1, -.20), "#ffb066", 9.)
    def pose(s, t):
        for i, a in enumerate(s.L):
            v = foulee(a, s.C); q = (t + a["ph"]) * 26 / 2.; x = a["x"] + (q - a["ph"] * 13) * v * .95 - 3.6; y = a["y"]; marcher(a, s.C, q, x, y, s.f(x, y), penche=.10 if i != 6 else .34); r = a["rig"]; b = r.pose.bones["Spine1"].tail; W = r.matrix_world
            if "b" in a: p = Vector((-.30, b.y - .30, b.z - .25 + .03 * math.sin(q * .5))); membre(a, "RightArm", "RightForeArm", p, (-1, .5, -.6)); a["b"].location = W @ p; a["b"].rotation_euler = (0, .12 + .1 * math.sin(q * .24), 0)
            if "sac" in a: a["sac"].location = W @ (b + Vector((0, .27, -.10))); a["sac"].rotation_euler = (.12, .03 * math.sin(q * .48), math.pi / 2)
            if "jarre" in a and i != 6: p = Vector((-.05, b.y - .02, a["tete"][2] + .20)); h = r.pose.bones["Head"].tail; a["jarre"].location = W @ (h + Vector((0, .02, .02))); membre(a, "RightArm", "RightForeArm", h + Vector((-.13, -.02, .12)), (-1, -.2, .2))
            if i == 6:
                a["jarre"].hide_render = True; s.ch.location = (x - 2.05, y, s.f(x - 2, y) - .03); s.ch.rotation_euler = (0, -.03, 0)
                for g, u in (("Right", -1), ("Left", 1)): membre(a, g + "Arm", g + "ForeArm", (u * .32, b.y + .22, b.z - .58), (u, .7, -.1))
                for w in s.r: w.rotation_euler = (0, (x) / .55, 0)
        bpy.context.view_layer.update(); k = adouci(t / 5.5); viser((-2.4 + 2.2 * k, -9.4, 1.75 + .1 * k), (.3 + 1.2 * k, 4, 2.35), 36)
    def lumiere(s): return Vector((40, 300, 42))
    def finir(s, x, z, t, i):
        P = s.ecran(None); c = fond(z, None, (.42, .36, .50), (1.25, .62, .28), (P[0] / L_, P[1] / H_), (3.2, 1.9, .9), (.16, .30)); x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 230), c * .8 + np.array((.1, .06, .03)), .0085, t, 40, .7, 4); r = np.random.default_rng(2); x = F.neige(x, np.minimum(z, 60), t, 420, (1.8, .12), (1.3, .85, .45), 2., 7, 1.5, 18., 1 / 70, .0035); return F.finir(F.rayons(x, P, .30) * .72, i, (.98, .96, 1.08), (1.06, 1., .90), 1.1)


class B_:
    """Dans le temple, la flamme brûle encore."""
    def __init__(s):
        s.sc = scene(L_, H_, 14); ciel("#1a2436", .25); m = pierre("#a08c6c"); boite(0, 6, -.2, 16, 30, .2, pierre("#6f6352", blocs=(1.2, 1.2))); 
        for y in range(-1, 6):
            for x in (-3.1, 3.1): revol([(.62, 0), (.62, .28), (.46, .38), (.40, 5.2), (.55, 5.45), (.62, 5.6)], m, x, y * 3., 0, 32, cannele=.06)
        for x in (-5.4, 5.4): boite(x, 6, 0, .5, 30, 7, m)
        boite(0, 20, 0, 12, .6, 7, m); br = metal("#9a6a34", .35, .5); revol([(.36, 0), (.30, .06), (.08, .14), (.07, .72), (.30, .86), (.44, 1.02), (.42, 1.03), (.28, .90), (.01, .88)], br, .42, .15, 0); s.cam0 = (1.15, -2.55, 1.18); viser(s.cam0, (.1, 1, 1.3), 45); s.fl = flammes(.42, .15, .93, .46, .62, 5); s.l = point((.42, .10, 1.25), "#ff9a4c", 110, .14)
        s.A = A = acteur(**ANSELME); bure = tissu("#4a3a2c", "#6d5742"); tunique(A, bure, longue=.06, ecart=.022); coiffe(A, bure); sourcils(A, ("#6a625a", "#a09a92"), 900); s.C = Capture(CMU + "/007/07_01.bvh", 2, None, 4).boucler(24, 40); s.G = []
        t = A["tete"]; A["poils"].append(Poils(A["corps"], 3600, .05, poil("#8d867c", "#d0cac0"), A["rng"], poids=lambda C: np.exp(-((C[:, 2] - t[2] + .098) / .032) ** 2) * (C[:, 1] < t[1] + .055) * (np.abs(C[:, 0]) < .075) * (np.hypot(C[:, 0] / .024, (C[:, 2] - t[2] + .066) / .011) > 1), couche=(0, -.5, -1), couchage=.8, ray=.0003, meches=120))
        for i, (x, y) in enumerate(((-1.9, 4.2), (1.7, 5.6), (-1.6, 7.6))): a = acteur(sexe=i % 2, age=.5, graine=5 + i, teint="#a07858"); tunique(a, tissu(("#6b2f24", "#8a7a5c", "#4a4e44")[i]), longue=.06); coiffe(a, tissu(("#6b2f24", "#8a7a5c", "#4a4e44")[i])); a["p"] = (x, y); s.G.append(a)
        for y in (3.5, 8.5, 13.5): lampe((-4.6, y, 6.4), "#8fb4ff", 260, .5, (1.5, y - 1, 0))
        A["rig"].location = (-.55, 1.05, 0)
    def pose(s, t):
        A = s.A; zero(A); r = A["rig"]; leve = adouci((t - 1.9) / 1.2); r.rotation_euler = (0, 0, .42); tourner(A, "Spine1", (1, 0, 0), .08 + .012 * math.sin(t * 1.7)); tourner(A, "Neck", (1, 0, 0), .10 * (1 - leve)); regard(A, .14 * (1 - leve) - .02, -.10 + .28 * leve, (-.18 * (1 - leve), .05 * leve), .25 * (1 - leve) + cligne(t, (2.0, 4.1, 5.7)), parole(t, 2.3, 5.4)); b = r.pose.bones["Spine1"].tail
        for g, u in (("Right", -1), ("Left", 1)): membre(A, g + "Arm", g + "ForeArm", (-u * .03, b.y - .19 - .03 * u, b.z - .33), (u, .3, -.8)); pointer(A, g + "Hand", (-u * 1., -.1, .1))
        for i, a in enumerate(s.G):
            q = t * 9 + i * 5; marcher(a, s.C, q, a["p"][0] + (.12 * math.sin(t * .4 + i)), a["p"][1], 0, .25 * (-1) ** i, penche=.08) if False else None; zero(a); a["rig"].location = (*a["p"], 0); a["rig"].rotation_euler = (0, 0, (.35, -.35, .2)[i]); tourner(a, "Spine", (1, 0, 0), .22 + .02 * math.sin(t * 1.2 + i)); tourner(a, "Neck", (1, 0, 0), .3); c = a["rig"].pose.bones["Spine1"].tail; [membre(a, g + "Arm", g + "ForeArm", (u * .04, c.y - .26, c.z - .22), (u, .3, -.8)) for g, u in (("Right", -1), ("Left", 1))]
        bpy.context.view_layer.update(); [q.maj((0, 0, .02)) for q in A["poils"]]; v = 1 + .13 * math.sin(t * 13) * math.sin(t * 5.7) + .07 * math.sin(t * 23); s.fl(t, .8, 1.); s.l.data.energy = 105 * v; s.l.location.x = .42 + .03 * math.sin(t * 9); k = adouci(t / 6.5); T = A["tete"][2]; viser((1.25 - .45 * k, -2.5 + 1.0 * k, 1.30 + .10 * k), (.05 - .36 * k, 1.0, 1.32 + .06 * k), 42 + 8 * k, (-.5, .95, T), 3.2)
    def lumiere(s): return Vector((.30, .15, 1.3))
    def finir(s, x, z, t, i): x = F.brume(x, z, (.05, .045, .045), .035, t, 12, .8, 5); x = F.etincelles(x, z, t, s.ecran(None), 22, 4, 220, 4.); x = F.neige(x, z, t, 130, (.05, .04), (.5, .4, .3), 2.4, 4, 1., 8., 1 / 90, .0014); return F.finir(x * 1.15, i, (.95, 1., 1.08), (1.05, 1., .93))


class C_:
    """Sur le rempart, sous l'orage."""
    def __init__(s):
        s.sc = scene(L_, H_, 14); ciel("#2a3448", .55); m = pierre("#6a6a6c", blocs=(.8, .4)); boite(0, 3.4, -3, 40, 4, 3, m); 
        for i in range(-9, 10): boite(i * 2.0, 5.2, 0, 1.15, .6, 1.75, m); 
        boite(0, 5.2, 0, 40, .6, .85, m); [revol([(2.6, -6), (2.6, 5.2), (2.9, 5.4), (2.9, 6.3), (2.6, 6.3), (2.6, 5.6)], m, x, 8.5, 0, 40) for x in (-11, 12)]; fer = metal("#7d8590", .3, .45); s.A = A = acteur(**AUDE); tunique(A, tissu("#2c3038", "#434a56"), tissu("#54202a", "#7c2f3a"), longue=.35, bottes=cuir("#2a1e16", "#4a3626")); cuirasse(A, fer); casque_guerre(A, fer); coiffe_ = vetement(A, ["helper-tights"], lambda p: p.z > A["tete"][2] - .30 and abs(p.x) < .16, .022, metal("#6a7078", .5, .6), .006, "camail"); cape(A, tissu("#3a1820", "#5c2630"), True); sourcils(A, ("#3a2618", "#5e4028"), 900); cheveux(A, 4000, .15, ("#3a2416", "#6c4a30"), .00022, (0, .25, -2.2)); A["rig"].location = (-.15, 0, 0); s.G = []
        for i, (x, y, cap) in enumerate(((-2.1, 3.7, 2.9), (-.75, 4.2, 3.3), (1.7, 3.9, 3.0), (3.4, 4.1, 3.3), (-4.2, 4.1, 3.2), (.75, 4.3, 2.8))): a = acteur(sexe=1, age=.5, graine=3 + i, teint="#a07c60"); tunique(a, tissu("#2c3038"), tissu(("#5a2630", "#3c4450")[i % 2]), longue=.35, bottes=cuir()); cuirasse(a, fer); casque_guerre(a, fer, ("nasal", "bord")[i % 2]); a["p"] = (x, y, cap); a["l"] = lance_(); s.G.append(a)
        s.t1 = point((-3.2, 2.6, 2.3), "#ff9242", 120, .1); s.cle = lampe((1.7, -1.8, 2.3), "#ffab6b", 62, .5, (0, 0, 1.6)); lampe((-2.2, 1.8, 3.4), "#86a8e8", 130, .8, (0, 0, 1.5)); s.ecl = lampe((6, 16, 14), "#cfe0ff", 0, 6, (0, 0, 1)); viser((.4, -1.6, 1.7), (0, 0, 1.6), 50); s.fl = flammes(-3.2, 2.7, 1.95, .34, .55, 2); revol([(.05, 0), (.06, 1.7), (.16, 1.95), (.14, 1.95)], fer, -3.2, 2.7, 0, 18)
    def eclair(s, t): return max(0, 1 - abs(t - 1.05) / .10) + .7 * max(0, 1 - abs(t - 1.32) / .07) + .8 * max(0, 1 - abs(t - 4.55) / .12)
    def pose(s, t):
        A = s.A; zero(A); r = A["rig"]; tour = adouci((t - .9) / .7); T = A["tete"][2]; r.rotation_euler = (0, 0, .75 * (1 - tour) + .10); tourner(A, "Spine1", (1, 0, 0), .04 + .015 * math.sin(t * 2.1)); regard(A, .02, -.35 * (1 - tour) + .05 * math.sin(t * .9), (0, .10 * (1 - tour)), .08 + cligne(t, (1.2, 3.3, 5.2)), parole(t, 1.9, 5.0, .17)); bras_ballants(A)
        for n in ("eyebrows-left-inner-up", "eyebrows-right-inner-up"): A["corps"].data.shape_keys.key_blocks[n].value = -.3
        for i, a in enumerate(s.G): zero(a); a["rig"].location = (a["p"][0], a["p"][1], 0); a["rig"].rotation_euler = (0, 0, a["p"][2] + .06 * math.sin(t + i)); b = a["rig"].pose.bones["Spine1"].tail; p = Vector((-.30, b.y - .24, b.z - .18)); membre(a, "RightArm", "RightForeArm", p, (-1, .5, -.6)); membre(a, "LeftArm", "LeftForeArm", (.28, b.y, b.z - .5), (1, .5, -.2)); a["l"].location = a["rig"].matrix_world @ (p + Vector((0, -.07, 0))); a["l"].rotation_euler = (.03, .02, 0)
        bpy.context.view_layer.update(); v = .5 + .4 * math.sin(t * 3.1); [q.maj((-.5 * v, .1, .1)) for q in A["poils"]]; s.ecl.data.energy = 26000 * s.eclair(t); s.fl(t, 1., 1.); s.t1.data.energy = 120 * (1 + .2 * math.sin(t * 11) * math.sin(t * 6)); s.cle.data.energy = 62 * (1 + .10 * math.sin(t * 11) * math.sin(t * 6)); k = adouci(t / 6); viser((.62 - .22 * k, -1.42 + .22 * k, T + .02), (-.02, 0, T - .06), 46, (-.1, -.05, T), 2.6)
    def lumiere(s): return Vector((-3.2, 2.7, 2.2))
    def finir(s, x, z, t, i): e = s.eclair(t); c = fond(z, None, (.030, .040, .065), (.07, .09, .14)) * (1 + 14 * e); x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 60), np.array((.045, .058, .088)) * (1 + 8 * e), .03, t, 90, .7); x = F.pluie(x, z, t, 1000, tuple(q * (1 + 5 * e) for q in (.30, .36, .48))); return F.finir(x * 1.25, i, (.93, 1., 1.10), (1.05, 1., .94), .95)


def lance_(l=2.5): o = tube([(0, 0, -l * .45), (0, 0, l * .50)], [.015, .013], cuir("#4a3422", "#7a5a3c")); p = tube([(0, 0, l * .50), (0, 0, l * .53), (0, 0, l * .60)], [.012, .032, .002], metal("#a5abb2", .25, .3), n=5); p.parent = o; return o


class D_:
    """Mille torches dans la plaine."""
    def __init__(s):
        s.sc = scene(L_, H_, 10); ciel("#1c2438", .5); f = lambda x, y: .8 * noise.noise(Vector((x * .03, y * .03, 7))) - 7. + (.0 if y < 60 else .012 * (y - 60)); s.f = f; grille("plaine", -190, 190, 6, 420, 260, 260, f, uni("#2c2a24", .95, bosse=.06, ech=2)); montagnes(560, 110, 640, 2.2, uni("#20242e", .9)); m = pierre("#6a6a6c", blocs=(.8, .4)); boite(0, 2.6, -4, 50, 3, 4, m); boite(0, 3.7, 0, 50, .6, .8, m)
        for i in range(-12, 13): boite(i * 2.0 + .8, 3.7, 0, 1.0, .6, 1.30, m)
        fer = metal("#7d8590", .3, .45); s.L = []
        for i, (x, kw) in enumerate(((-.6, AUDE), (-2.9, dict(sexe=1, age=.5)), (2.1, dict(sexe=1, age=.6)))): a = acteur(**kw, graine=i); tunique(a, tissu("#2c3038"), tissu("#54202a"), longue=.35, bottes=cuir()); cuirasse(a, fer); casque_guerre(a, fer, "nasal" if i != 2 else "bord"); cape(a, tissu("#3a1820", "#5c2630"), True); a["x"] = x; a["l"] = lance_() if i else None; s.L.append(a)
        # l'armée : quatre soldats en marche, recopiés
        s.C = Capture(CMU + "/007/07_01.bvh", 2, None, 4).boucler(24, 40); G = []; sombre = metal("#4a4a4e", .5, .5); s.poses = []
        for k in range(4):
            a = acteur(sexe=1, age=.5, graine=9); tunique(a, tissu("#2a2624"), tissu("#3a3634"), longue=.3); casque_guerre(a, sombre); marcher(a, s.C, k * len(s.C.im) / 4, 0, 0, 0, 0.); b = a["rig"].pose.bones["Spine1"].tail; membre(a, "RightArm", "RightForeArm", (-.28, b.y - .28, b.z + .05), (-1, .4, -.6)); bpy.context.view_layer.update(); w = a["rig"].matrix_world @ Vector((-.28, b.y - .34, b.z + .1)); T = tube([w + Vector((0, 0, -.5)), w + Vector((0, 0, .45))], [.016, .02], cuir()); me = figurant(a); ob = copie(me, 0, 0, 0); me = groupe([ob, T]); s.poses.append((me, w + Vector((0, 0, .6)))); effacer(a, T, ob)
        rg = random.Random(5); s.S = []; feu_ = uni("#ff8a2c", .5, 0, 60.); bpy.ops.mesh.primitive_ico_sphere_add(radius=.13, subdivisions=2, location=(0, 0, -500)); fm = bpy.context.object; fm.scale.z = 1.9; fm.data.materials.append(feu_)
        for i in range(620):
            y = 26 + 150 * rg.random() ** 1.25; x = (rg.random() - .5) * (34 + y * .95); k = rg.randrange(4); o = copie(s.poses[k][0], x, y, 0, rg.uniform(-.12, .12)); t_ = None
            if rg.random() < .55: t_ = bpy.data.objects.new("t", fm.data); bpy.context.scene.collection.objects.link(t_); t_.scale = (.75 + y * .005, .75 + y * .005, 1.4 + y * .008)
            s.S.append((o, t_, x, y, rg.uniform(.9, 1.1), rg.uniform(0, 6.28), s.poses[k][1]))
        for i in range(34): y = 24 + i * 4.; point((rg.uniform(-.5, .5) * (26 + y), y, f(0, y) + 4.5), "#ff8a3c", 5200, .5)
        # des engins de siège au milieu de la foule
        b = cuir("#2a1f16", "#4a3826")
        for x, y in ((-16, 62), (13, 74), (34, 96)):
            z = f(x, y)
            for u in (-1.4, 1.4): tube([(x + u, y - 2, z), (x + u * .6, y, z + 6.5)], [.2, .16], b); tube([(x + u, y + 2, z), (x + u * .6, y, z + 6.5)], [.2, .16], b)
            tube([(x, y - 3.5, z + 2.5), (x, y + 5.5, z + 12.5)], [.24, .12], b); boite(x, y - 3.6, z + 1.2, 1.8, 1.6, 1.8, b)
        lampe((-6, -4, 5), "#7f9ee0", 160, 2, (0, 1, 1)); lampe((3.5, 1.2, 2.4), "#ff9646", 22, .3, (0, 1.5, 1.3))
    def pose(s, t):
        for i, a in enumerate(s.L):
            zero(a); a["rig"].location = (a["x"], 2.2, 0); a["rig"].rotation_euler = (0, 0, math.pi + (.12, -.2, .25)[i]); tourner(a, "Spine1", (1, 0, 0), .04 + .012 * math.sin(t * 1.8 + i)); tourner(a, "Head", (0, 0, 1), (.25 - .5 * adouci((t - 1.2) / 1.6), .1, -.1)[i]); b = a["rig"].pose.bones["Spine1"].tail; bras_ballants(a)
            if a["l"]: p = Vector((-.32, b.y - .22, b.z - .15)); membre(a, "RightArm", "RightForeArm", p, (-1, .5, -.6)); bpy.context.view_layer.update(); a["l"].location = a["rig"].matrix_world @ (p + Vector((0, -.07, 0))); a["l"].rotation_euler = (.02, .03, 0)
        for o, f_, x, y, v, ph, w in s.S:
            Y = y - 1.25 * v * t; z = s.f(x, Y) + .05 * abs(math.sin(t * 6 * v + ph)); o.location = (x, Y, z)
            if f_: f_.location = (x + w.x, Y + w.y, z + w.z + .05); f_.scale.z = (1.4 + y * .008) * (1 + .3 * math.sin(t * 15 + ph))
        k = adouci(t / 7); viser((.75 - .5 * k, -.9 - .6 * k, 2.15 + 1.0 * k), (.1, 26, -4.2 - .3 * k), 30)
    def finir(s, x, z, t, i): c = fond(z, None, (.018, .024, .045), (.13, .085, .070), (.5, .56), (.22, .10, .05), (.6, .25)); x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 330), (.150, .090, .062), .0060, t, 30, .8, 8); x = F.neige(x, np.minimum(z, 40), t, 260, (.5, .45), (1.4, .55, .18), 1.8, 5, 1.6, 20., 1 / 70, .0035); return F.finir(x * 1.9, i, (.95, 1., 1.10), (1.05, 1., .92))


PLANS = {"A": A_, "B": B_, "C": C_, "D": D_}; ORDRE = "ABCD"; ACTE, TITRE = "ACTE II", "LE GLAIVE ET LE TEMPLE"
VOIX = [("B", 2.2, ["Mille ans ont passé.", .4, "La flamme, elle, brûle toujours."], 9, .9, "Frère Anselme", "Mille ans ont passé. La flamme, elle, brûle toujours."), ("C", 1.8, ["Tenez la porte !", .3, "Les renforts arrivent à l'aube."], 1, 1., "Capitaine Aude", "Tenez la porte ! Les renforts arrivent à l'aube.")]


def ambiance(s):
    d = s.debut; T = s.total; s.vent([(0, 0), (1, .6), (d["B"], .5), (d["B"] + .3, .08), (d["C"], .08), (d["C"] + .3, .9), (d["D"], .8), (d["D"] + .5, .5), (T, 0)])
    for i in range(12): s.pas(.2 + i * .45, .10)
    s.feu([(0, 0), (d["B"], 0), (d["B"] + .2, .8), (d["C"], .7), (d["C"] + .2, .25), (d["D"], .2), (T, 0)]); s.pluie([(0, 0), (d["C"], 0), (d["C"] + .2, 1), (d["D"], .9), (d["D"] + .3, 0), (T, 0)], .22)
    for q, v in ((1.35, .8), (4.8, .9)): s.explosion(d["C"] + q, v * .55)
    s.grondement([(0, 0), (d["D"], 0), (d["D"] + 1, .8), (T - 1, 1), (T, 0)], .55, 40, 220)
    for i in range(14): s.sourd(d["D"] + .3 + i * .48, .5, 55)
    s.fichier("cor_attaque.ogg", d["D"] + 1.2, .5, 1.1, True); s.musique("age_3.ogg", [(0, 0), (.8, .5), (d["B"], .4), (d["B"] + 2, .22), (d["C"], .3), (d["C"] + 1.8, .25), (d["D"], .45), (d["D"] + 2, .7), (T - 1, .7), (T, 0)])
