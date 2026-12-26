"""Personnages réalistes pour les films de la campagne.

Corps : maillage et morphologies MakeHuman (CC0), via l'extension MPFB (https://github.com/makehumancommunity/mpfb2),
à cloner dans $MPFB. Peau, yeux, vêtements et fourrures sont fabriqués ici. Unités : mètres, l'acteur regarde vers -y.
"""
import json, math, os, random, sys
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector, Euler, Quaternion

MPFB = os.environ.get("MPFB", "/tmp/mh/mpfb2")
sys.path.insert(0, os.path.join(MPFB, "src"))
bpy.utils.extension_path_user = lambda p, path="", create=False: (os.makedirs("/tmp/mpfb_user/" + path, exist_ok=True), "/tmp/mpfb_user/" + path)[1]
import mpfb
mpfb.get_preference = lambda n: "MPFB" if n == "mpfb_shelf_label" else ("" if "data" in n or "root" in n else False)
_pret = False


def preparer():
    global _pret, HumanService, TargetService
    if not _pret:
        so = os.dup(1); nul = os.open(os.devnull, os.O_WRONLY); os.dup2(nul, 1)
        mpfb.register()
        from mpfb.services.humanservice import HumanService as H
        from mpfb.services.targetservice import TargetService as T
        HumanService, TargetService = H, T; os.dup2(so, 1); _pret = True


def lin(h):
    v = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]; return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in v)


# ------------------------------------------------------------------ matières

class N:
    """Écriture courte des nœuds."""
    def __init__(s, nom):
        s.m = bpy.data.materials.new(nom); s.m.use_nodes = True; s.t = s.m.node_tree; s.t.nodes.clear(); s.out = s.n("OutputMaterial")
    def n(s, type_, **k):
        x = s.t.nodes.new("ShaderNode" + type_)
        for a, v in k.items():
            if a.startswith("i_"): x.inputs[a[2:].replace("_", " ")].default_value = v
            else: setattr(x, a, v)
        return x
    def l(s, a, b): s.t.links.new(a, b)
    def bruit(s, ech, detail=4, vec=None, dist=0.):
        x = s.n("TexNoise"); x.inputs["Scale"].default_value = ech; x.inputs["Detail"].default_value = detail; x.inputs["Distortion"].default_value = dist
        if vec is not None: s.l(vec, x.inputs["Vector"])
        return x.outputs[0]
    def rampe(s, e, *pts):
        r = s.n("ValToRGB"); s.l(e, r.inputs[0]); el = r.color_ramp.elements
        while len(el) < len(pts): el.new(.5)
        for q, (p, c) in zip(el, pts): q.position = p; q.color = (*c, 1) if len(c) == 3 else c
        return r.outputs[0]
    def maths(s, op, a, b=None):
        x = s.n("Math", operation=op)
        for i, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, (int, float)): x.inputs[i].default_value = v
            else: s.l(v, x.inputs[i])
        return x.outputs[0]
    def melange(s, fac, a, b, mode="MIX"):
        x = s.n("Mix", data_type="RGBA", blend_type=mode); cs = [i for i in x.inputs if i.type == "RGBA"]
        if isinstance(fac, (int, float)): x.inputs[0].default_value = fac
        else: s.l(fac, x.inputs[0])
        for i, v in zip(cs, (a, b)):
            if isinstance(v, tuple): i.default_value = (*v, 1)
            else: s.l(v, i)
        return [o for o in x.outputs if o.type == "RGBA"][0]
    def relief(s, h, force, dist, suite=None):
        b = s.n("Bump"); b.inputs["Strength"].default_value = force; b.inputs["Distance"].default_value = dist; s.l(h, b.inputs["Height"])
        if suite is not None: s.l(suite, b.inputs["Normal"])
        return b.outputs[0]


def peau(teint="#b98a6b", age=0., salete=.3):
    """Peau : translucide, tachetée, ridée avec l'âge, un peu sale."""
    k = N("peau"); co = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); t = lin(teint)
    f = lambda q, r=1., g=1., b=1.: (min(1, t[0] * q * r), min(1, t[1] * q * g), min(1, t[2] * q * b))
    c = k.rampe(k.bruit(14, 6, co), (.3, f(.72, 1.05, .9, .85)), (.55, f(1.0)), (.75, f(1.18)))
    c = k.melange(k.rampe(k.bruit(38, 5, co), (.5, (0, 0, 0)), (.72, (.5, .5, .5))), c, f(.95, 1.12, .78, .74))   # rougeurs
    c = k.melange(k.rampe(k.bruit(190, 2, co), (.66, (0, 0, 0)), (.74, (.55 * age + .1,) * 3)), c, f(.42, 1, .85, .7))  # taches
    a = k.n("Attribute", attribute_name="rouge"); c = k.melange(k.maths("MULTIPLY", a.outputs["Fac"], .55), c, f(.85, 1.2, .62, .6))
    a = k.n("Attribute", attribute_name="levres"); c = k.melange(k.maths("MULTIPLY", a.outputs["Fac"], .7), c, f(.72, 1.25, .62, .62))
    c = k.melange(k.rampe(k.bruit(5, 8, co, .6), (.48, (0, 0, 0)), (.75, (salete,) * 3)), c, lin("#3a2a1e"))
    k.l(c, p.inputs["Base Color"]); p.inputs["Subsurface Weight"].default_value = .22; p.inputs["Subsurface Radius"].default_value = (1., .35, .18); p.inputs["Subsurface Scale"].default_value = .012
    k.l(k.rampe(k.bruit(60, 3, co), (.3, (.38,) * 3), (.7, (.62,) * 3)), p.inputs["Roughness"]); p.inputs["Specular IOR Level"].default_value = .45
    v = k.n("TexVoronoi", feature="DISTANCE_TO_EDGE"); v.inputs["Scale"].default_value = 950; k.l(co, v.inputs["Vector"])
    b = k.relief(v.outputs[0], .25, .0004)
    mp = k.n("Mapping"); mp.inputs["Scale"].default_value = (38, 38, 78); k.l(co, mp.inputs["Vector"])   # rides horizontales
    b = k.relief(k.bruit(1.0, 7, mp.outputs[0], 1.6), .2 + .65 * age, .0008 + .0034 * age, b)
    mp = k.n("Mapping"); mp.inputs["Scale"].default_value = (150, 60, 45); k.l(co, mp.inputs["Vector"])
    b = k.relief(k.bruit(1.0, 5, mp.outputs[0], 1.2), .2 + .3 * age, .0006 + .001 * age, b); k.l(b, p.inputs["Normal"]); return k.m


def oeil(iris="#5b3a1c"):
    k = N("oeil"); co = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0])
    s = k.n("SeparateXYZ"); k.l(co, s.inputs[0]); r = k.maths("SQRT", k.maths("ADD", k.maths("POWER", s.outputs[0], 2.), k.maths("POWER", s.outputs[2], 2.)))
    devant = k.maths("LESS_THAN", s.outputs[1], 0.)
    i = lin(iris); g = k.n("TexGradient", gradient_type="RADIAL")
    fibre = k.bruit(16, 3, co, 2.)
    ci = k.melange(k.rampe(r, (.18, (0, 0, 0)), (.4, (1, 1, 1))), tuple(min(1, x * 2.3) for x in i), i); ci = k.melange(.5, ci, k.rampe(fibre, (.3, (.35,) * 3), (.7, (1.5,) * 3)), "MULTIPLY")
    blanc = k.melange(k.rampe(k.bruit(9, 6, co, 1.), (.52, (0, 0, 0)), (.75, (.4,) * 3)), lin("#d9cfc2"), lin("#b06a58"))
    c = k.melange(k.maths("MULTIPLY", k.rampe(r, (.40, (1, 1, 1)), (.45, (0, 0, 0))), devant), blanc, ci); c = k.melange(k.maths("MULTIPLY", k.rampe(r, (.16, (1, 1, 1)), (.19, (0, 0, 0))), devant), c, (.004, .003, .003))
    k.l(c, p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .22; p.inputs["Coat Weight"].default_value = 1.; p.inputs["Coat Roughness"].default_value = .02; return k.m


def cuir(c="#5a3d28", clair="#8a6547", ech=1.):
    k = N("cuir"); co = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0])
    k.l(k.melange(.35, k.rampe(k.bruit(7 * ech, 8, co, .8), (.3, lin(c)), (.7, lin(clair))), k.rampe(k.bruit(60, 4, co), (.35, (.3,) * 3), (.7, (1.2,) * 3)), "MULTIPLY"), p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .78
    k.l(k.relief(k.bruit(140, 5, co), .5, .002, k.relief(k.bruit(11 * ech, 6, co, 1.4), .8, .018)), p.inputs["Normal"]); return k.m


def poil(c, clair=None, rug=.45):
    """Poils et cheveux : chaque brin a sa nuance, la pointe est plus claire."""
    k = N("poil"); p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); h = k.n("HairInfo"); a = lin(c); b = lin(clair or c)
    x = k.rampe(h.outputs["Random"], (0., tuple(v * .5 for v in a)), (.55, a), (1., b)); x = k.melange(k.maths("MULTIPLY", h.outputs["Intercept"], .6), x, b)
    k.l(x, p.inputs["Base Color"]); p.inputs["Roughness"].default_value = rug; p.inputs["Specular IOR Level"].default_value = .25; return k.m


# ------------------------------------------------------------------ corps

def _groupe(o, *noms):
    ids = {o.vertex_groups[n].index for n in noms if n in o.vertex_groups}
    return {v.index for v in o.data.vertices if any(g.group in ids and g.weight > .01 for g in v.groups)}


def _extraire(src, garder, nom, rig, ecart=0.):
    o = src.copy(); o.data = src.data.copy(); o.name = nom; bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in garder], context="VERTS")
    if ecart:
        bm.normal_update()
        for v in bm.verts: v.co += v.normal * ecart
    bm.to_mesh(o.data); bm.free(); o.modifiers.clear()
    for p in o.data.polygons: p.use_smooth = True
    if rig: o.parent = rig; m = o.modifiers.new("rig", "ARMATURE"); m.object = rig
    return o


def acteur(sexe=.0, age=.5, race=(.2, .7, .1), muscle=.5, poids=.5, taille=.5, visage=(), teint="#b98a6b", iris="#5b3a1c", rides=0., rig="cmu_mb", graine=1):
    """sexe 0 femme, 1 homme ; age 0,5 = 25 ans, 1 = très vieux. visage : [(cible, dose)]."""
    preparer(); so = os.dup(1); nul = os.open(os.devnull, os.O_WRONLY); os.dup2(nul, 1)
    d = TargetService.get_default_macro_info_dict(); d.update(gender=sexe, age=age, muscle=muscle, weight=poids, height=taille, race=dict(zip(("asian", "caucasian", "african"), race)))
    h = HumanService.create_human(macro_detail_dict=d); racine = os.path.join(MPFB, "src/mpfb/data/targets")
    for c, dose in visage:
        for q in ((c.replace("*", "l"), c.replace("*", "r")) if "*" in c else (c.replace("|", "left"), c.replace("|", "right")) if "|" in c else (c,)): TargetService.load_target(h, os.path.join(racine, q + ".target.gz"), weight=dose)
    cles = ("expression/units/caucasian/eye-left-closure", "expression/units/caucasian/eye-right-closure", "expression/units/caucasian/mouth-open", "expression/units/caucasian/mouth-corner-puller", "expression/units/caucasian/mouth-eversion", "expression/units/caucasian/eyebrows-left-inner-up", "expression/units/caucasian/eyebrows-right-inner-up")
    base = np.zeros((len(h.data.vertices), 3), np.float32); dg = bpy.context.evaluated_depsgraph_get()
    for m in list(h.modifiers): h.modifiers.remove(m)
    h.data.vertices.update() if False else None
    s = h.shape_key_add(name="mix", from_mix=True); s.data.foreach_get("co", base.ravel()); h.shape_key_clear(); h.data.vertices.foreach_set("co", base.ravel()); h.data.update()
    r = HumanService.add_builtin_rig(h, rig)
    corps = _extraire(h, _groupe(h, "body"), "corps", r); lev = _groupe(corps, "lips"); n = len(corps.data.vertices); P = np.array([v.co for v in corps.data.vertices])
    a = corps.data.attributes.new("levres", "FLOAT", "POINT"); a.data.foreach_set("value", [1. if i in lev else 0. for i in range(n)])
    c = lambda g: np.array([h.data.vertices[i].co for i in _groupe(h, g)]).mean(0)
    yg, yd, bo = c("helper-l-eye"), c("helper-r-eye"), P[list(lev)].mean(0); nez = (yg + yd) / 2 * .45 + bo * .55 + np.array((0, -.02, 0)); mil = (yg + yd) / 2
    rouge = np.exp(-((P - nez) ** 2).sum(1) / .018 ** 2)
    for y in (yg, yd): j = y * .5 + bo * .5 + (y - mil) * .75; rouge += .8 * np.exp(-((P - j) ** 2).sum(1) / .024 ** 2)
    a = corps.data.attributes.new("rouge", "FLOAT", "POINT"); a.data.foreach_set("value", np.clip(rouge, 0, 1).astype(np.float32))
    corps.data.materials.clear(); corps.data.materials.append(peau(teint, rides)); sd = corps.modifiers.new("lisse", "SUBSURF"); sd.levels = sd.render_levels = 1
    # Expressions : gardées en clés de forme sur le corps
    corps.shape_key_add(name="Basis")
    ancien = np.array(sorted(_groupe(h, "body"))); ordre = {v: i for i, v in enumerate(ancien)}
    import gzip
    for q in cles:
        sk = corps.shape_key_add(name=q.split("/")[-1]); sk.value = 0
        for l in gzip.open(os.path.join(racine, q + ".target.gz"), "rt"):
            l = l.split()
            if len(l) == 4 and l[0] != "#" and int(l[0]) in ordre: i = ordre[int(l[0])]; sk.data[i].co = corps.data.vertices[i].co + Vector((float(l[1]), -float(l[3]), float(l[2]))) * .1
    yeux = []
    for y, g in ((yg, "helper-l-eye"), (yd, "helper-r-eye")):
        q = np.array([h.data.vertices[i].co for i in _groupe(h, g)]); ray = (q.max(0) - q.min(0)).max() / 2 * .98
        bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=32, radius=1); o = bpy.context.object; o.scale = (ray,) * 3; o.location = y; o.data.materials.append(oeil(iris))
        for p in o.data.polygons: p.use_smooth = True
        # la cornée bombe un peu
        for v in o.data.vertices:
            d_ = math.hypot(v.co.x, v.co.z)
            if v.co.y < 0 and d_ < .5: v.co.y -= .09 * (1 - (d_ / .5) ** 2)
        o.parent = r; o.parent_type = "BONE"; o.parent_bone = "Head"; bpy.context.view_layer.update(); b = r.data.bones["Head"]; o.matrix_parent_inverse = (r.matrix_world @ b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted(); yeux.append(o)
    os.dup2(so, 1); h.hide_render = True; h.hide_viewport = True
    return {"rig": r, "source": h, "corps": corps, "yeux": yeux, "tete": mil, "bouche": bo, "rng": np.random.default_rng(graine), "poils": []}


def vetement(A, groupes, garder=lambda p: True, ecart=.01, mat=None, epais=.006, nom="habit", plis=0.):
    h = A["source"]; g = _groupe(h, *groupes); o = _extraire(h, {i for i in g if garder(h.data.vertices[i].co)}, nom, A["rig"], ecart); o.hide_render = False; o.hide_viewport = False
    if plis:
        from mathutils import noise
        for v in o.data.vertices: v.co += v.normal * plis * noise.noise(v.co * 9)
    sd = o.modifiers.new("lisse", "SUBSURF"); sd.levels = sd.render_levels = 1
    if epais: so = o.modifiers.new("epaisseur", "SOLIDIFY"); so.thickness = epais; so.offset = 1
    o.data.materials.clear(); o.data.materials.append(mat or cuir()); return o


# ------------------------------------------------------------------ poils

class Poils:
    """Des milliers de brins plantés sur un maillage, replantés à chaque image sur sa forme du moment."""
    def __init__(s, support, nb, long_, mat, rng, poids=None, couche=(0, 0, -1), couchage=.6, boucle=.25, ray=.0004, segs=4, decal=0., meches=0, tombe=0.):
        s.o = support; s.segs = segs; s.ray = ray; s.decal = decal; s.tombe = tombe
        P, F, C, _ = s._forme()
        aire = np.linalg.norm(np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), axis=1); w = aire * (poids(C) if poids else 1); w = w / w.sum()
        s.f = rng.choice(len(F), nb, p=w); u, v = rng.random(nb), rng.random(nb); q = u + v > 1; u[q], v[q] = 1 - u[q], 1 - v[q]; s.b = np.stack([1 - u - v, u, v], 1)
        s.l = long_ * rng.uniform(.55, 1.15, nb); s.al = rng.normal(0, 1, (nb, 3)); s.couche = np.array(couche, float); s.k = couchage; s.boucle = boucle; s.ph = rng.uniform(0, 6.28, nb)
        if meches:  # les pointes se rassemblent en touffes
            cible = rng.integers(0, nb, meches); R = s._racines(); 
            from scipy.spatial import cKDTree
            s.touffe = cible[cKDTree(R[0][cible]).query(R[0])[1]]
        else: s.touffe = None
        hc = bpy.data.hair_curves.new("poils"); hc.add_curves([segs + 1] * nb); s.obj = bpy.data.objects.new("poils", hc); bpy.context.scene.collection.objects.link(s.obj); hc.materials.append(mat)
        r = np.tile(ray * np.linspace(1, .15, segs + 1), nb).astype(np.float32); a = hc.attributes.get("radius") or hc.attributes.new("radius", "FLOAT", "POINT"); a.data.foreach_set("value", r); s.maj()
    def _forme(s):
        dg = bpy.context.evaluated_depsgraph_get(); e = s.o.evaluated_get(dg); m = e.to_mesh(); m.calc_loop_triangles(); n = len(m.vertices); P = np.empty(n * 3, np.float32); m.vertices.foreach_get("co", P); P = P.reshape(-1, 3)
        F = np.empty(len(m.loop_triangles) * 3, np.int32); m.loop_triangles.foreach_get("vertices", F); F = F.reshape(-1, 3); No = np.empty(n * 3, np.float32); m.vertices.foreach_get("normal", No); No = No.reshape(-1, 3)
        M = np.array(e.matrix_world); P = P @ M[:3, :3].T + M[:3, 3]; No = No @ M[:3, :3].T; No /= np.linalg.norm(No, axis=1, keepdims=True) + 1e-9; e.to_mesh_clear(); return P, F, P[F].mean(1), No
    def _racines(s):
        P, F, _, No = s._forme(); t = F[s.f]; return (P[t] * s.b[:, :, None]).sum(1), (No[t] * s.b[:, :, None]).sum(1)
    def maj(s, vent=(0, 0, 0)):
        R, n = s._racines(); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9; d = n * (1 - s.k) + (s.couche + np.array(vent)) * s.k; d -= n * np.minimum(0, (d * n).sum(1, keepdims=True) - .12); d += s.al * .16; d /= np.linalg.norm(d, axis=1, keepdims=True)
        lat = np.cross(d, n); T = np.linspace(0, 1, s.segs + 1); pts = np.empty((len(R), s.segs + 1, 3), np.float32)
        for i, t in enumerate(T): pts[:, i] = R + n * s.decal + (n * (t - t * t * .75) * .55 + d * t * (.45 + .55 * t)) * s.l[:, None] + lat * (s.boucle * np.sin(s.ph + t * 5) * t * s.l * .35)[:, None]
        if s.tombe:  # cheveux longs : un peu de volume à la racine, puis ils pendent
            v = np.array(vent) * .35; av = np.clip(.02 - R[:, 1:2] + R[:, 1].mean(), 0, .12) / .12
            for i, t in enumerate(T): pts[:, i] = R + n * (s.tombe * (1 - math.exp(-7 * t))) + (s.couche * np.array((1, 1, 0)) * (.10 + .16 * av) * (t - .55 * t * t) + np.array((0, 0, -1.)) * t ** 1.45 * .93 + v * t * t) * s.l[:, None] + lat * (s.boucle * np.sin(s.ph + t * 7) * t * .018)[:, None] + s.al * .004 * t
        if s.touffe is not None:
            for i, t in enumerate(T): pts[:, i] += (pts[s.touffe, i] - pts[:, i]) * (t ** 1.4 * .75)
        s.obj.data.attributes["position"].data.foreach_set("vector", pts.ravel()); s.obj.data.update_tag()


# ------------------------------------------------------------------ poses et mouvements

def _dir(rig, os_): b = rig.data.bones[os_]; return (b.tail_local - b.head_local).normalized()


def _poser(rig, os_, M):
    """Oriente un os : M, rotation voulue dans le repère du squelette (3x3)."""
    p = rig.pose.bones[os_]; p.rotation_mode = "QUATERNION"; b = p.bone; loc = p.matrix.translation.copy(); p.matrix = Matrix.LocRotScale(loc, M.to_quaternion(), None); bpy.context.view_layer.update()


def tourner(A, os_, axe, angle):
    """Ajoute une rotation (repère de l'acteur : x sa gauche, -y devant, z haut)."""
    r = A["rig"]; p = r.pose.bones[os_]; _poser(r, os_, Matrix.Rotation(angle, 3, Vector(axe)) @ p.matrix.to_3x3())


def pointer(A, os_, d):
    r = A["rig"]; p = r.pose.bones[os_]; a = (p.tail - p.head).normalized(); _poser(r, os_, a.rotation_difference(Vector(d)).to_matrix() @ p.matrix.to_3x3())


def membre(A, haut, bas, cible, coude):
    """Deux os vers un point (repère de l'acteur) ; coude : direction où plie l'articulation."""
    r = A["rig"]; p, q = r.pose.bones[haut], r.pose.bones[bas]; o = p.head.copy(); la, lb = p.length, q.length; d = Vector(cible) - o; n = min(d.length, (la + lb) * .995); d.normalize()
    ca = max(-1, min(1, (la * la + n * n - lb * lb) / (2 * la * n))); c = Vector(coude); c = (c - d * c.dot(d)).normalized(); pointer(A, haut, d * ca + c * math.sqrt(1 - ca * ca)); pointer(A, bas, (o + d * n - r.pose.bones[bas].head).normalized())


def zero(A):
    for p in A["rig"].pose.bones: p.rotation_mode = "QUATERNION"; p.rotation_quaternion = (1, 0, 0, 0); p.location = (0, 0, 0)
    bpy.context.view_layer.update()


class Capture:
    """Mouvement CMU (BVH, libre) reporté sur nos squelettes."""
    def __init__(s, f, debut=1, fin=None, pas=1):
        import addon_utils; addon_utils.enable("io_anim_bvh"); so = os.dup(1); nul = os.open(os.devnull, os.O_WRONLY); os.dup2(nul, 1)
        bpy.ops.import_anim.bvh(filepath=f, global_scale=1., rotate_mode="NATIVE", axis_forward="-Z", axis_up="Y"); os.dup2(so, 1); r = bpy.context.object; sc = bpy.context.scene; n = int(r.animation_data.action.frame_range[1]); fin = fin or n; Mw = r.matrix_world.to_3x3().normalized()
        s.repos = {b.name: (Mw @ (b.tail_local - b.head_local)).normalized() for b in r.data.bones}; R0 = {b.name: Mw @ b.matrix_local.to_3x3() for b in r.data.bones}; s.im = []
        for i in range(debut, fin, pas): sc.frame_set(i); s.im.append(({p.name: ((Mw @ p.matrix.to_3x3()) @ R0[p.name].inverted()).to_quaternion() for p in r.pose.bones}, r.matrix_world @ r.pose.bones["Hips"].head))
        s.h = s.im[0][1].z; bpy.data.objects.remove(r)
    def boucler(s, mini, maxi):
        """Garde un cycle de marche entier, raccordé sans à-coup."""
        noms = [n for n in s.im[0][0] if "Leg" in n or "Arm" in n or "Foot" in n]; ec = lambda a, b: sum(1 - abs(s.im[a][0][n].dot(s.im[b][0][n])) for n in noms)
        d, l = min(((d, l) for l in range(mini, maxi) for d in range(len(s.im) - l - 1)), key=lambda x: ec(x[0], x[0] + x[1])); im = s.im[d:d + l + 1]; f = max(2, l // 4)
        for k in range(f):  # la fin rejoint le début
            w = (k + 1) / (f + 1); q, p = im[l - f + k]; q0 = s.im[max(0, d - f + k)][0]; im[l - f + k] = ({n: v.slerp(q0[n], w) for n, v in q.items()}, p)
        s.pas = im[l][1] - im[0][1]; s.im = im[:l]; return s
    def poser(s, A, i, bras=True):
        """i : image (à virgule) ; renvoie le déplacement du bassin, en mètres, à notre échelle."""
        a = int(i) % len(s.im); b = (a + 1) % len(s.im); k = i - int(i); rig = A["rig"]; q0, p0 = s.im[a]; q1, p1 = s.im[b]
        for p in rig.pose.bones:
            n = p.name
            if n not in q0 or (not bras and ("Arm" in n or "Hand" in n)): continue
            R = p.bone.matrix_local.to_3x3(); d = (p.bone.tail_local - p.bone.head_local).normalized(); pre = d.rotation_difference(s.repos[n]).to_matrix() if any(x in n for x in ("Arm", "Leg", "Hand")) else Matrix.Identity(3); _poser(rig, n, q0[n].slerp(q1[n], k).to_matrix() @ pre @ R)
        hb = rig.pose.bones["Hips"]; e = hb.bone.head_local.z / s.h; return p0.lerp(p1, k) * e, e


def scene(l=1280, h=544, ech=32):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; c = sc.cycles; c.device = "CPU"; c.samples = ech; c.use_denoising = True; c.use_adaptive_sampling = True; c.adaptive_threshold = .04
    c.max_bounces = 4; c.diffuse_bounces = 2; c.glossy_bounces = 2; c.transparent_max_bounces = 8; c.caustics_reflective = c.caustics_refractive = False; sc.render.use_persistent_data = True; sc.render.resolution_x, sc.render.resolution_y = l, h; sc.view_settings.view_transform = "AgX"
    w = bpy.data.worlds.new("m"); sc.world = w; w.use_nodes = True; ca = bpy.data.cameras.new("cam"); co = bpy.data.objects.new("cam", ca); sc.collection.objects.link(co); sc.camera = co; return sc


def ciel(coul, force):
    n = bpy.context.scene.world.node_tree.nodes; f = n.get("Background") or n.new("ShaderNodeBackground"); f.inputs[0].default_value = (*lin(coul), 1); f.inputs[1].default_value = force
    o = next((x for x in n if x.type == "OUTPUT_WORLD"), None) or n.new("ShaderNodeOutputWorld"); bpy.context.scene.world.node_tree.links.new(f.outputs[0], o.inputs[0])


def viser(pos, cible, focale=50, net=None, ouv=2.8):
    c = bpy.context.scene.camera; c.location = pos; c.rotation_euler = (Vector(cible) - Vector(pos)).to_track_quat("-Z", "Y").to_euler(); c.data.lens = focale; c.data.dof.use_dof = net is not None; c.data.clip_end = 2000
    if net is not None: c.data.dof.focus_distance = net if isinstance(net, (int, float)) else (Vector(net) - Vector(pos)).length; c.data.dof.aperture_fstop = ouv


def lampe(pos, coul, watts, taille=.5, vers=None):
    l = bpy.data.lights.new("l", "AREA"); l.energy = watts; l.color = lin(coul); l.size = taille; o = bpy.data.objects.new("l", l); o.visible_camera = False; bpy.context.scene.collection.objects.link(o); o.location = pos
    if vers is not None: o.rotation_euler = (Vector(vers) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    return o


def point(pos, coul, watts, ray=.05):
    l = bpy.data.lights.new("p", "POINT"); l.energy = watts; l.color = lin(coul); l.shadow_soft_size = ray; o = bpy.data.objects.new("p", l); o.visible_camera = False; bpy.context.scene.collection.objects.link(o); o.location = pos; return o


def image(f):
    """Rend une image OpenEXR : couleurs linéaires et profondeur."""
    sc = bpy.context.scene; bpy.context.view_layer.use_pass_z = True; r = sc.render
    try: r.image_settings.media_type = "MULTI_LAYER_IMAGE"
    except Exception: pass
    r.image_settings.file_format = "OPEN_EXR_MULTILAYER"; r.image_settings.color_depth = "16"; r.filepath = f; so = os.dup(1); nul = os.open(os.devnull, os.O_WRONLY); os.dup2(nul, 1); bpy.ops.render.render(write_still=True); os.dup2(so, 1)
