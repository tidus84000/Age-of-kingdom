"""Petite boîte à outils au-dessus de Blender (pip install bpy openexr numpy pillow).

Repère : on travaille en cases du jeu. x part vers le bas-droite de l'écran,
y vers le bas-gauche, z vers le haut. La caméra est celle du jeu (isométrie 2:1).
"""
import json, math, os, random
import bpy, bmesh
import numpy as np
import OpenEXR
from mathutils import Matrix, Vector
from PIL import Image

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..")
SPRITES = os.path.join(RACINE, "assets", "sprites")
S = 2                      # pixels d'image par pixel de jeu
CASE_PX = 96               # largeur d'une case à l'écran
Z_PX = CASE_PX / math.sqrt(2) * math.cos(math.radians(30))
TMP = "/tmp/rendu_%d.exr" % os.getpid()
_mats = {}


def V(x, y, z=0):
    return Vector((x, -y, z))


def neuf():
    """Scène vide, lumière et caméra du jeu."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 4
    sc.cycles.transparent_max_bounces = 6
    sc.render.use_persistent_data = True
    sc.render.film_transparent = True
    sc.render.resolution_percentage = 100
    try:
        sc.render.image_settings.media_type = "MULTI_LAYER_IMAGE"
    except Exception:
        pass
    sc.render.image_settings.file_format = "OPEN_EXR_MULTILAYER"
    sc.render.image_settings.color_depth = "16"
    vl = bpy.context.view_layer
    a = vl.aovs.add(); a.name = "equipe"; a.type = "VALUE"
    w = bpy.data.worlds.new("ciel"); sc.world = w
    w.use_nodes = True
    fond = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground")
    fond.inputs[0].default_value = (0.50, 0.68, 1.0, 1)
    fond.inputs[1].default_value = 0.72
    if not any(n.type == "OUTPUT_WORLD" for n in w.node_tree.nodes):
        o = w.node_tree.nodes.new("ShaderNodeOutputWorld"); w.node_tree.links.new(fond.outputs[0], o.inputs[0])
    so = bpy.data.lights.new("soleil", "SUN"); so.energy = 5.4; so.angle = 0.04; so.color = (1, 0.86, 0.64)
    o = bpy.data.objects.new("soleil", so); sc.collection.objects.link(o)
    # Soleil venant du haut-gauche de l'écran
    d = Vector((0.85, 0.22, -1.25)).normalized()
    o.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    c = bpy.data.cameras.new("cam"); c.type = "ORTHO"; c.clip_end = 200
    co = bpy.data.objects.new("cam", c); sc.collection.objects.link(co); sc.camera = co
    return sc


def ombre_sol(t=30):
    bpy.ops.mesh.primitive_plane_add(size=t)
    p = bpy.context.object; p.is_shadow_catcher = True; p.name = "sol"
    return p


def cadrer(w, h, ax, ay, scene=None):
    """Image de w x h pixels de jeu, l'origine tombant sur (ax, ay)."""
    sc = scene or bpy.context.scene
    sc.render.resolution_x = int(w * S); sc.render.resolution_y = int(h * S)
    cam = sc.camera
    u = math.sqrt(2) / CASE_PX   # unités par pixel
    cam.data.ortho_scale = max(w, h) * u
    f = Vector((-1 / math.sqrt(2) * math.cos(math.radians(30)), 1 / math.sqrt(2) * math.cos(math.radians(30)), -0.5))
    droite = Vector((1, 1, 0)).normalized()
    haut = droite.cross(f)
    centre = droite * ((w / 2 - ax) * u) + haut * ((ay - h / 2) * u)
    cam.location = centre - f * 40
    cam.rotation_euler = f.to_track_quat("-Z", "Y").to_euler()


def etalonner(c, sat=1.24):
    """Couleurs de fin d'après-midi : contrastes doux, hautes lumières dorées, ombres bleutées."""
    g = c.mean(-1, keepdims=True)
    c = np.clip(g + (c - g) * sat, 0, 1)
    c = c * .72 + (c * c * (3 - 2 * c)) * .28
    return np.clip(c + (g - .45) * np.array((.055, .018, -.05)) + (1 - g) ** 2 * np.array((-.012, .0, .018)), 0, 1)


def rendre():
    """-> (image RVBA sRVB 0..1, masque d'équipe 0..1)"""
    sc = bpy.context.scene
    sc.render.filepath = TMP
    bpy.ops.render.render(write_still=True)
    f = OpenEXR.File(TMP, separate_channels=True)
    ch = {k: v for p in f.parts for k, v in p.channels.items()}
    def canal(fin):
        for k in ch:
            if k.endswith(fin): return np.array(ch[k].pixels, dtype=np.float32)
        raise KeyError(fin + str(list(ch)))
    rgb = np.stack([canal("Combined." + c) for c in "RGB"], -1)
    a = np.clip(canal("Combined.A"), 0, 1)
    m = canal("equipe.X")
    rgb = rgb / np.maximum(a, 1e-4)[..., None]
    # Courbe douce : garde du détail dans les blancs
    rgb = np.clip(rgb * 0.92, 0, 8)
    rgb = rgb * (1 + rgb / 6.0) / (1 + rgb * 0.55)
    rgb = np.clip(rgb, 0, 1)
    srgb = np.where(rgb <= .0031308, rgb * 12.92, 1.055 * rgb ** (1 / 2.4) - .055)
    srgb = etalonner(srgb)
    return np.concatenate([srgb, a[..., None]], -1), np.clip(m, 0, 1)


def separer(im, m):
    """Couche neutre + couche d'équipe grise."""
    a = im[..., 3]
    gris = np.clip(im[..., :3].mean(-1) * 1.12, 0, 1)
    e = np.stack([gris] * 3 + [np.minimum(m, a)], -1)
    return im, (e if m.max() > .05 else None)


def ecrire(nom, im):
    Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(SPRITES, nom + ".png"))


def fiche(nom, valeurs):
    """Écrit les dimensions de l'image à côté ; assemblées ensuite dans data/sprites.json."""
    os.makedirs("/tmp/fiches", exist_ok=True)
    json.dump(valeurs, open(f"/tmp/fiches/{nom}.json", "w"))


# ------------------------------------------------------------------ matières

def hexa(h):
    v = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in v)


def mat(coul, rug=.85, var=.25, ech=9, relief=.25, metal=0, lueur=0, equipe=False, etire=None, motif=None, verre=False):
    """Matière avec variations naturelles. motif : None, 'brique', 'planche', 'bloc', 'tuile', 'tole', 'fenetres'."""
    cle = (coul, rug, var, ech, relief, metal, lueur, equipe, etire, motif, verre)
    if cle in _mats: return _mats[cle]
    m = bpy.data.materials.new("m%d" % len(_mats)); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    out = n.new("ShaderNodeOutputMaterial"); b = n.new("ShaderNodeBsdfPrincipled")
    l.new(b.outputs[0], out.inputs[0])
    c = hexa(coul) if isinstance(coul, str) else coul
    b.inputs["Roughness"].default_value = rug; b.inputs["Metallic"].default_value = metal
    co = n.new("ShaderNodeTexCoord"); mp = n.new("ShaderNodeMapping")
    l.new(co.outputs["Object"], mp.inputs[0])
    if etire: mp.inputs["Scale"].default_value = etire
    no = n.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = ech; no.inputs["Detail"].default_value = 5
    l.new(mp.outputs[0], no.inputs["Vector"])
    r = n.new("ShaderNodeValToRGB"); l.new(no.outputs[0], r.inputs[0])
    r.color_ramp.elements[0].position = .3; r.color_ramp.elements[1].position = .7
    r.color_ramp.elements[0].color = (*[v * (1 - var) for v in c], 1)
    r.color_ramp.elements[1].color = (*[min(1, v * (1 + var)) for v in c], 1)
    sortie, haut = r.outputs[0], no.outputs[0]
    if motif:
        br = n.new("ShaderNodeTexBrick")
        # Projection sur les murs : (x+y, z)
        sep = n.new("ShaderNodeSeparateXYZ"); l.new(co.outputs["Object"], sep.inputs[0])
        ad = n.new("ShaderNodeMath"); l.new(sep.outputs[0], ad.inputs[0]); l.new(sep.outputs[1], ad.inputs[1])
        comb = n.new("ShaderNodeCombineXYZ")
        l.new(ad.outputs[0], comb.inputs[0]); l.new(sep.outputs[2], comb.inputs[1])
        if motif in ("planche", "tole"):
            comb2 = n.new("ShaderNodeCombineXYZ"); l.new(sep.outputs[2], comb2.inputs[0]); l.new(ad.outputs[0], comb2.inputs[1]); comb = comb2
        l.new(comb.outputs[0], br.inputs["Vector"])
        br.inputs["Scale"].default_value = 1
        w, h, j = {"brique": (.11, .045, .006), "bloc": (.26, .12, .009), "planche": (1.2, .075, .006), "tole": (4, .05, .008), "fenetres": (.13, .15, .022), "panneau": (.42, .30, .008)}[motif]
        br.inputs["Brick Width"].default_value = w; br.inputs["Row Height"].default_value = h; br.inputs["Mortar Size"].default_value = j
        br.inputs["Mortar Smooth"].default_value = .3
        if motif in ("fenetres", "panneau"): br.offset = 0
        br.inputs["Color1"].default_value = (.82, .82, .82, 1); br.inputs["Color2"].default_value = (1.12, 1.12, 1.12, 1)
        k = .5 if motif != "fenetres" else 3.2
        br.inputs["Mortar"].default_value = (k, k, k, 1)
        mx = n.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1
        cols = [i for i in mx.inputs if i.type == "RGBA"]
        l.new(sortie, cols[0]); l.new(br.outputs[0], cols[1])
        sortie = [o for o in mx.outputs if o.type == "RGBA"][0]
        iv = n.new("ShaderNodeMath"); iv.operation = "MULTIPLY_ADD"; l.new(br.outputs[1], iv.inputs[0]); iv.inputs[1].default_value = -1.2; l.new(no.outputs[0], iv.inputs[2])
        haut = iv.outputs[0]
    l.new(sortie, b.inputs["Base Color"])
    if relief:
        bu = n.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = min(1, relief * 2); bu.inputs["Distance"].default_value = .02
        l.new(haut, bu.inputs["Height"]); l.new(bu.outputs[0], b.inputs["Normal"])
    if lueur:
        b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = lueur
    aov = n.new("ShaderNodeOutputAOV"); aov.aov_name = "equipe"
    aov.inputs["Value"].default_value = 1.0 if equipe else 0.0
    _mats[cle] = m
    return m


def equipe(k=.62, rug=.8, metal=0): return mat((k, k, k), rug, .10, 14, .15, metal, 0, True)


# ------------------------------------------------------------------ formes

def objet(verts, faces, m, lisse=False, biseau=0, parent=None):
    me = bpy.data.meshes.new("f"); me.from_pydata([tuple(v) for v in verts], [], faces); me.update()
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("f", me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(m)
    if lisse:
        for p in me.polygons: p.use_smooth = True
    if biseau:
        b = o.modifiers.new("b", "BEVEL"); b.width = biseau; b.segments = 2; b.limit_method = "ANGLE"
    if parent: o.parent = parent
    return o


def boite(x, y, z, w, d, h, m, biseau=.012, rot=0, parent=None):
    """Centrée en x, y ; posée sur z."""
    c, s = math.cos(rot), math.sin(rot)
    vs = []
    for dz in (0, h):
        for a, b in ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)):
            vs.append(V(x + a * c - b * s, y + a * s + b * c, z + dz))
    return objet(vs, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m, False, biseau, parent)


def tour_de(profil, m, x=0, y=0, z=0, n=28, lisse=True, parent=None, k=1):
    """Solide de révolution. profil : [(rayon, hauteur), ...]"""
    vs, fs = [], []
    for r, h in profil:
        for i in range(n):
            a = 2 * math.pi * i / n
            vs.append(V(x + r * math.cos(a), y + r * math.sin(a) * k, z + h))
    for j in range(len(profil) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            fs.append((a, b, b + n, a + n))
    fs.append(tuple(range(n))); fs.append(tuple((len(profil) - 1) * n + i for i in range(n)))
    o = objet(vs, fs, m, lisse, 0, parent)
    if lisse:
        md = o.modifiers.new("e", "EDGE_SPLIT"); md.split_angle = math.radians(42)
    return o


def cylindre(a, b, r, m, r2=None, n=10, parent=None, lisse=True):
    """Tige du point a au point b (points en cases)."""
    a, b = V(*a), V(*b)
    d = (b - a); q = d.to_track_quat("Z", "Y").to_matrix()
    r2 = r if r2 is None else r2
    vs = []
    for p, rr in ((a, r), (b, r2)):
        for i in range(n):
            t = 2 * math.pi * i / n
            vs.append(p + q @ Vector((rr * math.cos(t), rr * math.sin(t), 0)))
    fs = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))]
    o = objet(vs, fs, m, lisse, 0, parent)
    if lisse:
        md = o.modifiers.new("e", "EDGE_SPLIT"); md.split_angle = math.radians(50)
    return o


def boule(x, y, z, r, m, sx=1, sy=1, sz=1, n=2, bosse=0, graine=0, parent=None, lisse=True, ech=2.2):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=n, radius=1)
    from mathutils import noise
    vs = []
    for v in bm.verts:
        p = v.co.copy()
        if bosse:
            p *= 1 + bosse * noise.noise(p * ech + Vector((graine * 3.1, graine, 7)))
        vs.append(V(x + p.x * r * sx, y + p.y * r * sy, z + p.z * r * sz))
    fs = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    return objet(vs, fs, m, lisse, 0, parent)


def brins(liste, m, parent=None):
    """Milliers de lamelles en un seul objet : [(base, pointe, largeur)], points en cases."""
    vs, fs = [], []
    for a, b, w in liste:
        a, b = V(*a), V(*b)
        c = (b - a).cross(Vector((random.random() - .5, random.random() - .5, random.random() - .5)))
        c = c.normalized() * w / 2 if c.length > 1e-6 else Vector((w / 2, 0, 0))
        i = len(vs); vs += [a - c, a + c, b + c * .35, b - c * .35]; fs.append((i, i + 1, i + 2, i + 3))
    me = bpy.data.meshes.new("b"); me.from_pydata(vs, [], fs); me.materials.append(m)
    o = bpy.data.objects.new("b", me); bpy.context.scene.collection.objects.link(o)
    if parent: o.parent = parent
    return o


def feuilles(points, m, taille, parent=None):
    """Petites feuilles orientées au hasard autour des points (x, y, z, normale)."""
    vs, fs = [], []
    for x, y, z, nx, ny, nz in points:
        nrm = Vector((nx + random.gauss(0, .5), -ny + random.gauss(0, .5), nz + random.gauss(0, .5) + .3)).normalized()
        u = nrm.cross(Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1)))).normalized(); v = nrm.cross(u)
        t = taille * random.uniform(.6, 1.3); p = V(x, y, z)
        i = len(vs); vs += [p - u * t, p + v * t * .5, p + u * t, p - v * t * .5]; fs.append((i, i + 1, i + 2, i + 3))
    me = bpy.data.meshes.new("fe"); me.from_pydata(vs, [], fs); me.materials.append(m)
    o = bpy.data.objects.new("fe", me); bpy.context.scene.collection.objects.link(o)
    if parent: o.parent = parent
    return o


def vide(x=0, y=0, z=0, parent=None):
    o = bpy.data.objects.new("v", None); bpy.context.scene.collection.objects.link(o)
    o.location = V(x, y, z)
    if parent: o.parent = parent
    return o
