#!/usr/bin/env python3
"""Animaux abattus, du corps couché aux derniers os. Images : 0 intact, 1 peau ouverte, 2 côtes et quartiers, 3 squelette, 4 os épars."""
import sys
from base import *
from unites import *
import faune
import especes as E

# modèle, échelle d'affichage, agrandissement interne, hauteur du dos, rayon, demi-épaisseur, pattes (avant, arrière), écart, hauteur des pattes, largeur d'image
B = {
    "biche": (faune.biche, 1.05, 1.0, .54, .145, .115, (.2, -.22), .075, .46, 150),
    "cerf": (faune.cerf, 1.05, 1.13, .54, .145, .115, (.2, -.22), .075, .46, 176),
    "sanglier": (faune.sanglier, 1.1, 1.0, .385, .165, .14, (.17, -.19), .085, .28, 140),
    "bison": (faune.bison, 1.1, 1.0, .6, .25, .21, (.27, -.32), .13, .4, 206),
    "lapin": (faune.lapin, 1.05, 1.35, .118, .08, .07, (.08, -.07), .04, .08, 84),
    "castor": (faune.castor, 1.1, 1.2, .148, .108, .1, (.11, -.1), .07, .1, 110),
    "oie": (faune.oie, 1.05, 1.25, .155, .085, .078, (.09, -.09), .035, .1, 104),
    "rhinolaineux": (E.rhinolaineux, 1.12, 1.0, .60, .28, .26, (.32, -.36), .17, .38, 256), "aurochs": (E.aurochs, 1.1, 1.0, .64, .22, .19, (.30, -.34), .13, .46, 226),
    "megaceros": (E.megaceros, 1.05, 1.38, .53, .145, .125, (.2, -.22), .085, .46, 236), "ours_cavernes": (E.ours_cavernes, 1.05, 1.48, .41, .19, .18, (.2, -.24), .12, .27, 214), "ours_brun": (E.ours_brun, 1.05, 1.16, .41, .19, .18, (.2, -.24), .12, .27, 172),
    "loup": (E.loup, 1.05, 1.28, .32, .10, .085, (.16, -.18), .06, .27, 156), "goupil": (E.goupil, 1.05, .92, .26, .10, .085, (.16, -.18), .06, .21, 118), "raton": (E.raton, 1.05, .90, .20, .10, .10, (.16, -.18), .075, .15, 108),
    "tigre_bengale": (E.tigre_bengale, 1.05, 1.22, .385, .125, .11, (.22, -.24), .085, .32, 186), "panda": (E.panda, 1.05, 1.0, .41, .19, .18, (.2, -.24), .12, .27, 154), "macaque": (lambda r, i: E.macaque(r, 1), 1.05, 1.22, .235, .082, .075, (.11, -.12), .055, .20, 112),
    "renne": (E.renne, 1.05, 1.02, .49, .145, .13, (.2, -.22), .085, .42, 170), "chamois": (E.chamois, 1.05, .84, .49, .145, .115, (.2, -.22), .075, .42, 136), "cygne": (E.cygne, 1.05, 1.5, .16, .095, .09, (.09, -.09), .035, .10, 136),
    "faisan": (E.faisan, 1.05, 1.18, .175, .085, .08, (.09, -.09), .035, .11, 122), "paon": (lambda r, i: E.paon(r, 1), 1.05, 1.38, .205, .085, .08, (.09, -.09), .035, .14, 176), "dindon": (lambda r, i: E.dindon(r, 0), 1.05, 1.5, .185, .085, .08, (.09, -.09), .035, .12, 136),
    "mammouth": (mammouth, 1.0, 1.0, .88, .39, .36, (.34, -.38), .2, .62, 290),
}


def os_(a, b, r, m, parent):
    """Un os long et ses deux têtes."""
    cylindre(a, b, r, m, r * .85, 8, parent)
    for p in (a, b): boule(*p, r * 1.7, m, n=2, parent=parent)


def morceau(x, y, t, a, vi, gr, iv, parent):
    """Un quartier de viande posé sur la peau, avec son os."""
    o = vide(x, y, t * .55, parent); o.rotation_euler = (0, 0, a)
    boule(0, 0, 0, t, gr, 1.35, .9, .58, 3, .08, parent=o); boule(.12 * t, 0, .12 * t, t * .93, vi, 1.28, .84, .56, 3, .06, parent=o)
    os_((-t * 1.1, 0, 0), (-t * 1.9, 0, .1 * t), t * .15, iv, o)


def peau_etalee(r, x, y, a, b, poil, dedans, graine):
    """La dépouille retournée : le cuir clair dessus, le poil qui dépasse au bord."""
    random.seed(graine); n = 40
    def bord(k, q, z): t = 2 * math.pi * k / n; w = 1 + .13 * math.sin(3 * t + graine) + .09 * math.sin(5 * t + 1); return V(x + a * q * w * math.cos(t), y + b * q * w * math.sin(t), z + .012 * math.sin(4 * t))
    for m, q, z in ((poil, 1.0, .012), (dedans, .9, .024)):
        objet([V(x, y, z + .012)] + [bord(k, q, z) for k in range(n)], [(0, k + 1, (k + 1) % n + 1) for k in range(n)], m, True, 0, r)


def poser(nom, etape, r):
    faire, _, K, zc, R, w, xs, y, h, _l = B[nom]
    random.seed(3); np.random.seed(3)
    vi = mat("#7d2f27", .6, .3, 13, .3); vf = mat("#8f4335", .6, .3, 16, .2); gr = mat("#e2c3a0", .6, .15, 12, .2); iv = mat("#e9dfc6", .6, .12, 16, .2); vieux = mat("#cfc3a6", .8, .2, 14, .3); noir = mat("#241a14", .9)
    couche = vide(0, -zc * K * .75, w * K * (.62 if etape == 3 else .8), r); couche.rotation_euler = (math.pi / 2 - .12, 0, 0)  # sur le flanc, dos vers nous, pattes vers le fond
    avant = set(bpy.data.objects); tete0 = None
    if etape <= 3:
        faire(couche, 0)
        neufs = [o for o in bpy.data.objects if o not in avant]
        c = [o for o in neufs if o.parent == couche][0]
        tetes = [o for o in neufs if o.type == "EMPTY" and o.parent == c]
        def de_tete(o):
            while o is not None:
                if o in tetes: return True
                o = o.parent
            return False
        cornes = {mat("#d9c6a0", .7, .1, 20, .3), mat("#cdbd9c", .5), mat("#efe6d0", .45, .08, 9, .05), mat("#f2ead6", .4)}
        if etape >= 2:
            for o in neufs:
                if o.type != "MESH": continue
                if not de_tete(o) or (etape == 3 and not (o.data.materials and o.data.materials[0] in cornes)): bpy.data.objects.remove(o)
        tete0 = tetes[0] if tetes else None
    e = vide(0, 0, 0, couche); e.scale = (K,) * 3  # repère de l'animal debout ; -y regarde le ciel, +z vient vers nous
    poil = {"biche": "#a5703f", "cerf": "#8a5a34", "sanglier": "#3f3128", "bison": "#4a2f1c", "lapin": "#a08467", "castor": "#5b3a22", "oie": "#e9e4da", "rhinolaineux": "#5f4029", "aurochs": "#2c1f18", "megaceros": "#7d5535", "ours_cavernes": "#4b3626", "ours_brun": "#5e3d25", "loup": "#6e6a66", "goupil": "#c1602a", "raton": "#77706a", "tigre_bengale": "#d17a26", "panda": "#f1eee6", "macaque": "#8c7a66", "renne": "#75675a", "chamois": "#9b6d42", "cygne": "#f7f5f0", "faisan": "#a8541f", "paon": "#1c47a8", "dindon": "#3a2b20", "mammouth": "#5d3b26"}[nom]
    long = xs[0] - xs[1]; av = R * K * .75; ep = {"rhinolaineux": .09, "ours_cavernes": .04, "ours_brun": .04, "cygne": .03, "mammouth": .1, "bison": .05, "oie": .03}.get(nom, .022) / K  # épaisseur du pelage
    dedans = mat("#d3a78c", .7, .2, 9, .25)
    if etape in (1, 2) and nom not in ("lapin", "oie", "cygne", "faisan", "paon", "dindon"):
        k = (.62, .92)[etape - 1]; peau_etalee(r, .04, av * .45 + R * K * (.75, 1.15)[etape - 1], long * K * k * 1.05, R * K * k * 1.75, mat(poil, .95, .3, 18, .4), dedans, 2)
    if etape == 1:
        boule(-.01, -w * .3 - ep, zc - R * .05, 1, gr, long * .58, w * .8, R * .86, 4, .06, parent=e); boule(-.01, -w * .36 - ep, zc - R * .02, 1, vi, long * .53, w * .8, R * .78, 4, .06, parent=e)
        for q in range(5):
            x = -.1 * long + (q - 1.6) * long * .15; segments([(x, -w * 1.02 - ep, zc + R * .45), (x + .01, -w * 1.15 - ep, zc + R * .05), (x + .015, -w * 1.02 - ep, zc - R * .4)], [R * .035] * 3, gr, e)
    if etape in (2, 3):
        ch = etape == 2; o_ = iv if ch else vieux
        if ch: boule(0, w * .1, zc - R * .02, 1, vi, long * .52, w * .72, R * .72, 4, .1, parent=e); boule(xs[1] * .95, 0, zc, 1, vf, long * .2, w * .8, R * .75, 3, .1, parent=e)
        dos = [(xs[1] * 1.25, 0, zc + R * .55), (xs[1] * .4, 0, zc + R * .78), (xs[0] * .5, 0, zc + R * .82), (xs[0] * 1.2, 0, zc + R * .75)]; segments(dos, [R * .1] * 4, o_, e)
        for q in range(9): t = q / 8; x = dos[0][0] * (1 - t) + dos[3][0] * t; cylindre((x, 0, zc + R * .74), (x - R * .08, 0, zc + R * 1.05), R * .05, o_, R * .02, 6, e)
        for q in range(7):
            x = xs[1] * .35 + q * long * .125; l = 1 - .25 * abs(q - 3) / 3
            for s in (-1, 1): segments([(x, 0, zc + R * .8), (x - .01, s * w * .8 * l, zc + R * .5), (x + .01, s * w * 1.02 * l, zc - R * .05), (x + R * .12, s * w * .55 * l, zc - R * .72 * l)], [R * .055, R * .06, R * .052, R * .035], o_, e)
        boule(xs[1] * 1.05, 0, zc + R * .4, R * .3, o_, 1.1, 1.3, .7, 3, .15, parent=e)
        for x, s in ((xs[0], -1), (xs[0], 1), (xs[1], -1), (xs[1], 1)):
            if ch and x == xs[1] and s == 1: continue
            g = (x + (.04 if x > 0 else -.05) * h, s * y, h * .52); a = (x, s * y, max(h, zc - R * .5)); f = (x + .06 * h * s, s * y, .03)
            if ch: segments([a, g], [R * .3, R * .15], vf, e); segments([g, f], [R * .13, R * .1], mat(poil, .95, .3, 18, .4), e)
            else: os_(a, g, R * .075, o_, e); os_(g, f, R * .06, o_, e)
        if not ch:
            for q in range(5): boule(random.uniform(xs[1], xs[0] * .7), random.uniform(-.2, .5) * w, zc + random.uniform(-.3, .6) * R, R * random.uniform(.1, .19), mat("#6e2a22", .8, .3, 14, .3), 1.6, .8, .7, 2, .2, parent=e)
        if tete0 is not None:
            p = tuple(tete0.location); p = (p[0], -p[1], p[2])
            K2 = 1.0
            segments([(xs[0] * 1.15, 0, zc + R * .5), ((xs[0] * 1.15 + p[0]) / 2, 0, (zc + R * .5 + p[2]) / 2 + R * .1), p], [R * (.36 if ch else .1), R * (.3 if ch else .09), R * (.22 if ch else .08)], vf if ch else o_, e)
            if not ch:  # le crâne
                t = tete0; q = {"rhinolaineux": .19, "aurochs": .11, "ours_cavernes": .11, "ours_brun": .11, "panda": .11, "tigre_bengale": .09, "macaque": .06, "mammouth": .27, "bison": .135, "sanglier": .1, "lapin": .045, "castor": .06}.get(nom, .062)
                boule(0, 0, 0, q, o_, 1.1, .85, .9, 3, .05, parent=t); segments([(q * .6, 0, -q * .15), (q * 2.3, 0, -q * .75)], [q * .62, q * .34], o_, t)
                for s in (-1, 1): boule(q * .72, s * q * .6, q * .18, q * .24, noir, 1, .6, 1, 2, parent=t)
                boule(q * 2.45, 0, -q * .72, q * .2, noir, .7, .8, .7, 2, parent=t)
        elif not ch: boule(xs[0] * 1.9, 0, zc + R * 1.4, R * .35, o_, 1.4, .9, .9, 3, parent=e)
    if etape == 2:
        for q, (x, yy, a) in enumerate(((-.5, 1.0, .4), (-.05, 1.35, 1.9), (.42, 1.05, 2.9))):
            morceau(.04 + x * long * K, av * .45 + R * K * yy, R * K * (.4, .33, .36)[q], a, vf if q % 2 else vi, gr, iv, r)
    if etape == 4:
        k = R * K; l = long * K
        for q in range(6): t = -.5 + q * .2; os_((t * l, -.1 * k + .06 * k * (q % 2), .1 * k), (t * l + .1 * l, -.05 * k, .12 * k), .085 * k, vieux, r)
        for q, (x, yy, a) in enumerate(((-.3, .3, .9), (-.08, .5, 1.3), (.12, .28, .7), (.3, .5, 1.6))): segments([(x * l, yy * k, .06 * k), (x * l + .35 * k * math.cos(a), yy * k + .35 * k * math.sin(a), .3 * k), (x * l + .8 * k * math.cos(a), yy * k + .75 * k * math.sin(a), .08 * k)], [.055 * k, .055 * k, .03 * k], vieux, r)
        os_((-.75 * l, .6 * k, .08 * k), (-.45 * l, 1.05 * k, .08 * k), .08 * k, vieux, r); os_((.25 * l, 1.15 * k, .08 * k), (.62 * l, .95 * k, .08 * k), .075 * k, vieux, r)
        t = vide(.85 * l, .1 * k, .26 * k, r); t.rotation_euler = (.35, .1, -.5); q = k * (.55 if nom in ("mammouth", "bison") else .45)
        boule(0, 0, 0, q, vieux, 1.1, .85, .85, 3, .05, parent=t); segments([(q * .6, 0, -q * .1), (q * 2.1, 0, -q * .45)], [q * .6, q * .32], vieux, t)
        for s in (-1, 1): boule(q * .72, s * q * .6, q * .2, q * .24, noir, 1, .6, 1, 2, parent=t)
        if nom == "mammouth":
            for s in (-1, 1): segments([(q * 1.2, s * q * .5, -q * .3), (q * 2.6, s * q * 1.0, -q * .35), (q * 3.8, s * q * .7, q * .25), (q * 4.1, s * q * .2, q * .9)], [.14 * k, .12 * k, .08 * k, .02 * k], mat("#efe6d0", .45, .08, 9, .05), t)
        if nom == "cerf":
            for s in (-1, 1): segments([(0, s * q * .5, q * .7), (-q * .8, s * q * 1.7, q * 2.0), (-q * .3, s * q * 2.6, q * 3.2)], [.1 * k, .08 * k, .03 * k], mat("#d9c6a0", .7, .1, 20, .3), t)
        if nom == "bison":
            for s in (-1, 1): segments([(0, s * q * .7, q * .4), (q * .1, s * q * 1.35, q * .5), (q * .2, s * q * 1.5, q * 1.1)], [.12 * k, .09 * k, .02 * k], mat("#cdbd9c", .5), t)


if __name__ == "__main__":
    for nom in (sys.argv[1].split(",") if len(sys.argv) > 1 else B):
        w = B[nom][-1]; h = int(w * .8) // 2 * 2; ax, ay = w // 2, int(h * .56)
        im0 = np.zeros((h * S, w * S * 5, 4), np.float32)
        for k in range(5):
            neuf(); bpy.context.scene.cycles.samples = 28; ombre_sol(8)
            r = vide(); r.scale = (B[nom][1],) * 3; r.rotation_euler = (0, 0, math.pi / 4 + .32); poser(nom, k, r); cadrer(w, h, ax, ay)
            im0[:, k * w * S:(k + 1) * w * S] = rendre()[0]
        ecrire("carcasse_" + nom, im0); fiche("carcasse_" + nom, [w, h, ax, ay, 5, 1])
