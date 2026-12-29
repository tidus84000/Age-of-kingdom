"""Fin de la campagne : la cabine, l'allumage, au-dessus des nuages, la flamme en apesanteur."""
from acte5 import *
import acte5 as V5
L_, H_ = 960, 408; IPS = {"A": 8, "B": 12, "C": 8, "D": 8}; DUREE = {"A": 6.5, "B": 5., "C": 7.5, "D": 10.}


def terre(r, seg=160):
    """La Terre vue de haut : mers, terres ocre et vertes, nuages, liseré bleu."""
    m = bpy.data.materials.new("terre"); m.use_nodes = True; t = m.node_tree; n, l = t.nodes, t.links; b = [q for q in n if q.type == "BSDF_PRINCIPLED"][0]; co = n.new("ShaderNodeTexCoord")
    def br(e, d, r_, dis=0.): q = n.new("ShaderNodeTexNoise"); q.inputs["Scale"].default_value = e; q.inputs["Detail"].default_value = d; q.inputs["Roughness"].default_value = r_; q.inputs["Distortion"].default_value = dis; l.new(co.outputs["Generated"], q.inputs["Vector"]); return q.outputs[0]
    def rampe(s, *p):
        q = n.new("ShaderNodeValToRGB"); q.color_ramp.elements[0].position, q.color_ramp.elements[0].color = p[0][0], lin(p[0][1]) + (1,) if isinstance(lin(p[0][1]), tuple) else (*lin(p[0][1])[:3], 1); q.color_ramp.elements[1].position, q.color_ramp.elements[1].color = p[-1][0], (*lin(p[-1][1])[:3], 1)
        for a, c in p[1:-1]: e = q.color_ramp.elements.new(a); e.color = (*lin(c)[:3], 1)
        l.new(s, q.inputs[0]); return q.outputs[0]
    sol = rampe(br(5.5, 12, .58), (.0, "#04142c"), (.50, "#0a2c50"), (.525, "#1a5a72"), (.54, "#6a6a40"), (.60, "#3c5230"), (.70, "#9a7a4e")); nu = rampe(br(9, 14, .64, 1.1), (.0, "#000000"), (.50, "#000000"), (.68, "#ffffff"))
    x = n.new("ShaderNodeMix"); x.data_type = "RGBA"; l.new(nu, x.inputs[0]); l.new(sol, x.inputs[6]); x.inputs[7].default_value = (.9, .93, .97, 1); l.new(x.outputs[2], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .75
    f = n.new("ShaderNodeLayerWeight"); f.inputs[0].default_value = .22; p = n.new("ShaderNodeMath"); p.operation = "POWER"; p.inputs[1].default_value = 3.; l.new(f.outputs["Facing"], p.inputs[0]); g = n.new("ShaderNodeMath"); g.operation = "MULTIPLY"; g.inputs[1].default_value = 1.6; l.new(p.outputs[0], g.inputs[0]); b.inputs["Emission Color"].default_value = (.18, .42, 1., 1); l.new(g.outputs[0], b.inputs["Emission Strength"])
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=seg * 2, ring_count=seg); o = bpy.context.object; bpy.ops.object.shade_smooth(); o.data.materials.append(m); return o


def etages():
    """Le corps central seul, puis un propulseur : ils se séparent en vol."""
    b = uni("#d6d9dc", .35, .1, bosse=.002, ech=1); n = uni("#1c1f24", .5); o = uni("#c4552a", .45); m = metal("#8c8f94", .35, .5)
    O = [revol([(1.9, 3), (1.9, 26), (1.9, 26.05)], b), revol([(1.92, 26), (1.92, 27.4)], n), revol([(1.9, 27.4), (1.9, 38)], b), revol([(1.92, 38), (1.92, 38.9)], o), revol([(1.9, 38.9), (2.3, 40), (2.3, 45), (2.1, 47.2), (1.5, 49.6), (.7, 51.4), (.02, 52.2)], b), revol([(.02, 3), (1.9, 3.02)], n)] + [revol([(.3, 3), (.4, 1.9), (.62, .5)], m, 1.05 * math.cos(i * 1.2566) * (i > 0), 1.05 * math.sin(i * 1.2566) * (i > 0)) for i in range(5)]
    c = groupe(O); [bpy.data.objects.remove(q) for q in O]
    P = [revol([(.02, 2.6), (1.05, 2.62), (1.05, 17), (.9, 18.4), (.5, 20), (.03, 21)], b), revol([(1.07, 15.2), (1.07, 16.2)], o), revol([(.45, 2.7), (.62, 1.6), (.95, .2)], m), revol([(1.07, 5), (1.07, 5.6)], n)]; p = groupe(P); [bpy.data.objects.remove(q) for q in P]; return c, p


class A_(V5.B_):
    """Dernières secondes dans la cabine : tout tremble."""
    def __init__(s): super().__init__(); s.r = point((-.9, -.9, 2.3), "#ff3a22", 0, .25); s.h = point((.9, -1.2, 2.2), "#ffb070", 0, .3)
    def pose(s, t):
        super().pose(min(t * .5 + 2.2, 5.4)); A = s.A; z = adouci((t - 4.) / 1.6); j = .0035 * (.15 + z); regard(A, -.05 + .10 * z, .05, (.10 * (1 - z), 0.), cligne(t, (.7, 3.9)), parole(t, .8, 3.4)); [q.maj((0, 0, 0)) for q in A["poils"]]
        T = tete_monde(A); k = adouci(t / 6.5); s.r.data.energy = 60 * max(0, math.sin(t * math.pi * 2)) ** 4 * (1 - z * .4); s.h.data.energy = 70 * z * (1 + .2 * math.sin(t * 39)); viser((-.62 + .22 * k + j * math.sin(t * 61), -1.42 + .24 * k, 1.47 + j * math.sin(t * 83)), T + Vector((-.03 + j * math.sin(t * 47), 0, -.12 + j * math.sin(t * 71))), 38, T, 3.2)


class B_:
    """L'allumage, au ras du pas de tir."""
    def __init__(s):
        s.sc = scene(L_, H_, 10); ciel("#4a5478", .4); grille("terre", -300, 300, -80, 500, 4, 4, lambda x, y: -1.6, uni("#2c3024", .95, bosse=.05, ech=1.)); s.fu = copie(fusee(), 0, 0, .8); pas_de_tir(); viser((8, -28, 1.2), (0, 0, 4.2), 24); s.fl = [flammes(x, y, 0, 3, 14, i) for i, (x, y) in enumerate(((0, 0), (2.1, -2.1), (-2.1, -2.1), (2.1, 2.1)))]
        s.va = [(fumee(x, y, -2, l, h, "#e8d8c8", 1.0, i, .35, "#ff9a48", 3.4), x, y, l, h, i) for i, (x, y, l, h) in enumerate(((-11, -4, 30, 9), (12, -3, 32, 10), (-24, 2, 40, 14), (25, 3, 42, 15), (0, 9, 60, 17), (-6, -8, 22, 5), (9, -8, 24, 6)))]; s.l = point((0, -3, 1), "#ffb060", 0, 2.); s.l2 = point((-6, -16, 5), "#ffa050", 0, 4.); soleil((-.9, .55, -.18), "#ffb27c", 2.6)
    def pose(s, t):
        a = adouci((t - .7) / .7); z = 1.6 * max(0, t - 3.) ** 2.1; s.fu.location = (0, 0, .8 + z); s.fu.rotation_euler = (0, .003 * math.sin(t * 41) * a, 0)
        for i, f in enumerate(s.fl):
            f(-t * 2.6 - i, 3.2, 1.); L = (13 if i == 0 else 9) * max(.02, a) * (1 + .08 * math.sin(t * 37 + i)) * (.35 + .65 * min(1, z / 6 + .15)); x, y = ((0, 0), (2.1, -2.1), (-2.1, -2.1), (2.1, 2.1))[i]
            for q, o in enumerate(f.plans): o.hide_render = a < .02; o.scale = (3.4 if i == 0 else 2.2, L, 1); o.rotation_euler = (-math.pi / 2, 0, q * 1.571); o.location = (x, y, 1.6 + z - L / 2)
        s.l.location.z = 1.2 + z * .7; s.l.data.energy = 4.5e4 * a * (1 + .1 * math.sin(t * 33)); s.l2.data.energy = 4e4 * a
        for f, x, y, l, h, i in s.va: e = adouci((t - .9 - .10 * i) / 2.4); f(t * 2. + i, .10); o = f.objet; o.hide_render = e <= .01; o.scale = (l * (.2 + 1.1 * e), h * (.12 + 1.0 * e), 1); o.location.x = x * (.35 + 1.0 * e); o.location.z = -2 + h * (.12 + 1.0 * e) / 2
        j = .05 * a; k = adouci(t / 5); viser((9 - 2 * k + j * math.sin(t * 57), -24 - 9 * k, 1.2 + j * math.sin(t * 71)), (0, 0, 4.2 + 3.5 * k + z * .75), 24)
    def lumiere(s): return Vector((0, 0, s.fu.location.z + .5))
    def finir(s, x, z, t, i): P = s.ecran(None); a = adouci((t - .7) / .7); c = fond(z, None, (.13, .19, .40), (.95, .52, .38), None); x = F.poser_ciel(x, z, c); x = F.brume(x, np.minimum(z, 300), np.array((.55, .36, .28)) * (.6 + .7 * a), .0030, t, 50, .6, 4); x = F.rayons(x, P, .45 * a); x = F.neige(x, z, t, 260, (4., 3.), (2.6, 1.2, .35), 1.9, 9, 4, 40., 1 / 50, .012) if a > .5 else x; return F.finir(x * 1.05, i, (.95, .98, 1.10), (1.06, 1., .92))


class C_:
    """Au-dessus des nuages, les propulseurs s'écartent."""
    CIEL = []
    def __init__(s):
        s.sc = scene(L_, H_, 14); ciel("#0a1430", .10); s.te = terre(1500); s.te.location = (0, 520, -1560); s.te.rotation_euler = (.7, .3, 0); c, p = etages(); s.co = copie(c, 0, 0, 0); s.bo = [copie(p, 0, 0, 0) for _ in range(4)]; s.fl = flammes(0, 0, 0, 4, 20, 1); s.l = point((0, 0, 0), "#ffb878", 0, 1.5); soleil((.75, .55, -.28), "#fff0dc", 5.)
    def pose(s, t):
        from mathutils import Matrix
        u = max(0, t - 2.2); M = Matrix.Translation((-9 + 2.2 * t, 0, -2 + 1.1 * t)) @ Matrix.Rotation(math.radians(58), 4, "Y"); C0 = Matrix.Translation((0, 0, -26)); s.co.matrix_world = M @ C0; s.te.rotation_euler = (.7 - .006 * t, .3, 0)
        for i, o in enumerate(s.bo): a = i * math.pi / 2 + math.pi / 4; e = 1.1 * u ** 1.5; R = 2.95 + e; o.matrix_world = M @ C0 @ Matrix.Translation((R * math.cos(a), R * math.sin(a), -1.9 * u ** 1.55)) @ Matrix.Rotation(.16 * u, 4, Vector((-math.sin(a), math.cos(a), 0))) @ Matrix.Rotation(.3 * u * (i % 2 * 2 - 1), 4, "Z")
        L = 22 * (1 + .05 * math.sin(t * 31)) * (.55 + .45 * adouci((t - 2.9) / .6)) * (1 - .85 * math.exp(-((t - 2.45) / .3) ** 2)); s.fl(-t * 2.6, 2.6, 1.)
        for q, o in enumerate(s.fl.plans): o.matrix_world = M @ C0 @ Matrix.Translation((0, 0, .8 - L / 2)) @ Matrix.Rotation(q * 1.571, 4, "Z") @ Matrix.Rotation(-math.pi / 2, 4, "X") @ Matrix.Diagonal((4.6, L, 1, 1))
        s.f = M @ C0 @ Vector((0, 0, -1)); s.l.location = s.f; s.l.data.energy = 1.4e4; k = adouci(t / 7.5); viser((6 + 6 * k, -72 - 10 * k, 13 + 3 * k), (-1 + 4 * k, 0, 3.5 + 3 * k), 32)
    def lumiere(s): return s.f
    def finir(s, x, z, t, i):
        if not s.CIEL: s.CIEL.append(F.etoiles(H_, L_, 11, 1500, 2.4))
        e = s.CIEL[0]; x = F.poser_ciel(x, z, np.array((.003, .006, .018)) + (e if e.ndim == 3 else e[..., None]), 2400); return F.finir(F.rayons(x, s.ecran(None), .22) * 1.1, i, (.94, .98, 1.12), (1.04, 1., .95), 1.08, .35)


class D_:
    """La lanterne flotte devant le hublot ; sans pesanteur, la flamme est ronde."""
    CIEL = []
    def __init__(s):
        s.sc = scene(L_, H_, 26); ciel("#101828", .12); s.te = terre(560); s.te.location = (150, 980, -330); s.te.rotation_euler = (1.1, .5, .4); pa = uni("#5d636b", .55, .2, bosse=.002, ech=6); no = metal("#23262b", .45); ac = metal("#8a9097", .35, .4)
        # la paroi percée d'un hublot rond
        r, n = .62, 96; V = []; Fa = []
        for q in range(n): a = 2 * math.pi * q / n; c, d = math.cos(a), math.sin(a); k = 1 / max(abs(c) / 3.2, abs(d) / 1.7); V += [(r * c, 0, r * d), (k * c, 0, k * d), (r * 1.04 * c, .28, r * 1.04 * d)]
        for q in range(n): a, b = q * 3, (q + 1) % n * 3; Fa += [(a, b, b + 1, a + 1), (a, a + 2, b + 2, b)]
        me = bpy.data.meshes.new("paroi"); me.from_pydata(V, [], Fa); me.materials.append(pa); copie(me, 0, 1.1, 1.5); Q = [(.62, 1.1), (.64, 1.05), (.72, 1.05), (.75, 1.1)]; ma = bpy.data.meshes.new("anneau"); ma.from_pydata([(q * math.cos(2 * math.pi * i / n), y, q * math.sin(2 * math.pi * i / n)) for q, y in Q for i in range(n)], [], [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(3) for i in range(n)]); ma.materials.append(ac); copie(ma, 0, 0, 1.5)
        for q in range(12): a = 2 * math.pi * q / 12 + .13; b = revol([(.0, .03), (.018, .028), (.02, 0)], no, n=10); b.rotation_euler = (math.pi / 2, 0, 0); b.location = (.685 * math.cos(a), 1.052, 1.5 + .685 * math.sin(a))
        rg = random.Random(4); [boite(x, 1.06, z, .5, .05, .34, no, biseau=.02) for x, z in ((-1.35, 1.9), (-1.35, 1.35), (1.35, 1.75), (1.4, 1.15))]
        for i in range(26): x = rg.choice((-1, 1)) * rg.uniform(1.15, 1.55); boite(x, 1.03, rg.choice((1.42, 1.5, 1.58, 1.84, 1.97, 2.08)), rg.choice((.02, .04, .09)), .02, .018, uni(rg.choice(("#ff8a3c", "#57d0ff", "#7dff9a", "#ffe08a")), .4, 0, rg.uniform(1.5, 5)), biseau=0)
        s.lan = groupe([revol([(.0, 0), (.055, 0), (.06, .012), (.05, .02)], ac), revol([(.05, .15), (.06, .158), (.02, .20)], ac)] + [tube([(.05 * math.cos(a), .05 * math.sin(a), .01), (.05 * math.cos(a), .05 * math.sin(a), .16)], [.004, .004], ac) for a in (.4, 1.97, 3.54, 5.11)] + [tube([(-.055, 0, .265), (.055, 0, .265)], [.0095, .0095], cuir("#2a1a10", "#4a3020")), tube([(-.045, 0, .165), (-.060, 0, .21), (-.060, 0, .262), (-.05, 0, .265)], [.0028] * 4, ac), tube([(.045, 0, .165), (.060, 0, .21), (.060, 0, .262), (.05, 0, .265)], [.0028] * 4, ac)])
        [bpy.data.objects.remove(o) for o in [o for o in bpy.data.objects if o.name.startswith(("revol", "tube")) and o.parent is None and o.location.length < .001]]; s.la = copie(s.lan, 0, 0, 1.4); s.g = []
        for r_, c, f in ((.022, "#ffb050", 16.), (.011, "#fff0c0", 34.)): bpy.ops.mesh.primitive_uv_sphere_add(radius=r_, segments=32, ring_count=16); o = bpy.context.object; bpy.ops.object.shade_smooth(); o.data.materials.append(uni(c, .4, 0, f)); s.g.append(o)
        s.l = point((0, 0, 1.4), "#ff9a48", 5, .02); lampe((1.2, -.6, 2.3), "#8fb4ff", 6, .8, (0, .4, 1.5)); soleil((-.6, .75, -.35), "#fff4e4", 4.)
    def pose(s, t):
        from mathutils import Euler
        p = Vector((-.20 + .022 * t, .25, 1.36 + .016 * t)); e = Euler((.34 * math.sin(t * .33 + .4), .30 * math.sin(t * .27), .3 + .11 * t)); s.la.location = p; s.la.rotation_euler = e; f = p + e.to_matrix() @ Vector((0, 0, .085)); w = 1 + .05 * math.sin(t * 3.1) + .03 * math.sin(t * 7.3)
        for o in s.g: o.location = f; o.scale = (w, w, w)
        s.l.location = f; s.l.data.energy = 3.2 * w; s.te.rotation_euler = (1.1, .5, .4 + .010 * t); k = adouci(t / 10); viser((-.10 + .10 * k, -1.45 + .42 * k, 1.47), (-.02, .3, 1.47), 34, tuple(p), 4.)
    def finir(s, x, z, t, i):
        if not s.CIEL: s.CIEL.append(F.etoiles(H_, L_, 21, 700, 2.2))
        e = s.CIEL[0]; x = F.poser_ciel(x, z, np.array((.002, .004, .012)) + (e if e.ndim == 3 else e[..., None]), 2400); x = F.neige(x, z, t, 70, (.02, .012), (.7, .6, .5), 2.4, 4, .6, 2.5, 1 / 90, .0009); return F.finir(x * 1.3, i, (.94, .98, 1.10), (1.06, 1., .93), 1.06)


PLANS = {"A": A_, "B": B_, "C": C_, "D": D_}; ORDRE = "ABCD"; ACTE, TITRE = "FIN DE LA CAMPAGNE", "LA FLAMME CONTINUE"
VOIX = [("A", .8, ["Tout le monde est à bord ?", .3, "Alors, allumage."], 4, .95, "Commandante Ama", "Tout le monde est à bord ? Alors, allumage."),
        ("D", 1.4, ["Ici, il n'y a pas de vent.", .4, "Elle ne s'éteindra plus jamais."], 4, .92, "Commandante Ama", "Ici, il n'y a pas de vent. Elle ne s'éteindra plus jamais.")]


def ambiance(s):
    d = s.debut; T = s.total; s.moteur([(0, .2), (4, .3), (d["B"], .35), (d["B"] + .2, 0), (T, 0)], 48, .4); s.feu([(0, .4), (d["B"], .3), (d["B"] + .1, 0), (T, 0)], .45); [s.bip(.5 + i, .2, 880) for i in range(6)]; s.bip(d["B"] + .3, .24, 1320, .4)
    q = [(0, 0), (4, .05), (d["B"], .3), (d["B"] + .7, .4), (d["B"] + 1.2, 1.15), (d["C"] - .1, 1.2), (d["C"] + .2, .5), (d["C"] + 2.2, .45), (d["C"] + 2.5, .08), (d["C"] + 3., .4), (d["D"] - .5, .25), (d["D"] + .2, 0), (T, 0)]; s.grondement(q, .9, 28, 190); s.grondement(q, .32, 300, 2400); s.explosion(d["B"] + .8, .7); [s.sourd(d["C"] + 2.25 + i * .06, .8, 70, 7.) for i in range(4)]
    s.moteur([(0, 0), (d["D"], 0), (d["D"] + 1, .10), (T - 1, .08), (T, 0)], 70, .3); s.feu([(0, 0), (d["D"], 0), (d["D"] + .5, .12), (T, 0)], .3); s.musique("age_9.ogg", [(0, .3), (d["B"], .35), (d["B"] + 1, .3), (d["C"], .6), (d["C"] + 1, 1.), (d["D"], .9), (d["D"] + 1., .5), (d["D"] + 5.4, .6), (d["D"] + 6.5, 1.), (T - 1.4, .8), (T, 0)])
