"""Décors des films : neige, montagnes, sapins, feu, costumes de peaux, mammouths."""
from acteurs import *
from acteurs import _extraire, _groupe
from mathutils import noise


def grille(nom, x0, x1, y0, y1, nx, ny, f, mat, lisse=True):
    X, Y = np.meshgrid(np.linspace(x0, x1, nx), np.linspace(y0, y1, ny)); v = [(x, y, f(x, y)) for x, y in zip(X.ravel(), Y.ravel())]
    m = bpy.data.meshes.new(nom); m.from_pydata(v, [], [(j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i) for j in range(ny - 1) for i in range(nx - 1)]); o = bpy.data.objects.new(nom, m); bpy.context.scene.collection.objects.link(o); m.materials.append(mat)
    for p in m.polygons: p.use_smooth = lisse
    return o


def neige(c="#dfe6f0"):
    k = N("neige"); co = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); p.inputs["Base Color"].default_value = (*lin(c), 1); p.inputs["Roughness"].default_value = .62
    p.inputs["Subsurface Weight"].default_value = .15; p.inputs["Subsurface Radius"].default_value = (.4, .6, 1.); p.inputs["Subsurface Scale"].default_value = .03
    k.l(k.relief(k.bruit(90, 4, co), .35, .006, k.relief(k.bruit(4, 7, co, .5), .7, .05)), p.inputs["Normal"]); return k.m


def roche(neigeux=.5, c="#4a4c55"):
    k = N("roche"); co = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); g = k.n("NewGeometry"); s = k.n("SeparateXYZ"); k.l(g.outputs["Normal"], s.inputs[0])
    a = k.maths("ADD", s.outputs[2], k.maths("MULTIPLY", k.maths("SUBTRACT", k.bruit(.12, 8, co), .5), .9)); k.l(k.melange(k.rampe(a, (1 - neigeux - .1, (0, 0, 0)), (1 - neigeux + .1, (1, 1, 1))), lin(c), lin("#dde5f2")), p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .9; return k.m


def montagnes(dist, haut, larg, graine, mat):
    f = lambda x, y: haut * (max(0, noise.multi_fractal(Vector((x / larg * 2.2, y / larg * 2.2, graine)), .9, 2.1, 7)) ** 1.25) * math.exp(-((y - dist) / (larg * .42)) ** 2)
    return grille("montagnes", -larg * 1.6, larg * 1.6, dist - larg * .7, dist + larg * .7, 260, 90, f, mat)


def sapin(x, y, z, h, graine, mats):
    """Tronc et rameaux tombants chargés de neige."""
    rg = random.Random(graine); vs, fs, mi = [], [], []
    def quad(a, b, w, m): d = (b - a).cross(Vector((0, 0, 1))).normalized() * w; i = len(vs); vs.extend([a - d, a + d, b + d * .12, b - d * .12]); fs.append((i, i + 1, i + 2, i + 3)); mi.append(m)
    n = int(h * 11)
    for k in range(n):
        t = .1 + .9 * k / n; r = h * .23 * (1 - t) ** .85 + .05; nb = int(5 + 7 * (1 - t))
        for j in range(nb):
            a = rg.uniform(0, 6.28); l = r * rg.uniform(.6, 1.15); o = Vector((0, 0, h * t)); e = Vector((math.cos(a) * l, math.sin(a) * l, h * t - l * rg.uniform(.25, .6))); m = (o + e) / 2 + Vector((0, 0, l * .12))
            quad(o, m, l * .16, 0); quad(m, e, l * .2, 0)
            for q in (.35, .55, .75, .95):  # aiguilles pendantes
                c = o.lerp(e, q); quad(c, c + Vector((math.cos(a + 1.2) * l * .3, math.sin(a + 1.2) * l * .3, -l * .16)), l * .06, 0); quad(c, c + Vector((math.cos(a - 1.2) * l * .3, math.sin(a - 1.2) * l * .3, -l * .16)), l * .06, 0)
            if rg.random() < .75: q = Vector((0, 0, .015)); quad(m + q, e + q, l * .15, 1)
    me = bpy.data.meshes.new("sapin"); me.from_pydata([tuple(v) for v in vs], [], fs); [me.materials.append(m) for m in mats]; me.polygons.foreach_set("material_index", mi); o = bpy.data.objects.new("sapin", me); bpy.context.scene.collection.objects.link(o); o.location = (x, y, z)
    bpy.ops.mesh.primitive_cone_add(radius1=h * .022, radius2=.01, depth=h, location=(x, y, z + h / 2)); bpy.context.object.data.materials.append(mats[2]); return o


def mats_sapin(): return [cuir("#141d17", "#26352a"), neige("#cfd8e6"), cuir("#2a1e16", "#3b2b20")]


def coiffe(A, mat):
    """Capuche : une coque autour du crâne, ouverte devant, qui tombe sur les épaules. Elle suit la tête."""
    t = A["tete"]; c = Vector((0, t[1] + .085, t[2] + .012)); bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=26, radius=1.)
    for v in bm.verts: q = v.co.copy(); bas = max(0, -q.z - .15); v.co = c + Vector((q.x * (.108 + .10 * bas), q.y * (.138 + .05 * bas) + .02 * bas, q.z * (.142 if q.z > 0 else .215))); v.co += v.co.normalized() * .008 * noise.noise(v.co * 11)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < t[1] + .040 + .35 * abs(v.co.x) ** 1.5 or v.co.z < c.z - .205], context="VERTS"); m = bpy.data.meshes.new("capuche"); bm.to_mesh(m); bm.free(); o = bpy.data.objects.new("capuche", m); bpy.context.scene.collection.objects.link(o); m.materials.append(mat)
    for p in m.polygons: p.use_smooth = True
    g = o.vertex_groups.new(name="Head"); g2 = o.vertex_groups.new(name="Neck")
    for v in m.vertices: w = max(0, min(1, (v.co.z - (c.z - .19)) / .12)); g.add([v.index], w, "REPLACE"); g2.add([v.index], 1 - w, "REPLACE")
    o.parent = A["rig"]; a = o.modifiers.new("rig", "ARMATURE"); a.object = A["rig"]; so = o.modifiers.new("e", "SOLIDIFY"); so.thickness = .008; return o


def costume(A, fourrure=("#4a3524", "#8d6f4e"), nb=14000, capuche=True, long_=.055, ray=.0004, cape=True):
    """Tunique de cuir, cape de fourrure et capuche."""
    t = A["tete"]; H = t[2]; rg = A["rng"]
    vetement(A, ["helper-tights"], lambda p: p.z > .03, .012, cuir(), .005, "tunique", .015)
    f = cuir("#3a2a1d", "#5a4330"); P = []
    bt = vetement(A, ["helper-tights"], lambda p: p.z < H * .27 and abs(p.x) < .3, .022, f, .008, "bottes", .015); P.append(Poils(bt, int(nb * .25), long_ * .7, poil(*fourrure), rg, couche=(0, 0, -1), couchage=.7, ray=ray, meches=int(nb * .01)))
    jup = vetement(A, ["helper-skirt"], lambda p: p.z > H * .30, .02, f, .012, "jupe", .03); P.append(Poils(jup, int(nb * .45), long_, poil(*fourrure), rg, couche=(0, 0, -1), couchage=.72, ray=ray, meches=int(nb * .02)))
    if cape: c = vetement(A, ["helper-tights"], lambda p: p.z > H * .60 and abs(p.x) < .34, .035, f, .012, "cape", .03); P.append(Poils(c, int(nb * .65), long_ * 1.15, poil(*fourrure), rg, couche=(0, 0, -1), couchage=.62, ray=ray, meches=int(nb * .03)))
    else: c = None
    if capuche:
        h = coiffe(A, f); P.append(Poils(h, int(nb * .55), long_ * .9, poil(*fourrure), rg, couche=(0, .5, -.8), couchage=.6, ray=ray, meches=int(nb * .02)))
        # Le bord de la capuche, en fourrure plus longue, encadre le visage
        bord = lambda C: np.exp(-((C[:, 1] - (t[1] + .045 + .35 * np.abs(C[:, 0]) ** 1.5)) / .022) ** 2)
        P.append(Poils(h, int(nb * .35), long_ * 1.5, poil(fourrure[0], "#c9b08c"), rg, poids=bord, couche=(0, -1.2, .1), couchage=.55, ray=ray * .9, meches=int(nb * .02)))
    A["poils"] += P; return A


def cheveux(A, nb=9000, long_=.16, c=("#8d8780", "#d8d4cc"), ray=.00025, couche=(0, .9, -1), tombe=0.):
    cr = _extraire(A["source"], _groupe(A["source"], "scalp"), "crane", A["rig"], .001); cr.hide_render = True; cr.hide_viewport = False
    A["poils"].append(Poils(cr, nb, long_, poil(*c, .5), A["rng"], couche=couche, couchage=.97, boucle=.3, ray=ray, segs=6 if not tombe else 9, meches=nb // 40, tombe=tombe)); return A


def sourcils(A, c=("#5a544e", "#9a948c"), nb=900):
    """Sourcils et cils."""
    t = A["tete"]; co = A["corps"]; yx = abs(A["yeux"][0].location.x)
    w = lambda C: np.exp(-((np.abs(C[:, 0]) - yx - .003) / .0135) ** 2 - ((C[:, 2] - t[2] - .0205 + .15 * np.abs(np.abs(C[:, 0]) - yx)) / .0032) ** 2) * (C[:, 1] < t[1] + .02)
    A["poils"].append(Poils(co, nb, .009, poil(*c), A["rng"], poids=w, couche=(0, -.3, .35), couchage=.8, ray=.00016, segs=3))
    h = A["source"]; mc = poil("#1a1310")
    for g in ("helper-l-eyelashes-1", "helper-r-eyelashes-1", "helper-l-eyelashes-2", "helper-r-eyelashes-2"):
        o = _extraire(h, _groupe(h, g), "cils", A["rig"]); o.hide_render = True; o.hide_viewport = False; A["poils"].append(Poils(o, 70, .006, mc, A["rng"], couche=(0, -1, -.2), couchage=.9, ray=.00013, segs=2))
    return A


def flammes(x, y, z, l, h, graine=0):
    """Plans croisés, flammes calculées par bruit animé. Renvoie le réglage à animer."""
    k = N("feu"); co = k.n("TexCoord").outputs["UV"]; s = k.n("SeparateXYZ"); k.l(co, s.inputs[0]); mp = k.n("Mapping"); mp.inputs["Scale"].default_value = (2.6, 1.25, 1); mp.inputs["Location"].default_value = (graine * 3.7, 0, graine); k.l(co, mp.inputs["Vector"])
    b = k.n("TexNoise"); b.inputs["Scale"].default_value = 1.9; b.inputs["Detail"].default_value = 5; b.inputs["Distortion"].default_value = .9; k.l(mp.outputs[0], b.inputs["Vector"]); u = k.maths("MULTIPLY", k.maths("SUBTRACT", s.outputs[0], .5), 2.)
    haut = s.outputs[1]; forme = k.maths("SUBTRACT", 1., k.maths("ADD", k.maths("MULTIPLY", k.maths("POWER", k.maths("ABSOLUTE", u), 1.6), k.maths("ADD", .9, k.maths("MULTIPLY", haut, 2.6))), k.maths("MULTIPLY", haut, 1.05)))
    v = k.maths("ADD", forme, k.maths("MULTIPLY", k.maths("SUBTRACT", b.outputs[0], .5), 1.7)); v = k.maths("MULTIPLY", v, k.maths("MINIMUM", 1., k.maths("MULTIPLY", haut, 9.)))
    e = k.n("Emission"); k.l(k.rampe(v, (.1, (.9, .06, .004)), (.35, (1., .24, .02)), (.62, (1., .55, .13)), (.9, (1., .86, .5))), e.inputs[0]); e.inputs[1].default_value = 9.
    t = k.n("BsdfTransparent"); mx = k.n("MixShader"); k.l(k.rampe(v, (.08, (0, 0, 0)), (.4, (.92,) * 3)), mx.inputs[0]); k.l(t.outputs[0], mx.inputs[1]); k.l(e.outputs[0], mx.inputs[2]); k.l(mx.outputs[0], k.out.inputs[0]); O = []
    cam = bpy.context.scene.camera.location; az = math.atan2(cam.y - y, cam.x - x) + math.pi / 2
    for i, (da, dx) in enumerate(((0, 0), (.9, .04), (-.9, -.04))):
        bpy.ops.mesh.primitive_plane_add(size=1); o = bpy.context.object; o.scale = (l, h, 1); o.rotation_euler = (math.pi / 2, 0, az + da); o.location = (x + dx, y, z + h / 2); o.data.materials.append(k.m); o.visible_shadow = False; o.visible_diffuse = False; O.append(o)
    def anime(t_, force=1., taille=1.):
        mp.inputs["Location"].default_value[1] = -t_ * 1.5; mp.inputs["Location"].default_value[2] = graine + t_ * .45; e.inputs[1].default_value = 9. * force
        for o in O: o.scale = (l * (.55 + .45 * taille), h * taille, 1); o.location.z = z + h * taille / 2
    anime.plans = O; return anime


def buches(x, y, z, n=7, r=.45, braise=True):
    m = cuir("#1d1511", "#3a2a20"); k = N("braise"); co = k.n("TexCoord").outputs["Object"]; p = k.n("BsdfPrincipled"); k.l(p.outputs[0], k.out.inputs[0]); p.inputs["Base Color"].default_value = (.02, .015, .012, 1); p.inputs["Roughness"].default_value = .95
    k.l(k.rampe(k.bruit(16, 5, co), (.5, (0, 0, 0)), (.62, (1, .16, .02)), (.75, (1, .5, .12))), p.inputs["Emission Color"]); p.inputs["Emission Strength"].default_value = 6. if braise else 0.
    for i in range(n):
        a = i * 6.28 / n + random.uniform(-.2, .2); d = Vector((math.cos(a), math.sin(a), 0)); p0 = Vector((x, y, z + .32)) - d * .05; p1 = Vector((x, y, z + .02)) + d * r; q = p1 - p0; bpy.ops.mesh.primitive_cylinder_add(radius=.035, depth=q.length, vertices=14, location=(p0 + p1) / 2); o = bpy.context.object; o.rotation_euler = q.to_track_quat("Z", "Y").to_euler(); o.data.materials.append(k.m if i % 2 else m)
    bpy.ops.mesh.primitive_ico_sphere_add(radius=.22, subdivisions=4, location=(x, y, z)); o = bpy.context.object; o.scale.z = .35; o.data.materials.append(k.m)
    for v in o.data.vertices: v.co *= 1 + .25 * noise.noise(v.co * 11)
    for i in range(11):
        a = i * 6.28 / 11; bpy.ops.mesh.primitive_ico_sphere_add(radius=.1, subdivisions=3, location=(x + math.cos(a) * r * 1.25, y + math.sin(a) * r * 1.25, z + .03)); o = bpy.context.object; o.scale = (1, random.uniform(.8, 1.3), .7); o.data.materials.append(cuir("#3c3d42", "#5a5b60"))
        for v in o.data.vertices: v.co *= 1 + .3 * noise.noise(v.co * 6 + Vector((i, 0, 0)))
    return p


def tube(pts, rs, mat, parent=None, n=14):
    """Tube lisse le long de points."""
    P = [Vector(p) for p in pts]; vs, fs = [], []
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); q = d.to_track_quat("Z", "Y").to_matrix()
        for j in range(n): a = 2 * math.pi * j / n; vs.append(tuple(p + q @ Vector((rs[i] * math.cos(a), rs[i] * math.sin(a), 0))))
    for i in range(len(P) - 1):
        for j in range(n): fs.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    fs += [tuple(range(n)), tuple((len(P) - 1) * n + j for j in range(n))]; m = bpy.data.meshes.new("tube"); m.from_pydata(vs, [], fs); m.materials.append(mat); o = bpy.data.objects.new("tube", m); bpy.context.scene.collection.objects.link(o)
    for p in m.polygons: p.use_smooth = True
    if parent: o.parent = parent
    return o


def mammouth(x, y, z, cap, h=3.3, graine=0, poils=60000, long_=.5, ray=.0035):
    """Corps d'un seul tenant (sphères fondues), défenses, longue toison. Renvoie animer(t)."""
    k = h / 3.3; B = []
    def b(p, r, s=(1, 1, 1)): bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=r * k, location=Vector(p) * k); o = bpy.context.object; o.scale = s; B.append(o)
    # vers -y : la tête ; garrot haut, dos fuyant, crâne en dôme
    b((0, .2, 2.0), 1.0, (.88, 1.35, .95)); b((0, -.55, 2.45), .82, (.85, 1, .95)); b((0, 1.2, 1.75), .8, (.95, 1, .95)); b((0, -1.45, 2.75), .56, (.92, .95, 1.15)); b((0, -1.5, 3.12), .36); b((0, -1.75, 2.35), .42, (.95, .9, 1.1)); b((0, 1.9, 1.7), .25)
    for s in (-1, 1):
        for yy, zz in ((-.6, 1.6), (1.15, 1.35)):
            for q in range(9): t = q / 8; b((s * (.46 - .04 * t), yy + .06 * math.sin(t * 5), zz * (1 - t) + .16), .36 - .13 * t if q < 8 else .27)
        for q in range(5): b((s * (.5 + .07 * q), -1.28 + .02 * q, 2.62 - .09 * q), .15, (.5, 1, 1.1))
    for q in range(22):
        t = q / 21; b((0, -2.02 - .38 * math.sin(t * 2.2) + .35 * max(0, t - .75) * -2.2, 2.25 - 2.05 * t + .55 * max(0, t - .8) * 1.6), .24 * (1 - t) + .075)
    bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in B]; bpy.context.view_layer.objects.active = B[0]; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); bpy.ops.object.join(); o = bpy.context.object
    m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = .06 * k; s = o.modifiers.new("s", "SMOOTH"); s.iterations = 6; s.factor = .6; bpy.ops.object.modifier_apply(modifier="r"); bpy.ops.object.modifier_apply(modifier="s"); o.data.materials.clear(); o.data.materials.append(cuir("#2a1c13", "#4a3424", .4))
    for p in o.data.polygons: p.use_smooth = True
    iv = N("ivoire"); p = iv.n("BsdfPrincipled"); iv.l(p.outputs[0], iv.out.inputs[0]); co = iv.n("TexCoord").outputs["Object"]; iv.l(iv.rampe(iv.bruit(3, 6, co), (.35, lin("#8c7a58")), (.65, lin("#d8ccae"))), p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .4; D = []
    for s_ in (-1, 1):
        pts = [(s_ * (.24 + .62 * math.sin(t * 2.3)) * k, (-1.85 - 1.55 * math.sin(t * 1.9)) * k, (2.12 - 1.35 * math.sin(t * 2.0) + 1.25 * t * t) * k) for t in np.linspace(0, 1.12, 22)]; D.append(tube(pts, [(.115 * (1 - t) ** .7 + .012) * k for t in np.linspace(0, 1, 22)], iv.m, o))
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.035 * k, location=Vector((s_ * .43, -1.78, 2.68)) * k); e = bpy.context.object; e.data.materials.append(oeil("#2a1a0c")); e.parent = o; D.append(e)
    P0 = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", P0); P0 = P0.reshape(-1, 3); D0 = [np.array([v.co for v in d.data.vertices]) @ np.array(d.matrix_local)[:3, :3].T + np.array(d.matrix_local)[:3, 3] for d in D]
    for d in D: d.matrix_local = Matrix.Identity(4)
    o.location = (x, y, z); o.rotation_euler = (0, 0, cap)
    dens = lambda C: .5 + (np.abs(C[:, 2] - z) > 1.0 * k) * 1.
    F = Poils(o, poils, long_ * k, poil("#2e1d12", "#7d5a3a", .55), np.random.default_rng(graine), poids=dens, couche=(0, 0, -1), couchage=.88, boucle=.35, ray=ray, segs=5, meches=poils // 45); F.l = F.l * np.clip(.35 + .5 * (F._racines()[0][:, 2] - z) / k, .25, 1.25)
    def rx(P, c, a): s_, c_ = np.sin(a), np.cos(a); q = P - c; return np.stack([q[:, 0], q[:, 1] * c_ - q[:, 2] * s_, q[:, 1] * s_ + q[:, 2] * c_], 1) + c
    def tete(P, a, b_, t):
        w = np.clip((-P[:, 1] / k - .95) / .6, 0, 1); w = w * w * (3 - 2 * w); Q = rx(P, np.array((0, -1.0, 2.5)) * k, a * w); tr = np.clip((-P[:, 1] / k - 1.75) / .3, 0, 1) * np.clip((2.2 - P[:, 2] / k) / 1.8, 0, 1); Q[:, 0] += w * b_ * (-P[:, 1] - k) + 0; Q[:, 0] += tr * .22 * k * np.sin(t * 1.1 + graine - P[:, 2] * .8); return Q
    def anime(t, marche=1.):
        ph = t * 1.5 + graine * 1.7; a, b_ = .07 * math.sin(ph * 1.0), .10 * math.sin(t * .4 + graine); Q = P0.copy(); z_ = P0[:, 2] / k; bas = np.clip((1.55 - z_) / 1.3, 0, 1)
        for sx, av, d in ((-1, 1, 0), (1, 1, math.pi), (-1, -1, math.pi * 1.45), (1, -1, math.pi * .45)):
            m_ = (P0[:, 0] * sx > 0) & ((P0[:, 1] < .25 * k) == (av > 0)) & (P0[:, 1] > -1.25 * k); q = math.sin(ph + d); Q[m_, 1] -= (bas[m_] * .34 * q * marche) * k; Q[m_, 2] += np.clip(math.cos(ph + d), 0, 1) * .16 * marche * k * bas[m_] ** 2
        Q[:, 2] += .025 * k * math.sin(ph * 2) * marche * (1 - bas); o.data.vertices.foreach_set("co", tete(Q, a, b_, t).astype(np.float32).ravel()); o.data.update()
        for d, p in zip(D, D0): d.data.vertices.foreach_set("co", tete(p, a, b_, t).astype(np.float32).ravel()); d.data.update()
        bpy.context.view_layer.update(); F.maj()
    anime.objet = o; return anime
