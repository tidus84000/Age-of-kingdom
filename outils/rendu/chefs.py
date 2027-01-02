#!/usr/bin/env python3
"""Portraits des six dirigeants (personnages de fiction).  python3 chefs.py [chine,japon]"""
import sys
from base import *


def pinceau(pts, r, m, n=8):
    for a, b in zip(pts, pts[1:]): cylindre(a, b, r, m, n=max(n, 16 if r > .04 else n)); boule(*b, r, m, n=3 if r > .04 else 1)


def coque(m, x0=-.02, z0=.05, r=.53, bas=-.1, front=.2, bosse=.06, gr=1, sx=1.0, sy=1.0, sz=1.05):
    """Chevelure : la calotte derrière le front."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1); from mathutils import noise
    vs = [v.co.copy() for v in bm.verts]; g = lambda p: not (p.x > .30 and p.z < front + .25 * abs(p.y)) and p.z > bas - .5 * (p.x < .1)
    fs = [tuple(v.index for v in f.verts) for f in bm.faces if all(g(v.co) for v in f.verts)]; bm.free()
    ps = [p * (1 + bosse * noise.noise(Vector((p.x * 3, p.y * 9, p.z * 2 + gr)))) for p in vs]
    o = objet([V(x0 + p.x * r * sx, p.y * r * sy, z0 + p.z * r * sz) for p in ps], fs, m, True); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .06; return o


def visage(peau, yeux="#4a2f1c", sourcils="#2a1c14", levres="#a85848", femme=False, age=0, sourire=.03, fendus=0):
    p = mat(peau, .55, .05, 5, .04); bl = mat("#f6f2ea", .25, .02, 5, 0); s = mat(sourcils, .9, .2, 20, .3)
    boule(0, 0, 0, .46, p, .98, .86 if femme else .90, 1.1, 4); boule(.06, 0, -.24, .33, p, .95, .84 if femme else .98, .85, 4)
    cylindre((-.06, 0, -.75), (-.02, 0, -.3), .19 if femme else .24, p, n=24)
    boule(.45, 0, -.05, .06, p, 1.1, .85, 1.0, 3); cylindre((.41, 0, .12), (.465, 0, -.04), .032, p, .048, 12)
    for c in (-1, 1):
        boule(-.02, c * .42, -.03, .1, p, .6, .45, 1.1, 3)
        boule(.385, c * .165, .065, .078, bl, .6, 1.0, .72 - fendus, 3); boule(.425, c * .16, .063, .043, mat(yeux, .2, .2, 30, 0), .45, 1, 1, 3); boule(.445, c * .158, .063, .022, mat("#0d0a08", .1), .4, 1, 1, 2); boule(.455, c * .158 - .014, .08, .009, mat("#ffffff", lueur=2), 1, 1, 1, 1)
        pau = [(.435 - .05 * abs(t), c * .165 + t * .085, .112 - fendus * .045 - .035 * t * t + (.012 * t * c if femme else 0)) for t in (-1, -.5, 0, .5, 1)]; pinceau(pau, .012 if femme else .009, mat("#2a1a14", .8) if femme else p, 6)
        pinceau([(.45 - .045 * abs(t) ** 1.5, c * .17 + t * .1 * c, .20 + .022 * (1 - t * t) - .012 * t) for t in (-1, -.5, 0, .5, 1)], .016 if femme else .026, s)
        if femme: boule(.33, c * .24, -.12, .07, mat("#e0a184", .7, .05, 5, 0), .25, 1, .8, 3)
        if age: pinceau([(.40, c * .15, -.10), (.38, c * .19, -.17), (.37, c * .19, -.24)], .007, mat("#8a5a44", .9), 6)
    l = mat(levres, .45, .08, 9, .02)
    pinceau([(.43 - .30 * t * t, t * .13 / .5 * .5 * 2 * .5, -.235 + sourire * (abs(t) * 2) ** 2) for t in (-.5, -.3, -.12, 0, .12, .3, .5)], .022 if femme else .015, l)


def buste(m, col=None, epaules=None, large=.78):
    tour_de([(large * 1.02, -1.5), (large, -1.05), (large * .86, -.82), (large * .5, -.66), (.24, -.58)], m, -.05, 0, 0, 40, k=1.0).scale = (.62, 1, 1)
    if col: tour_de([(.31, -.70), (.29, -.56), (.24, -.52), (.23, -.6)], col, -.04, 0, 0, 30)
    if epaules:
        for c in (-1, 1): boule(-.05, c * large * .82, -.92, .24, epaules, .9, 1, .8, 3)


def or_(): return mat("#e3b655", .28, .1, 12, .06, .9)
def tissu(c): return mat(c, .9, .14, 24, .15)


def europe():
    visage("#e2b594", "#4f7a9a", "#7a4a24", femme=True); ch = mat("#9a5a28", .6, .35, 14, .35, etire=(1, 6, 1)); coque(ch, front=.32)
    for c in (-1, 1): pinceau([(.12, c * .42, .15), (.14, c * .47, -.2), (.16, c * .45, -.55), (.24, c * .40, -.85)], .085, ch, 10); [tour_de([(.095, 0), (.095, .03)], or_(), .15, c * .46, z, 14) for z in (-.42,)]
    buste(tissu("#2f4f8a"), or_()); pinceau([(.30, -.26, -.62), (.45, 0, -.98), (.30, .26, -.62)], .03, or_())
    o = or_(); tour_de([(.49, 0), (.50, .09), (.48, .09), (.47, .0)], o, -.03, 0, .30, 40, k=.92)
    for k in range(9): t = k * 2 * math.pi / 9; cylindre((-.03 + .49 * math.cos(t), .45 * math.sin(t), .37), (-.03 + .50 * math.cos(t), .46 * math.sin(t), .53 if k % 9 == 0 else .47), .045, o, .008, 6)
    boule(.465, 0, .35, .035, mat("#3f7fe0", .1, .1, 5, 0, .1, .4), n=3); boule(.42, 0, -.74, .05, mat("#b83a3a", .15, .1, 5, 0, 0, .3), n=3)


def etats_unis():
    visage("#d9a27c", "#5a7a4a", "#8a6a3c", age=1, sourire=.05); po = mat("#a57f48", .85, .35, 18, .5); coque(po, front=.42, bas=.0)
    pinceau([(.44 - .22 * abs(t) ** 2, t * .2, -.165 - .07 * abs(t)) for t in (-1, -.7, -.35, 0, .35, .7, 1)], .04, po)
    buste(tissu("#7a5434"), None); tour_de([(.36, -.78), (.33, -.60), (.25, -.54), (.24, -.62)], tissu("#b83a30"), -.02, 0, 0, 26); boule(.33, 0, -.72, .08, tissu("#b83a30"), 1, 1, .8, 2, .2)
    for c in (-1, 1): pinceau([(.40, c * .16, -.72), (.44, c * .24, -1.4)], .05, tissu("#5d3d24"))
    f = tissu("#c2a271"); tour_de([(.50, 0), (.47, .2), (.40, .40), (.30, .44), (.05, .40)], f, -.03, 0, .30, 36); tour_de([(.505, .0), (.50, .09)], tissu("#4a2f1c"), -.03, 0, .30, 36)
    n = 40; vs = [V(-.03 + r * math.cos(t) * .98, r * math.sin(t), .32 + (.17 * abs(math.sin(t)) ** 3 - .05 * math.cos(t)) * (r > .6)) for r in (.45, .86) for t in [2 * math.pi * i / n for i in range(n)]]; o = objet(vs, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], f, True); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .03
    boule(.45, c * -.30, -1.02, .07, or_(), .4, 1, 1, 2)


def russie():
    visage("#e4b99c", "#5d83a0", "#b9b3a8", age=1, sourire=.01); ba = mat("#e6dac4", .95, .2, 14, .5); l = []
    for k in range(5200):
        y = random.uniform(-.36, .36); z = random.uniform(-.62, -.13); x = .36 - 1.0 * y * y + random.uniform(-.03, .05) - .16 * (z + .4) ** 2
        if abs(y) < .13 and -.27 < z < -.20: continue
        if z > -.22 and abs(y) < .20 and not (-.20 < z < -.14): continue
        l.append(((x, y, z), (x + random.uniform(.01, .06), y + random.gauss(0, .02), z - random.uniform(.08, .17)), .022))
    brins(l, ba); boule(.17, 0, -.42, .29, ba, .8, 1.0, 1.1, 3, .1)
    fo = mat("#6b4a33", .98, .35, 30, .6); buste(tissu("#7a2f2c"), None, None, .84); g = []
    for t in np.linspace(0, 6.283, 900): r = random.uniform(.34, .60); p = (-.04 + r * math.cos(t) * .8, r * math.sin(t) * 1.05, -.62 - (r - .34) * .7); g.append((p, (p[0] + .10 * math.cos(t), p[1] + .10 * math.sin(t), p[2] - random.uniform(.02, .12)), .035))
    tour_de([(.62, -.90), (.58, -.70), (.36, -.58), (.26, -.62)], fo, -.04, 0, 0, 30); brins(g, fo)
    tour_de([(.52, 0), (.55, .14), (.52, .30), (.40, .36), (.05, .37)], fo, -.04, 0, .26, 36); h = []
    for _ in range(3600): t = random.uniform(0, 6.283); z = random.uniform(.24, .60); p = (-.04 + .54 * math.cos(t), .54 * math.sin(t), z); h.append((p, (p[0] + .08 * math.cos(t), p[1] + .08 * math.sin(t), z + random.uniform(-.07, .05)), .03))
    brins(h, fo); boule(.55, 0, .42, .055, or_(), .5, 1, 1, 2)
    for c in (-1, 1): boule(-.02, c * .46, .06, .13, fo, .9, .5, 1.5, 3, .1)


def chine():
    visage("#ecc4a0", "#2b1a10", "#1c1410", femme=True, fendus=.16, levres="#b8433c"); no = mat("#17120f", .32, .3, 14, .12, etire=(1, 6, 1)); coque(no, front=.36)
    boule(-.08, 0, .56, .21, no, 1, 1.15, .8, 3); boule(-.12, 0, .74, .13, no, 1, 1.1, .8, 3); o = or_()
    for c in (-1, 1): cylindre((-.08, c * .16, .60), (-.06, c * .52, .70), .014, o); boule(-.06, c * .53, .705, .04, mat("#d8432f", .3), n=2); pinceau([(-.06, c * .53, .68), (-.05, c * .53, .52)], .008, o); boule(-.05, c * .53, .50, .025, o, n=2); pinceau([(.10, c * .43, .1), (.13, c * .45, -.12), (.14, c * .43, -.32)], .035, no)
    tour_de([(.2, 0), (.24, .05), (.2, .12)], o, -.06, 0, .47, 24); boule(.14, 0, .56, .05, mat("#3fa37c", .15, .2, 9, 0, .1), .6, 1, 1, 3)
    r = tissu("#b32d27"); buste(r, None, o, .76); tour_de([(.33, -.74), (.29, -.55), (.24, -.50), (.23, -.6)], o, -.04, 0, 0, 30)
    pinceau([(.32, -.22, -.62), (.44, .02, -.95), (.46, .1, -1.4)], .035, o); [boule(.41, c, z, .05, o, .4, 1, 1, 2) for c, z in ((-.28, -1.05), (.3, -1.02))]


def inde():
    visage("#b27a4e", "#2b1a10", "#17110d", age=0, sourire=.045); no = mat("#17120f", .85, .3, 22, .5); l = []
    for k in range(3400):
        y = random.uniform(-.38, .38); z = random.uniform(-.46, .0)
        if (abs(y) < .27 and z > -.20) or (abs(y) < .15 and -.275 < z < -.2): continue
        x = .385 - 1.25 * y * y - .5 * max(0, -.3 - z); l.append(((x, y, z), (x + .02, y * 1.02, z - .06), .02))
    brins(l, no); pinceau([(.45 - .5 * t * t, t * .22, -.185 + .055 * abs(t * 1.0) ** 3 * 2) for t in (-1, -.75, -.4, 0, .4, .75, 1)], .026, no)
    boule(.41, 0, .24, .02, mat("#c8402c"), .5, 1, 1.5, 2); s = tissu("#e08a2c"); b = tissu("#c86f1e"); o = or_()
    for k in range(6): z = .27 + k * .085; r = .52 + .06 * math.sin(k * .75 + .4) - .012 * k * k * .5; a = tour_de([(r - .07, -.03), (r, .02), (r + .005, .06), (r - .07, .12)], s if k % 2 == 0 else b, -.04, 0, 0, 40); a.location = V(0, 0, z); a.rotation_euler = ((.14 if k % 2 else -.14), .10, 0)
    boule(-.05, 0, .70, .33, s, 1, 1, .45, 3); boule(.52, 0, .48, .075, mat("#2f9f7c", .12, .2, 9, 0, .1, .2), .5, .9, 1.2, 3); tour_de([(.1, 0), (.1, .02)], o, .0, 0, 0, 4).location = V(-9, 0, 0)
    for k in range(9): t = (k - 4) * .13; pinceau([(.53, 0, .55), (.50, t * .6, .72 + .1 * math.cos(t * 2)), (.46, t * 1.1, .86 + .1 * math.cos(t * 3))], .014, o if k % 2 == 0 else mat("#f6f0e2", .6))
    buste(tissu("#f0e6d2"), o); 
    for z, r in ((-.78, .34), (-.88, .42)): [boule(-.02 + r * math.cos(t) * 1.02, r * math.sin(t), z - .06 * math.cos(t), .033, mat("#f6f0e2", .25), n=2) for t in np.linspace(-1.3, 1.3, 13)]


def japon():
    visage("#efc9a8", "#2b1a10", "#1c1410", femme=True, fendus=.14, sourire=.012, levres="#b0504a"); no = mat("#1a1512", .3, .3, 14, .12, etire=(1, 6, 1)); coque(no, front=.22, bas=-.3)
    for c in (-1, 1): pinceau([(.14, c * .42, .12), (.16, c * .445, -.18), (.14, c * .43, -.46)], .06, no)
    pinceau([(-.40, 0, .42), (-.55, .03, .66), (-.66, .12, .40), (-.64, .3, -.1), (-.5, .5, -.5)], .11, no); tour_de([(.13, 0), (.13, .08)], mat("#c8402c", .6), -.5, .01, .48, 16)
    w = tissu("#e9e4da"); ba = [(-.03 + .50 * math.cos(t), .455 * math.sin(t), .265) for t in np.linspace(0, 6.283, 30)]; pinceau(ba, .035, w); boule(.475, 0, .27, .05, mat("#c8402c", .5), .4, 1, 1, 3)
    k = tissu("#5d3f7c"); buste(k, None, mat("#2a2530", .35, .1, 8, .08, .5), .76)
    pinceau([(.10, .36, -.56), (.30, .20, -.74), (.47, -.06, -1.10), (.50, -.12, -1.4)], .06, tissu("#c9b8dc")); pinceau([(.10, -.36, -.56), (.30, -.20, -.74), (.47, .06, -1.10), (.50, .16, -1.4)], .065, w)
    pinceau([(-.30, -.45, -.95), (-.34, -.62, -.05)], .05, mat("#23202a", .5)); tour_de([(.10, 0), (.10, .03)], or_(), -.33, -.60, -.14, 14)


if __name__ == "__main__":
    for n in (sys.argv[1].split(",") if len(sys.argv) > 1 else ("europe", "etats_unis", "russie", "chine", "inde", "japon")):
        random.seed(4); neuf(); sc = bpy.context.scene; sc.cycles.samples = 48; globals()[n]()
        sc.render.resolution_x = sc.render.resolution_y = 320; cam = sc.camera; cam.data.ortho_scale = V(1, 0, 0).length * 2.05
        for e, d, c in ((2.6, V(6, 1.0, 1.6), (1, .90, .80)), (1.0, V(3, 6, 1), (1, .85, .7))):
            q = bpy.data.lights.new("d", "SUN"); q.energy = e; q.color = c; q.angle = .5; o = bpy.data.objects.new("d", q); sc.collection.objects.link(o); o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        a, b = V(6, 1.9, .9), V(0, 0, -.12); cam.location = a; cam.rotation_euler = (b - a).to_track_quat("-Z", "Y").to_euler()
        im, _ = rendre(); ecrire("chef_" + n, im); fiche("chef_" + n, [160, 160, 80, 80, 1, 1])
