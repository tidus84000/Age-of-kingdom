"""Costumes et accessoires des âges suivants, foules, fumées, mer, machines."""
from decors import *
from acteurs import _extraire, _groupe
CMU = os.environ.get("CMU", "/tmp/mh/cmu-mocap/data")
adouci = lambda x: (lambda t: t * t * (3 - 2 * t))(max(0., min(1., x)))


# ------------------------------------------------------------------ matières

def tissu(c, clair=None, rug=.9, trame=1.):
    k = N("tissu"); co = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); k.l(k.rampe(k.bruit(5, 7, co, .6), (.3, lin(c)), (.72, lin(clair or c))), p.inputs["Base Color"]); p.inputs["Roughness"].default_value = rug; p.inputs["Sheen Weight"].default_value = .25
    w = k.n("TexWave", wave_type="BANDS", bands_direction="DIAGONAL"); w.inputs["Scale"].default_value = 420 * trame; k.l(co, w.inputs["Vector"]); k.l(k.relief(w.outputs[1], .25, .0008, k.relief(k.bruit(7, 5, co, 1.2), .7, .02)), p.inputs["Normal"]); return k.m


def metal(c="#8d9298", rug=.35, use=.5):
    k = N("metal"); co = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); b = k.bruit(9, 8, co, .8); k.l(k.rampe(b, (.35, tuple(v * (1 - use) for v in lin(c))), (.65, lin(c))), p.inputs["Base Color"]); p.inputs["Metallic"].default_value = .95; k.l(k.rampe(b, (.3, (rug + .3,) * 3), (.7, (rug,) * 3)), p.inputs["Roughness"]); k.l(k.relief(k.bruit(40, 5, co), .25, .003), p.inputs["Normal"]); return k.m


def uni(c, rug=.6, met=0., lueur=0., bosse=0., ech=8):
    k = N("uni"); p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); p.inputs["Roughness"].default_value = rug; p.inputs["Metallic"].default_value = met; co = k.n("TexCoord").outputs["Object"]
    k.l(k.rampe(k.bruit(ech, 6, co, .4), (.3, tuple(v * .72 for v in lin(c))), (.7, lin(c))), p.inputs["Base Color"])
    if lueur: p.inputs["Emission Color"].default_value = (*lin(c), 1); p.inputs["Emission Strength"].default_value = lueur
    if bosse: k.l(k.relief(k.bruit(ech * 2, 7, co), .6, bosse), p.inputs["Normal"])
    return k.m


def pierre(c="#8b7f6c", ech=1.2, blocs=(.9, .45)):
    k = N("pierre"); g = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); s = k.n("SeparateXYZ"); k.l(g, s.inputs[0]); cb = k.n("CombineXYZ"); k.l(k.maths("ADD", s.outputs[0], s.outputs[1]), cb.inputs[0]); k.l(s.outputs[2], cb.inputs[1])
    b = k.n("TexBrick"); b.inputs["Scale"].default_value = 1.; b.inputs["Brick Width"].default_value, b.inputs["Row Height"].default_value = blocs; b.inputs["Mortar Size"].default_value = .012; b.inputs["Mortar Smooth"].default_value = .5; b.inputs["Color1"].default_value = (.7, .7, .7, 1); b.inputs["Color2"].default_value = (1.15, 1.15, 1.15, 1); b.inputs["Mortar"].default_value = (.3, .3, .3, 1); k.l(cb.outputs[0], b.inputs["Vector"])
    k.l(k.melange(1., k.rampe(k.bruit(3 * ech, 8, g, .5), (.3, tuple(v * .55 for v in lin(c))), (.7, lin(c))), b.outputs[0], "MULTIPLY"), p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .92; iv = k.maths("SUBTRACT", 1., b.outputs[1]); k.l(k.relief(iv, .8, .03, k.relief(k.bruit(14 * ech, 7, g), .7, .02)), p.inputs["Normal"]); return k.m


# ------------------------------------------------------------------ formes

def boite(x, y, z, a, b, c, m, cap=0., parent=None, biseau=.01):
    """Pavé posé sur z, centré en x, y."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + c / 2)); o = bpy.context.object; o.scale = (a, b, c); o.rotation_euler = (0, 0, cap); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); o.data.materials.append(m)
    if biseau: q = o.modifiers.new("b", "BEVEL"); q.width = biseau; q.segments = 2
    if parent: o.parent = parent
    return o


def toit(x, y, z, l, p, h, m):
    """Toit à deux pentes, pignons fermés. Le faîte suit x."""
    a, b = l / 2 + .25, p / 2 + .3; me = bpy.data.meshes.new("toit"); me.from_pydata([(x - a, y - b, z), (x + a, y - b, z), (x + a, y + b, z), (x - a, y + b, z), (x - a, y, z + h), (x + a, y, z + h)], [], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)]); me.materials.append(m); o = bpy.data.objects.new("toit", me); bpy.context.scene.collection.objects.link(o); return o


def tete_monde(A): return A["rig"].matrix_world @ (A["rig"].pose.bones["Head"].matrix @ A["rig"].data.bones["Head"].matrix_local.inverted() @ Vector(A["tete"]))


def revol(prof, m, x=0, y=0, z=0, n=48, parent=None, cannele=0):
    """Solide de révolution : [(rayon, hauteur)]."""
    vs = []; fs = []
    for r, h in prof:
        for i in range(n): a = 2 * math.pi * i / n; q = r * (1 - cannele * abs(math.sin(a * 10))); vs.append((q * math.cos(a), q * math.sin(a), h))
    for j in range(len(prof) - 1):
        for i in range(n): fs.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    fs += [tuple(range(n))[::-1], tuple((len(prof) - 1) * n + i for i in range(n))]; me = bpy.data.meshes.new("rev"); me.from_pydata(vs, [], fs); me.materials.append(m); o = bpy.data.objects.new("rev", me); bpy.context.scene.collection.objects.link(o); o.location = (x, y, z)
    for p in me.polygons: p.use_smooth = len(p.vertices) == 4
    e = o.modifiers.new("e", "EDGE_SPLIT"); e.split_angle = .7
    if parent: o.parent = parent
    return o


def groupe(objs):
    """Un seul objet à partir de plusieurs, pour les copies."""
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); V_, F_, M_, S_, mats = [], [], [], [], []; k = 0
    for o in objs:
        e = o.evaluated_get(dg); me = e.to_mesh(); W = np.array(o.matrix_world); P = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", P); P = P.reshape(-1, 3) @ W[:3, :3].T + W[:3, 3]; V_.append(P); ids = []
        for s in o.material_slots:
            if s.material not in mats: mats.append(s.material)
            ids.append(mats.index(s.material))
        for p in me.polygons: F_.append([v + k for v in p.vertices]); M_.append(ids[p.material_index] if ids else 0); S_.append(p.use_smooth)
        k += len(P); e.to_mesh_clear()
    me = bpy.data.meshes.new("groupe"); me.from_pydata(np.concatenate(V_).tolist(), [], F_); [me.materials.append(m) for m in mats]; me.polygons.foreach_set("material_index", M_); me.polygons.foreach_set("use_smooth", S_); me.update(); return me


def copie(me, x, y, z, cap=0., ech=1.): o = bpy.data.objects.new("copie", me); bpy.context.scene.collection.objects.link(o); o.location = (x, y, z); o.rotation_euler = (0, 0, cap); o.scale = (ech,) * 3; return o


def attache(A, o, os_="Head"):
    """Fixe un accessoire, placé dans la pose de repos, sur un os."""
    r = A["rig"]; b = r.data.bones[os_]; M = o.matrix_world.copy() if o.matrix_world != Matrix.Identity(4) else o.matrix_basis.copy(); bpy.context.view_layer.update(); M = o.matrix_world.copy(); o.parent = r; o.parent_type = "BONE"; o.parent_bone = os_; o.matrix_parent_inverse = Matrix.Identity(4); o.matrix_basis = (b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted() @ M; return o


# ------------------------------------------------------------------ costumes

def tunique(A, bas, haut=None, jupe=True, longue=.30, bottes=None, ecart=.014, col=None):
    H = A["tete"][2]; haut = haut or bas; L = [vetement(A, ["helper-tights"], lambda p: p.z > .04, .010, bas, .004, "chausses", .008), vetement(A, ["helper-tights"], lambda p: p.z > H * .55, ecart, haut, .006, "pourpoint", .012)]
    if jupe: L.append(vetement(A, ["helper-skirt"], lambda p: p.z > H * longue, .018, haut, .006, "jupe", .03))
    if bottes: L.append(vetement(A, ["helper-tights"], lambda p: p.z < H * .27 and abs(p.x) < .3, .020, bottes, .006, "bottes", .006))
    return L


def effacer(a, *autres):
    for o in {*a["rig"].children, *a["yeux"], *autres, a["source"], a["rig"]}: bpy.data.objects.remove(o)


def cape(A, m, dos=False): H = A["tete"][2]; return vetement(A, ["helper-tights"], lambda p: p.z > H * .58 and abs(p.x) < .33 and (not dos or p.y > -.035), .04, m, .010, "cape", .035)


def crane(A, m, ech=(1, 1, 1), bas=-.02, avant=.03, nom="casque"):
    """Coque épousant le crâne, ouverte sur le visage : calot, casque, serre-tête."""
    t = A["tete"]; c = Vector((0, t[1] + .088, t[2] + .02)); bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=56, v_segments=36, radius=1.)
    for v in bm.verts: v.co = c + Vector((v.co.x * .098 * ech[0], v.co.y * .124 * ech[1], v.co.z * .132 * ech[2]))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < c.z + bas or (v.co.y < t[1] + avant and v.co.z < c.z + .040)], context="VERTS"); me = bpy.data.meshes.new(nom); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(nom, me); bpy.context.scene.collection.objects.link(o); me.materials.append(m)
    for p in me.polygons: p.use_smooth = True
    s = o.modifiers.new("e", "SOLIDIFY"); s.thickness = .006; s.offset = 1; return attache(A, o)


def casque_guerre(A, m, genre="nasal"):
    t = A["tete"]; c = (0, t[1] + .088, t[2] + .03); L = [crane(A, m, (1.05, 1.04, 1.06), .016, -.2)]
    if genre == "nasal": L.append(attache(A, boite(0, t[1] - .043, t[2] - .035, .018, .008, .085, m, biseau=.003))); o = revol([(.112, 0), (.116, .006), (.116, .022), (.112, .028)], m, *c[:2], c[2] + .006); o.scale = (.955, 1.18, 1); L.append(attache(A, o))
    if genre == "bord": o = revol([(.105, .018), (.150, -.008), (.153, -.004), (.108, .028)], m, *c[:2], c[2]); o.scale.y = 1.18; L.append(attache(A, o))
    return L


def cuirasse(A, m): H = A["tete"][2]; return vetement(A, ["helper-tights"], lambda p: H * .62 < p.z < H * .885 and abs(p.x) < .175, .026, m, .006, "cuirasse")


def lunettes(A, relevees=True):
    t = A["tete"]; L = []; c = uni("#2a1c12", .6); v = N("verre"); p = v.n("BsdfPrincipled"); v.l(p.outputs[0], v.out.inputs[0]); p.inputs["Base Color"].default_value = (.03, .035, .04, 1); p.inputs["Roughness"].default_value = .06; p.inputs["Coat Weight"].default_value = 1.; z = t[2] + (.070 if relevees else 0); y = t[1] + (-.012 if relevees else -.030)
    for s in (-1, 1):
        o = revol([(.030, 0), (.033, .004), (.033, .016), (.028, .018)], c); o.location = (s * .036, y, z); o.rotation_euler = (math.pi / 2 - (.45 if relevees else 0), 0, s * .22); L.append(attache(A, o)); q = revol([(.029, .010), (.024, .016), (.001, .019)], v.m); q.location = o.location if False else (s * .036, y, z); q.rotation_euler = (math.pi / 2 - (.45 if relevees else 0), 0, s * .22); L.append(attache(A, q))
    return L


def scaphandre(A):
    """Combinaison blanche, collier de métal, bulle de verre et lampes."""
    t = A["tete"]; b = tissu("#c9ccd0", "#eceef0", .75, .5); o_ = tissu("#b4552a", "#d9743c", .8, .5); H = t[2]; B = A["rig"].data.bones; W = [(B[s + "Hand"].head_local.copy(), (B[s + "Hand"].head_local - B[s + "ForeArm"].head_local).normalized()) for s in ("Right", "Left")]; vetement(A, ["helper-tights"], lambda p: p.z > .03 and all((p - w).length > .16 or (p - w).dot(a) < -.045 for w, a in W), .035, b, .012, "combinaison", .02); vetement(A, ["helper-tights"], lambda p: H * .60 < p.z < H * .66 and abs(p.x) < .25, .050, o_, .010, "ceinture")
    c = Vector((0, t[1] + .075, t[2] - .005)); m = metal("#b9bec4", .25, .3); co = revol([(.150, -.03), (.175, -.03), (.180, 0), (.172, .035), (.158, .038)], m, c.x, c.y, c.z - .175); attache(A, co, "Spine1")
    v = N("bulle"); g = v.n("BsdfGlass"); g.inputs["Roughness"].default_value = 0.; g.inputs["IOR"].default_value = 1.03; gl = v.n("BsdfGlossy"); gl.inputs["Roughness"].default_value = .03; tr = v.n("BsdfTransparent"); f = v.n("Fresnel"); f.inputs[0].default_value = 1.35; mx = v.n("MixShader"); v.l(f.outputs[0], mx.inputs[0]); v.l(tr.outputs[0], mx.inputs[1]); v.l(gl.outputs[0], mx.inputs[2]); v.l(mx.outputs[0], v.out.inputs[0])
    bpy.ops.mesh.primitive_uv_sphere_add(segments=96, ring_count=64, radius=.178, location=c); o = bpy.context.object; o.scale = (1, 1.04, 1.06); o.data.materials.append(v.m); o.visible_shadow = False
    for p in o.data.polygons: p.use_smooth = True
    attache(A, o, "Spine1"); L = uni("#dff0ff", .3, 0, 14.)
    for s in (-1, 1): attache(A, boite(s * .165, c.y - .06, c.z - .125, .018, .03, .05, L, biseau=.004), "Spine1")
    return A


# ------------------------------------------------------------------ mouvements

def marcher(A, C, q, x, y, sol, cap=math.pi / 2, bras=True, penche=.05, enfonce=.03):
    """q : image du cycle. Renvoie rien : place le personnage au sol."""
    zero(A); d, e = C.poser(A, q, bras=bras); r = A["rig"]
    if penche: tourner(A, "LowerBack", (1, 0, 0), penche)
    r.rotation_euler = (0, 0, cap); r.location = (x, y, sol + d.z - r.data.bones["Hips"].head_local.z - enfonce); bpy.context.view_layer.update()


def foulee(A, C): return Vector(C.pas).xy.length * (A["rig"].data.bones["Hips"].head_local.z / C.h) / len(C.im)


def bras_ballants(A, ecart=.16):
    b = A["rig"].pose.bones["Spine1"].tail
    for s, g in ((-1, "Right"), (1, "Left")): membre(A, g + "Arm", g + "ForeArm", (s * (ecart + .09), b.y + .0, b.z - .52), (s, .6, -.2))


def regard(A, haut=0., cote=0., yeux=(0., 0.), clin=0., bouche=0.):
    if haut: tourner(A, "Head", (1, 0, 0), haut)
    if cote: tourner(A, "Head", (0, 0, 1), cote)
    K = A["corps"].data.shape_keys.key_blocks
    for n in ("eye-left-closure", "eye-right-closure"): K[n].value = min(1., max(0., clin))
    K["mouth-open"].value = bouche
    for y in A["yeux"]: y.rotation_euler = (yeux[0], 0, yeux[1])


def parole(t, de, a, force=.13):
    """Ouverture de la bouche pendant une réplique."""
    return force * max(0., .25 + .75 * math.sin(t * 13) * math.sin(t * 4.3 + 1)) * (1 if de < t < a else 0)


def cligne(t, quand): return sum(max(0, 1 - abs(t - q) / .14) for q in quand)


def figurant(A): return groupe([o for o in A["rig"].children if o.type == "MESH" and not o.hide_render])


# ------------------------------------------------------------------ fumées, mer, ciel

def fumee(x, y, z, l, h, c="#3a3a40", dens=.75, graine=0, vit=.25, lueur=None, evase=1.6):
    """Colonne de fumée : plans croisés, bruit qui monte. Renvoie anime(t, force)."""
    k = N("fumee"); co = k.n("TexCoord").outputs["UV"]; s = k.n("SeparateXYZ"); k.l(co, s.inputs[0]); mp = k.n("Mapping"); mp.inputs["Scale"].default_value = (1.4, 1.4 * h / l, 1); k.l(co, mp.inputs["Vector"]); b = k.n("TexNoise"); b.inputs["Scale"].default_value = 2.2; b.inputs["Detail"].default_value = 7; b.inputs["Distortion"].default_value = .7; k.l(mp.outputs[0], b.inputs["Vector"])
    u = k.maths("ABSOLUTE", k.maths("MULTIPLY", k.maths("SUBTRACT", s.outputs[0], .5), 2.)); large = k.maths("ADD", .16, k.maths("MULTIPLY", s.outputs[1], .16 * evase * 2)); f = k.maths("SUBTRACT", 1., k.maths("DIVIDE", u, large)); v = k.maths("ADD", f, k.maths("MULTIPLY", k.maths("SUBTRACT", b.outputs[0], .5), 2.4)); v = k.maths("MULTIPLY", v, k.maths("MULTIPLY", k.maths("MINIMUM", 1., k.maths("MULTIPLY", s.outputs[1], 14.)), k.maths("MINIMUM", 1., k.maths("MULTIPLY", k.maths("SUBTRACT", 1., s.outputs[1]), 2.2)))); a = k.maths("MULTIPLY", k.rampe(v, (.05, (0, 0, 0)), (.75, (1, 1, 1))), dens)
    d = k.n("BsdfDiffuse"); k.l(k.rampe(b.outputs[0], (.3, tuple(q * .5 for q in lin(c))), (.7, lin(c))), d.inputs[0]); t = k.n("BsdfTransparent"); mx = k.n("MixShader"); k.l(a, mx.inputs[0]); k.l(t.outputs[0], mx.inputs[1]); corps = d.outputs[0]
    if lueur: e = k.n("Emission"); e.inputs[0].default_value = (*lin(lueur), 1); g = k.maths("MULTIPLY", k.maths("POWER", k.maths("SUBTRACT", 1., s.outputs[1]), 5.), 3.); k.l(g, e.inputs[1]); ad = k.n("AddShader"); k.l(d.outputs[0], ad.inputs[0]); k.l(e.outputs[0], ad.inputs[1]); corps = ad.outputs[0]
    k.l(corps, mx.inputs[2]); k.l(mx.outputs[0], k.out.inputs[0]); cam = bpy.context.scene.camera.location; az = math.atan2(cam.y - y, cam.x - x) + math.pi / 2; bpy.ops.mesh.primitive_plane_add(size=1); o = bpy.context.object; o.scale = (l, h, 1); o.rotation_euler = (math.pi / 2, 0, az); o.location = (x, y, z + h / 2); o.data.materials.append(k.m); o.visible_shadow = False
    def anime(t_, incl=0.): mp.inputs["Location"].default_value = (graine * 3.1 + t_ * .03, -t_ * vit, graine + t_ * .08); o.rotation_euler.y = incl
    anime.objet = o; anime(0); return anime


def mer(x0, x1, y0, y1, nx, ny, c="#0c2b3a", haut=.5, long_=9., vent=.6):
    k = N("mer"); co = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); p.inputs["Base Color"].default_value = (*lin(c), 1); p.inputs["Roughness"].default_value = .10; p.inputs["IOR"].default_value = 1.33; mp = k.n("Mapping"); k.l(co, mp.inputs["Vector"]); k.l(k.relief(k.bruit(2.6, 6, mp.outputs[0], .4), .45, .10, k.relief(k.bruit(.7, 5, mp.outputs[0], .3), .5, .3)), p.inputs["Normal"])
    X, Y = np.meshgrid(np.linspace(x0, x1, nx), y0 + (y1 - y0) * np.linspace(0, 1, ny) ** 2.); o = grille("mer", 0, 1, 0, 1, nx, ny, lambda x, y: 0., k.m); O = [(math.cos(a) * 6.283 / (long_ * q), math.sin(a) * 6.283 / (long_ * q), haut * h, 6.283 * random.random()) for a, q, h in ((vent, 1., .5), (vent + .5, .61, .28), (vent - .7, .43, .17), (vent + 1.2, .27, .09), (vent - .3, .19, .06))]
    def f(x, y, t): return sum(h * np.sin(x * kx + y * ky - math.sqrt(9.8 * math.hypot(kx, ky)) * t + ph) for kx, ky, h, ph in O)
    def anime(t): Z = f(X, Y, t); o.data.vertices.foreach_set("co", np.stack([X, Y, Z], -1).astype(np.float32).ravel()); o.data.update(); mp.inputs["Location"].default_value = (t * .35, t * .2, t * .3)
    anime.f = f; anime(0); return anime


def fond(z, pres, haut_, bas_, soleil=None, coul=(1.5, .85, .4), larg=(.42, .5), horizon=.62, force=1.):
    """Dégradé de ciel et halo du soleil, en image."""
    h, w = z.shape; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); g = np.clip(1 - Y / (h * horizon), 0, 1)[..., None]; c = np.array(bas_) * (1 - g) + np.array(haut_) * g
    if soleil: c = c + np.exp(-(((X - w * soleil[0]) / (w * larg[0])) ** 2 + ((Y - h * soleil[1]) / (h * larg[1])) ** 2))[..., None] * np.array(coul)
    return (c * force).astype(np.float32)


def soleil(dir_, coul, force, ang=.02): so = bpy.data.lights.new("s", "SUN"); so.energy = force; so.angle = ang; so.color = lin(coul); o = bpy.data.objects.new("s", so); bpy.context.scene.collection.objects.link(o); o.rotation_euler = Vector(dir_).to_track_quat("-Z", "Y").to_euler(); return o


# ------------------------------------------------------------------ mains

def poing(A, cote="r", plis=(62, 80, 50), pouce=(20, 30, 35), avance=.016, creux=.026):
    """Referme les doigts autour d'une barre, sur le maillage au repos (à appeler avant d'habiller la main).
    Renvoie {G : centre de la barre, d : axe de la main, n : normale de la paume, x : axe de la barre}."""
    from acteurs import _groupe
    h, corps = A["source"], A["corps"]; J = {f: [sum((h.data.vertices[i].co for i in _groupe(h, f"joint-{cote}-finger-{f}-{k}")), Vector()) / 8 for k in (1, 2, 3, 4)] for f in range(1, 6)}
    x = (J[5][0] - J[2][0]).normalized(); d = sum(((J[f][1] - J[f][0]).normalized() for f in (2, 3, 4, 5)), Vector()).normalized(); d = (d - x * d.dot(x)).normalized(); n = d.cross(x)
    if n.dot(J[1][3] - J[2][0]) < 0: n = -n
    ax = d.cross(n); base = sum((J[f][0] for f in (2, 3, 4, 5)), Vector()) / 4; G = base + d * avance + n * creux
    dp = (J[1][3] - J[1][0]).normalized(); ap = dp.cross((base + d * avance * 1.6 + n * creux * 2.3 - x * .012 - J[1][1]).normalized()).normalized(); S = "Right" if cote == "r" else "Left"; G_ = (S + "Hand", S + "FingerBase", S + "HandFinger1", ("R" if cote == "r" else "L") + "Thumb")
    def plier(p):
        m = (9, None)
        for f in range(1, 6):
            for k in range(3):
                a, b = J[f][k], J[f][k + 1]; u = max(0, min(1 if k < 2 else 1.6, (p - a).dot(b - a) / (b - a).length_squared)); e = (p - a - (b - a) * u).length
                if e < m[0]: m = (e, f)
        f = m[1]; q = p.copy()
        for k in (2, 1, 0):
            a = J[f][k]; s = (J[f][k + 1] - J[f][k]).normalized(); w = adouci(((p - a).dot(s) + .009) / .018); ang = (pouce if f == 1 else plis)[k] * (1 if f == 1 else 1 + .05 * (f - 3)); q = a + Matrix.Rotation(math.radians(ang) * w, 3, ap if f == 1 else ax) @ (q - a)
        return q
    for i in _groupe(h, *G_): h.data.vertices[i].co = plier(h.data.vertices[i].co.copy())
    g = _groupe(corps, *G_)
    for sk in corps.data.shape_keys.key_blocks:
        for i in g: sk.data[i].co = plier(sk.data[i].co.copy())
    for i in g: corps.data.vertices[i].co = corps.data.shape_keys.key_blocks[0].data[i].co
    return dict(G=G, d=d, n=n, x=x, os=S + "Hand", poignet=h.data.vertices and A["rig"].data.bones[S + "Hand"].head_local.copy())


def gant(A, m, mat, bague):
    """Gant de scaphandre et bague de poignet."""
    S = m["os"][:-4]; av = (m["poignet"] - A["rig"].data.bones[S + "ForeArm"].head_local).normalized(); vetement(A, [S + "Hand", S + "FingerBase", S + "HandFinger1", S[0] + "Thumb", S + "ForeArm"], lambda p: (p - m["poignet"]).dot(av) > -.05, .0045, mat, .003, "gant")
    o = revol([(.045, -.024), (.066, -.024), (.070, -.014), (.066, .006), (.052, .018), (.040, .020)], bague, n=40); o.matrix_world = Matrix.Translation(m["poignet"] - av * .045) @ av.to_track_quat("Z", "Y").to_matrix().to_4x4(); bpy.context.view_layer.update(); attache(A, o, S + "ForeArm")


def tenir(A, m, cible, coude, d, n):
    """Amène le creux de la main sur la cible (repère de l'acteur), main dirigée vers d, paume vers n."""
    from acteurs import _poser
    r = A["rig"]; d = Vector(d).normalized(); n = Vector(n); n = (n - d * n.dot(d)).normalized(); B = Matrix((m["d"], m["n"], m["d"].cross(m["n"]))).transposed(); W = Matrix((d, n, d.cross(n))).transposed(); R = W @ B.transposed()
    p = Vector(cible) - R @ (m["G"] - m["poignet"]); S = m["os"][:-4]; membre(A, S + "Arm", S + "ForeArm", p, coude); _poser(r, m["os"], R @ r.data.bones[m["os"]].matrix_local.to_3x3()); bpy.context.view_layer.update()
    return r.matrix_world @ (r.pose.bones[m["os"]].head + R @ (m["G"] - m["poignet"]))
