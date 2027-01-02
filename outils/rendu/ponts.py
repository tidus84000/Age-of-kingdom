#!/usr/bin/env python3
"""Travées de pont des six époques.  python3 ponts.py [palier] [pièces]

Pièces du tablier : m milieu, a montée, b descente, p plat (traversée d'une ou deux cases) ;
l, k, u : tablier bas d'un pont-levis, partie mobile baissée, partie mobile levée.
Pièces hautes, devant ou derrière les passants : y pylône, t tours du pont-levis, v tablier dressé.
"""
import sys
from base import *
import batiments as B

H = .42      # hauteur du tablier au milieu d'un grand pont ; voir Monde.PONT_H
BAS = .10
W = .66
AXE = "x"



def P(u, v, z=0): return (u, v, z) if AXE == "x" else (v, u, z)
def bt(u, v, z, l, w, h, m, bi=.008): return boite(*P(u, v)[:2], z, *((l, w) if AXE == "x" else (w, l)), h, m, bi)
def tige(a, b, r, m, n=8, r2=None): return cylindre(P(*a), P(*b), r, m, r2, n)


def dalle(z0, z1, ep, w, m, v=0, u0=-.5, u1=.5):
    """Plaque qui peut monter d'un bout à l'autre."""
    vs = []
    for dz in (-ep, 0):
        for u, z in ((u0, z0), (u1, z1)):
            for s in (-1, 1): vs.append(V(*P(u, v + s * w / 2, z + dz)))
    return objet(vs, [(0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)], m)


def planches(z0, z1, m, w, nb=9):
    for i in range(nb):
        u = -.5 + (i + .5) / nb; z = z0 + (z1 - z0) * (u + .5) + random.uniform(-.006, .006)
        bt(u, random.uniform(-.012, .012), z - .035, 1 / nb - .012, w + random.uniform(-.03, .03), .035, m, .004)


def arche(z0, z1, m, w=W):
    """Voûte de pierre : deux joues percées et l'intrados."""
    n = 14; e = lambda u: z0 + (z1 - z0) * (u + .5) - .05
    r = .37; haut = lambda u: max(-.05, min(e(u) - .06, (max(0, 1 - (u / r) ** 2)) ** .5 * (min(z0, z1) + abs(z1 - z0) * .5) * .82))
    for i in range(n):
        a, b = -.5 + i / n, -.5 + (i + 1) / n; vs = []
        for u in (a, b):
            for z in (haut(u) if abs(u) < r else -.05, e(u)):
                for s in (-1, 1): vs.append(V(*P(u, s * w / 2, z)))
        objet(vs, [(0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)], m)


def tablier(t, g):
    z0, z1 = {"m": (H, H), "a": (.05, H), "b": (H, .05)}.get(g, (BAS, BAS))
    zz = lambda u: z0 + (z1 - z0) * (u + .5)
    if t == 0:  # troncs couchés, liés de cordes
        for i in range(4): v = -.21 + i * .14; tige((-.52, v, .07 + .01 * (i % 2)), (.52, v, .07 + .012 * ((i + 1) % 2)), .072, B.bois(0), 11, .064)
        for u in (-.3, .3): bt(u, 0, .125, .05, .60, .03, mat("#cdb98a", .95, .3, 40, .4), .01)
        for v in (-.3, .3): tige((0, v, -.1), (0, v, .19), .04, B.bois(0), 8)
    elif t == 1:  # pilotis, planches et garde-corps
        for v in (-.27, .27):
            for u in (-.3, .3): tige((u, v, -.1), (u, v, .32), .034, B.bois(1), 8)
            tige((-.5, v, .30), (.5, v, .30), .02, B.bois(1), 6)
        for v in (-.2, .2): bt(0, v, .02, 1.0, .06, .06, B.bois(1), .004)
        planches(BAS + .01, BAS + .01, mat("#96704a", .88, .3, 18, .3), .56)
    elif g in "lku" or t == 2 and g in "mabp":
        s = {2: mat("#a39c90", .92, .2, 7, .35, motif="bloc"), 3: mat("#8f8576", .9, .18, 7, .3, motif="brique"), 4: mat("#b5b3ab", .9, .12, 5, .25, motif="panneau"), 5: mat("#dfe3e8", .35, .05, 5, .06, .3, motif="panneau")}[t]
        if g == "u":
            return bt(-.46, 0, -.05, .08, W, .13, s)
        if g == "k":
            m = mat("#7a5230", .85, .25, 14, .3) if t == 2 else mat("#59626a", .5, .15, 8, .2, .7)
            planches(BAS + .02, BAS + .02, m, .56, 8)
            for v in (-.24, .24): bt(0, v, .02, 1.0, .05, .07, B.fer(), .004)
            return [bt(u, 0, BAS + .015, .035, .58, .012, B.fer(), .003) for u in (-.33, 0, .33)]
        if g in "mab": arche(z0, z1, s)
        else: bt(0, 0, -.06, 1.0, W, z0 + .02, s, .004)
        dalle(z0, z1, .05, W - .06, mat("#8d8678" if t == 2 else "#6f6d68" if t < 5 else "#c6cdd4", .95, .22, 16, .4, motif="brique" if t == 2 else None))
        for v in (-1, 1): dalle(z0 + .11, z1 + .11, .17, .07, s, v * (W / 2 - .02)); dalle(z0 + .135, z1 + .135, .03, .10, mat("#c2bbad" if t < 5 else "#eef1f4", .9, .15, 8, .2), v * (W / 2 - .02))
        if g == "m":
            for v in (-1, 1): bt(-.5, v * (W / 2 + .03), -.06, .16, .14, H + .05, s, .02)
    elif t == 3:  # poutres d'acier rivetées
        a = mat("#6d3b30", .6, .22, 12, .25, .5); r = mat("#4c4742", .95, .2, 14, .3)
        dalle(z0, z1, .05, W - .08, r)
        for v in (-1, 1):
            w = v * (W / 2 - .02)
            for dz in (-.02, .16): dalle(z0 + dz, z1 + dz, .035, .05, a, w)
            for i in range(4):
                u = -.5 + i / 4; p, q = (u, w, zz(u) - .03), (u + .25, w, zz(u + .25) + .14); tige(p, q, .013, a, 5); tige((p[0], w, zz(u) + .14), (q[0], w, zz(u + .25) - .03), .013, a, 5)
            for i in range(9): u = -.47 + i * .118; bt(u, w + v * .028, zz(u) + .135, .018, .01, .018, B.fer(), 0)
        if g == "m":
            for v in (-.2, .2): bt(0, v, -.1, .14, .14, H + .06, mat("#8c8477", .9, .2, 7, .3, motif="bloc"), .015)
            bt(0, 0, -.1, .22, .62, .16, mat("#8c8477", .9, .2, 7, .3, motif="bloc"), .02)
        for v in (-.09, .09): dalle(z0 + .008, z1 + .008, .01, .012, B.fer(), v)
    elif t == 4:  # tablier mince, marquage et barrières
        dalle(z0, z1, .07, W, mat("#c3c2bb", .85, .1, 6, .2)); dalle(z0 + .006, z1 + .006, .01, W - .14, mat("#474b50", .95, .15, 20, .25))
        for i in (-.25, .25): dalle(zz(i - .1) + .010, zz(i + .1) + .010, .006, .022, mat("#f2f0e6", .8), 0, i - .1, i + .1)
        for v in (-1, 1): dalle(z0 + .11, z1 + .11, .018, .02, mat("#d8dcdf", .4, .05, 5, .05, .6), v * (W / 2 - .03)); [tige((u, v * (W / 2 - .03), zz(u)), (u, v * (W / 2 - .03), zz(u) + .1), .009, mat("#d8dcdf", .4), 5) for u in (-.4, -.13, .13, .4)]
    else:  # lumière solide entre deux rails
        lu = mat("#46d6ff", lueur=5); b = mat("#e4e8ec", .3, .05, 5, .05, .2, motif="panneau")
        dalle(z0, z1, .025, W - .12, mat("#1c86b8", .2, .15, 5, 0, .2, 1.3))
        for i in range(6): u = -.5 + (i + .5) / 6; bt(u, 0, zz(u) + .002, .014, W - .14, .005, lu, 0)
        for v in (-1, 1): dalle(z0 + .05, z1 + .05, .11, .07, b, v * (W / 2 - .02)); dalle(z0 + .062, z1 + .062, .014, .03, lu, v * (W / 2 - .02))


def hautes(t, g):
    if g == "y":
        if t == 4:
            m = mat("#c4482e", .55, .1, 6, .1, .3)
            for v in (-1, 1): bt(0, v * .40, -.1, .13, .11, 1.55, m, .015); bt(0, v * .40, -.1, .26, .22, .2, mat("#b5b3ab", .9, .12, 5, .25), .02)
            for z in (1.0, 1.32): bt(0, 0, z, .09, .8, .09, m, .01)
            bt(0, 0, 1.08, .07, .3, .2, equipe(.75), .005)
        else:
            b = mat("#e4e8ec", .3, .05, 5, .05, .2, motif="panneau")
            for v in (-1, 1): tour_de([(.11, 0), (.08, .1), (.05, .5), (.045, .8), (.07, .86)], b, *P(0, v * .42)[:2], -.05, 18); boule(*P(0, v * .42)[:2], .90, .075, mat("#46d6ff", lueur=9), n=3); tour_de([(.066, 0), (.062, .06)], equipe(.85, .4), *P(0, v * .42)[:2], .42, 18)
    elif g == "t":
        s = {2: mat("#a39c90", .92, .2, 7, .35, motif="bloc"), 3: mat("#8f5a48", .9, .18, 7, .3, motif="brique"), 4: mat("#b5b3ab", .9, .12, 5, .25, motif="panneau"), 5: mat("#dfe3e8", .35, .05, 5, .06, .3, motif="panneau")}[t]
        for v in (-1, 1):
            bt(0, v * .43, -.1, .30, .22, 1.0, s, .01); bt(0, v * .43, .90, .36, .28, .05, mat("#c2bbad" if t < 5 else "#46d6ff", .9, .1, 6, .1, 0, 0 if t < 5 else 4), .008)
            if t <= 3: tour_de([(.21, 0), (.004, .26)], mat("#5b4a40" if t == 2 else "#4b5058", .85, .2, 12, .3), *P(0, v * .43)[:2], .95, 4, lisse=False)
            bt(0, v * .545, .42, .14, .012, .3, equipe(.7), 0)
        bt(0, 0, .74, .12, .7, .1, s, .008)
    elif g == "v":  # tablier dressé, vu contre les tours
        m = mat("#7a5230", .85, .25, 14, .3) if t == 2 else mat("#59626a", .5, .15, 8, .2, .7)
        for i in range(8): bt(-.40 + .006 * i, 0, .10 + i * .105, .04, .54, .098, m, .004)
        for z in (.25, .55, .85): bt(-.365, 0, z, .02, .56, .035, B.fer(), .003)
        for v in (-.24, .24): tige((-.37, v, .92), (-.62, v, .80), .012, B.fer(), 5)


if __name__ == "__main__":
    qui = [int(x) for x in sys.argv[1].split(",")] if len(sys.argv) > 1 else range(6)
    for t in qui:
        pieces = sys.argv[2] if len(sys.argv) > 2 else ("m" if t < 2 else "mabplkutv" + ("y" if t > 3 else ""))
        for g in pieces:
            for AXE in "xy":
                random.seed(t * 7 + ord(g)); neuf(); bpy.context.scene.cycles.samples = 26; ombre_sol()
                (hautes if g in "ytv" else tablier)(t, g)
                w = (130, 190, 65, 142) if g in "ytv" else (130, 116, 65, 72)
                cadrer(*w); im, e = separer(*rendre()); nom = f"pont_{t}_{g}_{AXE}"; ecrire(nom, im)
                if e is not None: ecrire(nom + "_e", e)
                fiche(nom, [*w, 1, 1])
