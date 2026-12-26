#!/usr/bin/env python3
"""Film d'ouverture de la mission 1. python3 premier_feu.py <plan> [début fin]  → /tmp/film/<plan>_####.exr puis .png"""
import sys, time
from decors import *
import finition as F
CMU = os.environ.get("CMU", "/tmp/mh/cmu-mocap/data"); SORTIE = "/tmp/film"; IPS = {"A": 12, "B": 8, "C": 12, "D": 6}
DUREE = {"A": 5.5, "B": 5.5, "C": 5., "D": 7.}; L_, H_ = 960, 408
AMA = dict(sexe=0, age=1., race=(.3, .6, .1), muscle=.4, poids=.35, taille=.35, visage=[("head/head-age-incr", 1.), ("cheek/*-cheek-bones-incr", .8), ("cheek/*-cheek-inner-decr", .9), ("eyes/*-eye-bag-incr", 1.), ("eyes/*-eye-eyefold-down", .5), ("nose/nose-hump-incr", .6), ("mouth/mouth-laugh-lines-in", 1.), ("mouth/mouth-upperlip-volume-decr", .7), ("mouth/mouth-lowerlip-volume-decr", .6), ("mouth/mouth-angles-down", .3)], teint="#b08a6e", iris="#4a3420", rides=1.)
GENS = [dict(sexe=1, age=.6, muscle=.7, taille=.6, teint="#a07755"), dict(sexe=0, age=.5, taille=.5, teint="#b08562"), dict(sexe=1, age=.75, taille=.5, teint="#96704f", rides=.5), dict(sexe=0, age=.19, taille=.45, teint="#b58c6a"), dict(sexe=1, age=.5, muscle=.8, taille=.7, teint="#a57c58"), dict(sexe=0, age=.65, taille=.45, teint="#a67d5c", rides=.2), dict(sexe=1, age=.55, taille=.55, teint="#9a7452")]
PEAUX = [("#3d2b1d", "#80623f"), ("#54422f", "#a08a66"), ("#2c2320", "#6b5a4b"), ("#6a5238", "#b89a6e"), ("#40342c", "#8d7a66")]
adouci = lambda x: (lambda t: t * t * (3 - 2 * t))(max(0., min(1., x)))


def corne(A, ray=.034):
    """Corne évidée, pleine de braises, tenue à deux mains."""
    m = N("corne"); p = m.n("BsdfPrincipled"); m.l(p.outputs[0], m.out.inputs[0]); co = m.n("TexCoord").outputs["Object"]; m.l(m.rampe(m.bruit(22, 5, co), (.3, lin("#2b2018")), (.7, lin("#8a7350"))), p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .5
    o = tube([(0, .0 + .10 * t * t, -.17 * t) for t in np.linspace(0, 1, 14)], [ray * (1 - .82 * t) for t in np.linspace(0, 1, 14)], m.m)
    k = N("ch"); q = k.n("BsdfPrincipled"); k.l(q.outputs[0], k.out.inputs[0]); q.inputs["Base Color"].default_value = (.03, .02, .02, 1); c2 = k.n("TexCoord").outputs["Object"]; k.l(k.rampe(k.bruit(70, 3, c2), (.42, (.02, 0, 0)), (.55, (1, .18, .02)), (.7, (1, .6, .2))), q.inputs["Emission Color"])
    bpy.ops.mesh.primitive_ico_sphere_add(radius=ray * .95, subdivisions=4); b = bpy.context.object; b.scale.z = .55; b.data.materials.append(k.m); b.parent = o
    for v in b.data.vertices: v.co *= 1 + .3 * noise.noise(v.co * 60)
    return o, q


def lance(A, l=2.1):
    o = tube([(0, 0, -l * .55), (0, 0, l * .43)], [.014, .012], cuir("#4a3422", "#7a5a3c")); p = tube([(0, 0, l * .43), (0, 0, l * .47), (0, 0, l * .53)], [.012, .024, .002], cuir("#4b4d52", "#83858a"), n=5); p.parent = o; p.data.vertices[0].co = p.data.vertices[0].co; return o


def mains_corne(A, c, p):
    membre(A, "RightArm", "RightForeArm", (p[0] - .045, p[1] + .05, p[2] - .06), (-1, .3, -.9)); membre(A, "LeftArm", "LeftForeArm", (p[0] + .045, p[1] + .05, p[2] - .08), (1, .3, -.9))
    for s, g in ((-1, "Right"), (1, "Left")): pointer(A, g + "Hand", (-s * .55, -.8, .25))
    c.location = A["rig"].matrix_world @ Vector(p); c.rotation_euler = (.15, 0, A["rig"].rotation_euler.z)


class A_:
    """La marche dans la tempête."""
    def __init__(s):
        s.sc = scene(L_, H_, 8); ciel("#22304c", .42); f = lambda x, y: .5 * noise.noise(Vector((x * .06, y * .06, 2))) + .06 * noise.noise(Vector((x * .5, y * .5, 5))); s.f = f
        grille("sol", -70, 70, -14, 120, 420, 320, f, neige("#c9d6ea")); montagnes(420, 170, 520, 3.3, roche(.45, "#3a4050")); m = mats_sapin(); rg = random.Random(4)
        for i in range(46):
            x, y = rg.uniform(-46, 46), rg.uniform(9, 62); sapin(x, y, f(x, y) - .1, rg.uniform(5, 11), i, m)
        for x, y, h in ((-8.6, -5.5, 5.5), (8.9, -4.0, 7)): sapin(x, y, f(x, y), h, 90 + int(h), m)
        s.C = Capture(CMU + "/007/07_01.bvh", 2, None, 4).boucler(24, 40); s.L = []; ordre = [GENS[0], AMA, GENS[3], GENS[1], GENS[4], GENS[2], GENS[5], GENS[6]]; dx = 0
        for i, g in enumerate(ordre):
            a = acteur(**g, graine=i); costume(a, PEAUX[i % 5], nb=5200, ray=.0016, long_=.075); a["x"] = 3.4 - dx; a["y"] = .35 * math.sin(i * 2.3); a["ph"] = i * .37; dx += 1.25 + .35 * math.sin(i * 1.9) + (.25 if i == 0 else 0); s.L.append(a)
            if i in (0, 4, 7): a["lance"] = lance(a)
            if i in (3, 5, 6):
                bpy.ops.mesh.primitive_uv_sphere_add(radius=.2); o = bpy.context.object; o.scale = (1.1, .75, 1.25); o.data.materials.append(cuir()); a["sac"] = o; a["poils"].append(Poils(o, 2500, .06, poil(*PEAUX[(i + 2) % 5]), a["rng"], ray=.0016, couchage=.6))
        s.corne, s.braise = corne(s.L[1]); s.feu = point((0, 0, 0), "#ff9a4a", 30, .06); s.torche = point((0, 0, 0), "#ff8f3c", 170, .1); viser((0, -11, 1.4), (0, 0, 1), 40); s.flamme = flammes(0, 0, 0, .34, .62, 3); s.pl = [o for o in bpy.data.objects if o.name.startswith("Plane")]
        s.bois = tube([(0, 0, -.45), (0, 0, .15)], [.018, .026], cuir("#2a1c12", "#4a3424")); lampe((-14, 18, 16), "#8fb0f0", 5200, 6, (0, 0, 0))
    def pose(s, t):
        for i, a in enumerate(s.L):
            r = a["rig"]; zero(a); q = (t * 1.02 / 1.0 + a["ph"]) * 26 / (2.0 if a is not s.L[2] else 1.6); d, e = s.C.poser(a, q, bras=i not in (1,)); pas = (Vector(s.C.pas).xy.length * e) / len(s.C.im); x = a["x"] + (q - a["ph"] * 13) * pas * .92 - 3.2; y = a["y"]
            tourner(a, "LowerBack", (1, 0, 0), .20 + .05 * math.sin(i)); tourner(a, "Neck", (1, 0, 0), .16)
            haut = d.z - a["rig"].data.bones["Hips"].head_local.z; r.rotation_euler = (0, 0, math.pi / 2); r.location = (x, y, s.f(x, y) + haut - .07); bpy.context.view_layer.update()
            if i == 1:
                b = r.pose.bones["Spine1"].tail; p = (0, b.y - .27, b.z - .10); mains_corne(a, s.corne, p); bpy.context.view_layer.update(); s.feu.location = s.corne.matrix_world @ Vector((0, 0, .05)); s.feu.data.energy = 26 * (1 + .25 * math.sin(t * 9) * math.sin(t * 5.3)); s.corne.scale = (1.3,) * 3
            if "lance" in a:
                b = r.pose.bones["Spine1"].tail; p = Vector((-.30, b.y - .26, b.z - .22)); membre(a, "RightArm", "RightForeArm", p, (-1, .5, -.6)); w = r.matrix_world @ p
                if i == 0: s.bois.location = w; s.bois.rotation_euler = (.0, .25, 0); w = w + Vector((.05, -.02, .2)); s.w = w; s.torche.location = w + Vector((0, -.05, .28)); s.torche.data.energy = 150 * (1 + .22 * math.sin(t * 11) * math.sin(t * 6.1 + 1)); s.flamme(t, 1, 1)
                a["lance"].location = r.matrix_world @ Vector((.27, b.y + .1, b.z - .1)); a["lance"].rotation_euler = (.0, .22, 0)
                if i == 0:
                    for o in s.pl: o.location = (w.x - .05, w.y, w.z + .27)
            if "sac" in a: b = r.pose.bones["Spine1"]; a["sac"].location = r.matrix_world @ (b.tail + Vector((0, .24, -.12))); a["sac"].rotation_euler = (.2, 0, math.pi / 2)
            bpy.context.view_layer.update(); v = .55 + .35 * math.sin(t * 2.3 + i) + .2 * math.sin(t * 5.1 + i * 2)
            for p in a["poils"]: p.maj((-.9 * v, .1, .25 * v))
        k = adouci(t / 5.5); viser((-1.2 + 1.5 * k, -10.2 + 1.9 * k, 1.05 + .15 * k), (.1 + .55 * k, 2, 1.25), 38)
    def finir(s, x, z, t, i):
        x = F.brume(x, z, (.030, .044, .078), .034, t, 150, .8); P = s.ecran(s.torche.location) if hasattr(s, "torche") else None; x = F.neige(x, z, t, 4200, (5.5, -1.7), (.17, .22, .34), 2.1, 5, 1.6, 26., 1 / 48, .007, feux=[(*P, (1.0, .42, .14), 95)] if P else ()); y = F.finir(x * 1.35, i, (.92, 1., 1.14), (1.06, 1., .92)); return y * adouci(t / 1.2)


class B_:
    """Ama et la braise."""
    def __init__(s):
        s.sc = scene(L_, H_, 12); ciel("#1c2a44", .4); s.A = A = acteur(**AMA); costume(A, PEAUX[1], nb=38000, long_=.05, ray=.00035); cheveux(A, 5200, .1, couche=(0, .5, -1.4)); sourcils(A); t = A["tete"]; s.hz = t[2]; s.y = t[1]; s.corne, s.braise = corne(A); s.l = point((0, s.y - .24, s.hz - .3), "#ffab6b", 3, .045)
        lampe((1.1, s.y + .7, s.hz + .8), "#9fc0ff", 42, .5, (0, s.y, s.hz)); lampe((-1.5, s.y - .9, s.hz + .8), "#6f8fc4", 9, 1.2, (0, s.y, s.hz)); rg = random.Random(3); m = mats_sapin()
        for i in range(12): sapin(rg.uniform(-14, 9), rg.uniform(9, 22), -1, rg.uniform(6, 11), 200 + i, m)
    def pose(s, t):
        A = s.A; zero(A); sf = adouci((t - 1.1) / .5) * (1 - adouci((t - 2.5) / .5)); leve = adouci((t - 3.0) / 1.1); K = A["corps"].data.shape_keys.key_blocks
        tourner(A, "Spine1", (1, 0, 0), .10 + .015 * math.sin(t * 1.9)); tourner(A, "Neck", (1, 0, 0), .15 * (1 - leve)); tourner(A, "Head", (1, 0, 0), .20 * (1 - leve) - .02 + .05 * sf); tourner(A, "Head", (0, 0, 1), -.12 + .30 * leve); tourner(A, "Head", (0, 1, 0), .05 * math.sin(t * .8))
        cl = max(0, 1 - abs(t - 3.0) / .14) + max(0, 1 - abs(t - 4.7) / .13); bas = .42 * (1 - leve)
        for n in ("eye-left-closure", "eye-right-closure"): K[n].value = min(1, bas + cl)
        parle = max(0, math.sin(t * 13) * math.sin(t * 4.3 + 1)) * (1 if 3.3 < t < 5.4 else 0); K["mouth-eversion"].value = .75 * sf; K["mouth-open"].value = .05 * sf + .13 * parle
        for n in ("eyebrows-left-inner-up", "eyebrows-right-inner-up"): K[n].value = .5 * leve
        p = (0, s.y - .23, s.hz - .235 + .012 * math.sin(t * 1.9)); mains_corne(A, s.corne, p); f = 1 + .12 * math.sin(t * 17) * math.sin(t * 7.3); s.braise.inputs["Emission Strength"].default_value = (5 + 22 * sf) * f; s.l.location = (p[0], p[1] - .005, p[2] + .055); s.l.data.energy = (1.5 + 2.4 * sf) * f * .62
        for y in A["yeux"]: y.rotation_euler = (-.28 * (1 - leve), 0, .12 * leve)
        bpy.context.view_layer.update(); v = .3 + .25 * math.sin(t * 2.7) + .15 * math.sin(t * 6.3)
        for q in A["poils"]: q.maj((-.35 * v, .1 * v, .05 * v))
        k = adouci(t / 5.5); viser((.30 - .10 * k, s.y - 1.06 + .10 * k, s.hz - .03), (.015, s.y, s.hz - .095), 54, (0, s.y - .05, s.hz), 2.4)
    def finir(s, x, z, t, i):
        x = F.brume(x, z, (.020, .030, .055), .03, t, 60, .6); sf = adouci((t - 1.1) / .5) * (1 - adouci((t - 2.5) / .5)); P = s.ecran(s.l.location)
        if sf > .02: x = F.etincelles(x, z, t, P, 16, 4, 150, 4. * sf)
        x = F.neige(x, z, t, 420, (.8, -.5), (.20, .26, .40), 3.4, 8, 1.1, 14., 1 / 96, .0042, feux=[(*P, (1.1, .45, .14), 150)]); return F.finir(x * 1.55, i, (.93, 1., 1.12), (1.06, 1., .92))


class C_:
    """Le premier feu prend."""
    def __init__(s):
        s.sc = scene(L_, H_, 9); ciel("#1a2740", .38); f = lambda x, y: .10 * noise.noise(Vector((x * .5, y * .5, 5))) + .4 * noise.noise(Vector((x * .07, y * .07, 1))) * min(1, max(0, (math.hypot(x, y) - 3) / 6)); grille("sol", -34, 34, -8, 60, 300, 300, f, neige("#c9d6ea")); m = mats_sapin(); rg = random.Random(8)
        for i in range(26): x, y = rg.uniform(-26, 26), rg.uniform(8, 40); sapin(x, y, f(x, y) - .1, rg.uniform(5, 10), 300 + i, m)
        buches(0, 0, .02); viser((1.5, -4.4, 1.0), (0, 0, .7), 40); s.fl = flammes(0, 0, .04, .80, 1.12, 1); s.l = point((0, -.05, .55), "#ff9240", 10, .22); s.L = []
        # assise, angle autour du feu, personnage
        for i, (g, ang, d, acc) in enumerate(((AMA, 200, 1.02, 1), (GENS[3], 52, 1.45, 1), (GENS[1], 84, 1.6, 1), (GENS[0], 118, 1.75, 0), (GENS[2], 152, 1.6, 1), (GENS[5], 20, 1.75, 1), (GENS[4], 66, 2.6, 0))):
            a = acteur(**g, graine=20 + i); costume(a, PEAUX[(i + 1) % 5], nb=7500 if d < 2 else 4500, ray=.0011, long_=.065, capuche=i not in (3, 6)); sourcils(a, ("#2a1d14", "#4a3424") if i else ("#5a544e", "#9a948c"), 500)
            if i in (3, 6): cheveux(a, 6000, .13, ("#1d130d", "#4a3322"), .0005)
            if i == 0: cheveux(a, 3000, .09, couche=(0, .5, -1.4), ray=.0004)
            w = math.radians(ang); a["p"] = (math.cos(w) * d, math.sin(w) * d); a["cap"] = math.atan2(-a["p"][1], -a["p"][0]) + math.pi / 2; a["acc"] = acc; s.L.append(a)
        s.corne, s.braise = corne(s.L[0]); lampe((-9, 14, 9), "#8fb0f0", 1500, 4, (0, 0, .5))
    def pose(s, t):
        prend = adouci((t - 1.5) / 1.9)
        for i, a in enumerate(s.L):
            zero(a); r = a["rig"]; H = r.data.bones["Hips"].head_local.z; e = H / .95; hp = r.pose.bones["Hips"]; resp = .012 * math.sin(t * 1.7 + i * 1.3); verse = adouci(t / 1.0) * (1 - adouci((t - 2.0) / .8)) if i == 0 else 0
            if a["acc"]:
                bpy.context.view_layer.update(); hp.matrix = Matrix.Translation((0, 0, -.55 * H)) @ hp.matrix; bpy.context.view_layer.update(); z0 = .07 * e
                membre(a, "LeftUpLeg", "LeftLeg", (.13 * e, -.30 * e, z0 + .02), (.25, -1, .4)); pointer(a, "LeftFoot", (0, -1, -.35)); membre(a, "RightUpLeg", "RightLeg", (-.12 * e, .30 * e, z0 + .02), (-.2, -1, -.6)); pointer(a, "RightFoot", (0, -.45, -.9))
            tourner(a, "LowerBack", (1, 0, 0), .18 + resp + .34 * verse); tourner(a, "Neck", (1, 0, 0), .08 - .10 * prend); tourner(a, "Head", (0, 0, 1), .16 * math.sin(t * .5 + i * 2)); b = r.pose.bones["Spine1"].tail
            r.location = (*a["p"], -.03); r.rotation_euler = (0, 0, a["cap"]); bpy.context.view_layer.update()
            if i == 0:
                p = (0, b.y - .30 - .14 * verse, b.z - .16 - .10 * verse); mains_corne(a, s.corne, p); s.corne.rotation_euler.x += 1.15 * verse; s.braise.inputs["Emission Strength"].default_value = 14
            else:
                tend = prend * (.9 if i != 4 else .5); g = .05 * math.sin(t * 1.3 + i)
                membre(a, "RightArm", "RightForeArm", (-.10 - .03 * tend, b.y - .22 - .20 * tend, b.z - .26 + .05 * tend + g * .3), (-1, .3, -.8)); membre(a, "LeftArm", "LeftForeArm", (.10 + .03 * tend, b.y - .22 - .20 * tend, b.z - .26 + .05 * tend - g * .3), (1, .3, -.8))
                for n in ("Right", "Left"): pointer(a, n + "Hand", (0, -.75, .6 * tend + .1))
            K = a["corps"].data.shape_keys.key_blocks; K["mouth-corner-puller"].value = .75 * prend; cl = max(0, 1 - abs((t + i * .77) % 3.1 - 1) / .13)
            for n in ("eye-left-closure", "eye-right-closure"): K[n].value = min(1, .22 + cl)
            bpy.context.view_layer.update()
            for q in a["poils"]: q.maj((.12 * math.sin(t * 2 + i), 0, .05))
        v = 1 + .16 * math.sin(t * 13) * math.sin(t * 5.7) + .08 * math.sin(t * 23); s.fl(t, 1., .10 + .95 * prend); s.l.location = (.05 * math.sin(t * 9), -.05, .28 + .5 * prend); s.l.data.energy = (14 + 330 * prend) * v; k = adouci(t / 5); viser((1.75 - .9 * k, -4.5 + .9 * k, 1.02 + .10 * k), (.05, .3, .86), 32, (0, .6, .8), 4.)
    def finir(s, x, z, t, i):
        prend = adouci((t - 1.5) / 1.9); x = F.brume(x, z, (.024, .034, .060), .028, t, 50, .6); P = s.ecran(Vector((0, 0, .5))); x = F.etincelles(x, z, t, P, int(8 + 50 * prend), 6, 260, 5.); x = F.neige(x, z, t, 1300, (.7, -.8), (.14, .18, .28), 2.2, 9, 1.3, 22., 1 / 60, .0055, feux=[(*P, tuple(prend * c for c in (1.1, .45, .13)), 260)]); return F.finir(x * 1.2, i, (.94, 1., 1.10), (1.05, 1., .92))


class D_:
    """L'aube, et ce qui passe dans la vallée."""
    def __init__(s):
        s.sc = scene(L_, H_, 8); ciel("#b9b2c4", .55); f = lambda x, y: 1.1 * noise.noise(Vector((x * .03, y * .03, 7))) * min(1, max(0, (y - 2) / 14)) - .055 * max(0, y - 3) * (1 if y < 45 else 45 / y) + .05 * noise.noise(Vector((x * .6, y * .6, 5))); s.f = f
        grille("sol", -90, 90, -6, 190, 420, 420, f, neige("#e6e4ea")); montagnes(620, 270, 760, 5.1, roche(.55, "#4c4a58")); m = mats_sapin(); rg = random.Random(11)
        for i in range(60):
            x, y = rg.uniform(-85, 85), rg.uniform(40, 120)
            if abs(x) > 13 or y > 75: sapin(x, y, f(x, y) - .1, rg.uniform(6, 13), 400 + i, m)
        s.M = []
        for i, (x, y, h, cap) in enumerate(((5.5, 25, 3.5, -1.42), (-3.5, 31, 3.1, -1.5), (13.5, 34, 3.3, -1.45), (1.2, 27.5, 1.7, -1.4))): a = mammouth(x, y, 0, cap, h, i, 42000 if h > 2 else 16000, .5, .006); s.M.append((a, x, y, cap, h))
        s.L = []
        for i, (g, x, y) in enumerate(((GENS[0], 1.55, .1), (GENS[4], 2.45, .55), (AMA, .72, .35))):
            a = acteur(**g, graine=40 + i); costume(a, PEAUX[i], nb=20000, ray=.0008, long_=.06, capuche=i != 0); a["p"] = (x, y)
            if i == 0: cheveux(a, 9000, .15, ("#1d130d", "#4a3322"), .0004)
            if i < 2: a["lance"] = lance(a)
            s.L.append(a)
        so = bpy.data.lights.new("s", "SUN"); so.energy = 13; so.angle = .02; so.color = lin("#ffc893"); o = bpy.data.objects.new("s", so); bpy.context.scene.collection.objects.link(o); o.rotation_euler = Vector((.55, -1, -.22)).to_track_quat("-Z", "Y").to_euler()
    def pose(s, t):
        for a, x, y, cap, h in s.M:
            v = .62 * h / 3.3; X = x - v * t * 1.0; o = a.objet; o.location = (X, y + .06 * v * t, s.f(X, y) - .12); o.rotation_euler = (0, 0, cap); a(t * (1. if h > 2 else 1.6))
        for i, a in enumerate(s.L):
            zero(a); r = a["rig"]; r.location = (*a["p"], s.f(*a["p"]) - .05); r.rotation_euler = (0, 0, math.pi + (.18, .30, -.12)[i]); tourner(a, "Spine1", (1, 0, 0), .05 + .012 * math.sin(t * 1.6 + i)); tourner(a, "Head", (0, 0, 1), (.10, .22, -.05)[i] + (.45 * adouci((t - 2.6) / .8) if i == 0 else 0) * -1); b = r.pose.bones["Spine1"].tail; bpy.context.view_layer.update()
            if "lance" in a: p = Vector((-.36, b.y - .22, b.z - .12)); membre(a, "RightArm", "RightForeArm", p, (-1, .4, -.7)); pointer(a, "RightHand", (0, -1, .1)); a["lance"].location = r.matrix_world @ (p + Vector((0, -.09, .0))); a["lance"].rotation_euler = (.03, .05, 0); membre(a, "LeftArm", "LeftForeArm", (.27, b.y + .02, b.z - .50), (1, .5, -.2))
            else: membre(a, "RightArm", "RightForeArm", (-.10, b.y - .25, b.z - .24), (-1, .3, -.8)); membre(a, "LeftArm", "LeftForeArm", (.10, b.y - .25, b.z - .24), (1, .3, -.8))
            bpy.context.view_layer.update(); v = .3 + .2 * math.sin(t * 2.1 + i)
            for q in a["poils"]: q.maj((.35 * v, 0, .05))
        k = adouci(t / 7); viser((-.5 + .7 * k, -3.1 - .3 * k, 1.35 + .75 * k), (1.5 - .5 * k, 14, .35 + .25 * k), 36)
    def finir(s, x, z, t, i):
        ciel_ = np.clip(F.cv2.GaussianBlur((F.cv2.medianBlur(np.minimum(z, 3000).astype(np.float32), 5) > 2000).astype(np.float32), (0, 0), 1.0), 0, 1)[..., None]; h, w = z.shape; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); sol = np.exp(-(((X - w * .30) / (w * .42)) ** 2 + ((Y - h * .30) / (h * .5)) ** 2)); g = np.clip(1 - Y / (h * .62), 0, 1)[..., None]; c = np.array((.95, .52, .30)) * (1 - g) + np.array((.34, .38, .56)) * g; c = c + sol[..., None] * np.array((1.5, .85, .40)); x = (c * ciel_ + np.minimum(x, 3) * (1 - ciel_)).astype(np.float32); x = F.brume(x, np.minimum(z, 190), c, .0125, t, 26, .7, 9); x = F.neige(x, np.minimum(z, 60), t, 260, (.5, -.35), (1.2, .95, .75), 2.0, 12, 1.5, 20., 1 / 60, .005); return F.finir(x * .82, i, (1., .98, 1.06), (1.05, 1., .92), 1.12)


def ecran_de(sc):
    from bpy_extras.object_utils import world_to_camera_view as w
    def e(p): bpy.context.view_layer.update(); q = w(sc, sc.camera, Vector(p)); return q.x * sc.render.resolution_x, (1 - q.y) * sc.render.resolution_y
    return e


if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True); pl = sys.argv[1]; T0 = time.time(); s = {"A": A_, "B": B_, "C": C_, "D": D_}[pl](); s.ecran = ecran_de(s.sc); n = int(DUREE[pl] * IPS[pl]) + 1; I = range(n) if len(sys.argv) < 4 else range(int(sys.argv[2]), min(n, int(sys.argv[3])), int(sys.argv[4]) if len(sys.argv) > 4 else 1); print("décor", round(time.time() - T0), "s", flush=True)
    import cv2
    for i in I:
        f = f"{SORTIE}/{pl}_{i:04d}"
        if os.path.exists(f + ".png") and "neuf" not in sys.argv: continue
        t0 = time.time(); t = i / IPS[pl]; s.pose(t); t1 = time.time(); image(f + ".exr"); x, z = F.lire(f + ".exr"); np.save(f + ".npy", np.concatenate([x, z[..., None]], -1).astype(np.float16).clip(0, 6e4)); y = s.finir(x.copy(), z, t, i); cv2.imwrite(f + ".png", (y[..., ::-1] * 255).astype(np.uint8)); os.remove(f + ".exr"); print(pl, i, round(t1 - t0, 1), round(time.time() - t1, 1), flush=True)
