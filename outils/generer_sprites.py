#!/usr/bin/env python3
"""Dessine toutes les images du jeu (pip install cairocffi).

    python3 outils/generer_sprites.py

Chaque image existe en deux couches : la base, et une couche « _e » blanche que
le jeu teinte à la couleur de la civilisation. On peut remplacer n'importe quel
PNG par un vrai dessin de mêmes dimensions.
"""
import json, math, os, random
import cairocffi as cairo

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "assets", "sprites")
S = 2  # 2 pixels d'image par pixel de jeu, pour rester net en zoomant
CONTOUR = (0.17, 0.11, 0.08)
META = {}


def hexa(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


def nuance(c, k):
    if isinstance(c, str):
        c = hexa(c)
    if k < 1:
        return tuple(v * k for v in c)
    return tuple(v + (1 - v) * (k - 1) for v in c)


class T:
    """Couleur d'équipe, avec une luminosité."""
    def __init__(self, k=1.0):
        self.k = k


class Dessin:
    def __init__(self, nom, w, h, ax, ay, images=1):
        self.nom, self.w, self.h, self.n = nom, w, h, images
        self.sb = cairo.ImageSurface(cairo.FORMAT_ARGB32, w * S * images, h * S)
        self.se = cairo.ImageSurface(cairo.FORMAT_ARGB32, w * S * images, h * S)
        self.b, self.e = cairo.Context(self.sb), cairo.Context(self.se)
        self.equipe = False
        for c in (self.b, self.e):
            c.scale(S, S)
            c.set_line_join(cairo.LINE_JOIN_ROUND)
            c.set_line_cap(cairo.LINE_CAP_ROUND)
        self.ax, self.ay = ax, ay
        META[nom] = [w, h, ax, ay, images]
        self.image(0)

    def image(self, i):
        for c in (self.b, self.e):
            c.identity_matrix()
            c.scale(S, S)
            c.reset_clip()
            c.rectangle(i * self.w, 0, self.w, self.h)
            c.clip()
            c.new_path()
            c.translate(i * self.w + self.ax, self.ay)

    def save(self): self.b.save(); self.e.save()
    def restore(self): self.b.restore(); self.e.restore()
    def move(self, x, y): self.b.translate(x, y); self.e.translate(x, y)
    def tourne(self, a): self.b.rotate(a); self.e.rotate(a)
    def echelle(self, x, y): self.b.scale(x, y); self.e.scale(x, y)

    def _peindre(self, chemin, coul, trait, ep, alpha):
        def tracer(c, col, op=cairo.OPERATOR_OVER):
            c.set_operator(op)
            if col is not None:
                chemin(c)
                c.set_source_rgba(*col, alpha)
                c.fill()
        eq = isinstance(coul, T)
        if eq:
            self.equipe = True
            tracer(self.e, (coul.k,) * 3)
        elif coul is not None and alpha == 1:
            tracer(self.e, (0, 0, 0), cairo.OPERATOR_DEST_OUT)
            tracer(self.b, coul if not isinstance(coul, str) else hexa(coul))
        elif coul is not None:
            tracer(self.b, coul if not isinstance(coul, str) else hexa(coul))
        if trait is not None and ep > 0:
            col = trait if not isinstance(trait, str) else hexa(trait)
            for c in ((self.e, self.b) if eq or self.equipe else (self.b,)):
                c.set_operator(cairo.OPERATOR_OVER if c is self.b or eq else cairo.OPERATOR_DEST_OUT)
                chemin(c)
                c.set_line_width(ep)
                c.set_source_rgb(*col)
                c.stroke()

    def poly(self, pts, coul, trait=CONTOUR, ep=1.6, alpha=1):
        def ch(c):
            c.new_path()
            for p in pts: c.line_to(*p)
            c.close_path()
        self._peindre(ch, coul, trait, ep, alpha)

    def rond(self, x, y, rx, ry, coul, trait=CONTOUR, ep=1.6, alpha=1):
        def ch(c):
            c.new_path(); c.save(); c.translate(x, y); c.scale(rx, ry)
            c.arc(0, 0, 1, 0, 2 * math.pi); c.restore()
        self._peindre(ch, coul, trait, ep, alpha)

    def courbe(self, ops, coul, trait=CONTOUR, ep=1.6, ferme=True):
        def ch(c):
            c.new_path(); c.move_to(*ops[0])
            for o in ops[1:]:
                c.line_to(*o) if len(o) == 2 else c.curve_to(*o)
            if ferme: c.close_path()
        self._peindre(ch, coul, trait, ep, 1)

    def ligne(self, pts, coul, ep, contour=True):
        """Trait épais cerné d'un contour (membres, poteaux, armes)."""
        def ch(c):
            c.new_path()
            for p in pts: c.line_to(*p)
        eq = isinstance(coul, T)
        if contour:
            self._peindre(ch, None, CONTOUR, ep + 2.6, 1)
        if eq:
            self.equipe = True
            ch(self.e); self.e.set_operator(cairo.OPERATOR_OVER)
            self.e.set_line_width(ep); self.e.set_source_rgb(coul.k, coul.k, coul.k); self.e.stroke()
        else:
            self._peindre(ch, None, coul, ep, 1)

    def ombre(self, rx, ry, x=0, y=0):
        self.rond(x, y, rx, ry, (0, 0, 0), None, 0, 0.26)

    def fin(self):
        self.sb.write_to_png(os.path.join(SORTIE, self.nom + ".png"))
        if self.equipe:
            self.se.write_to_png(os.path.join(SORTIE, self.nom + "_e.png"))
            META[self.nom].append(1)


def iso(x, y, z=0):
    """Case -> écran, origine au centre du bâtiment."""
    return ((x - y) * 48, (x + y) * 24 - z)


# ------------------------------------------------------------------ nature

def arbres():
    for v, (h, teinte) in enumerate([(92, "#3f7a3a"), (106, "#35683a")]):
        d = Dessin(f"arbre_{v}", 76, 124, 38, 112)
        d.ombre(25, 11)
        d.poly([(-5, 0), (5, 0), (4, -24), (-4, -24)], "#6b452a")
        for k in range(4):
            y = -14 - k * (h - 34) / 4.2
            r = 30 - k * 6
            haut = y - 36 + k * 2
            pts = [(-r, y), (-r * .5, y + 6), (0, y + 3), (r * .5, y + 6), (r, y), (0, haut)]
            d.poly(pts, nuance(teinte, 1 - .10 + k * .06))
            d.poly([(-r + 5, y - 1), (-r * .4, y + 2), (-2, haut + 9)], nuance(teinte, 1.18 + k * .03), None)
        d.fin()
    d = Dessin("arbre_2", 88, 116, 44, 104)
    d.ombre(30, 13)
    d.courbe([(-7, 0), (-4, -14, -5, -26, -9, -40), (9, -40), (5, -26, 5, -12, 8, 0)], "#75502f")
    for x, y, r, k in [(-18, -46, 19, .85), (19, -48, 19, .8), (0, -40, 20, .9), (-11, -66, 20, 1.0), (13, -67, 18, .95), (0, -78, 17, 1.05)]:
        d.rond(x, y, r, r * .9, nuance("#5d9440", k if k < 1 else k))
    for x, y, r in [(-15, -70, 9), (-24, -50, 7), (5, -84, 8), (8, -62, 6)]:
        d.rond(x, y, r, r * .75, nuance("#5d9440", 1.22), None)
    d.fin()
    d = Dessin("souche", 40, 26, 20, 18)
    d.ombre(13, 6)
    d.poly([(-8, 0), (-6, -8), (6, -8), (8, 0), (3, 3), (-4, 3)], "#6b452a")
    d.rond(0, -8, 6.5, 3.5, "#c99a62")
    d.fin()


def rochers():
    for v in range(2):
        d = Dessin(f"rocher_{v}", 96, 72, 48, 56)
        d.ombre(36, 15)
        blocs = [(-14, -2, 20, 34), (15, 2, 19, 26), (0, 8, 15, 16)] if v == 0 else [(12, -3, 20, 38), (-17, 1, 18, 24), (-2, 8, 16, 14)]
        for x, y, r, h in blocs:
            d.poly([(x - r, y), (x - r * .75, y - h * .7), (x - r * .1, y - h), (x + r * .6, y - h * .8), (x + r, y - h * .1), (x + r * .5, y + 5), (x - r * .5, y + 6)], "#8d9196")
            d.poly([(x - r * .75, y - h * .7), (x - r * .1, y - h), (x + r * .6, y - h * .8), (x, y - h * .5)], "#b9bec2", None)
            d.poly([(x, y - h * .5), (x + r * .6, y - h * .8), (x + r, y - h * .1), (x + r * .5, y + 5)], "#6f747a", None)
            d.poly([(x - r, y), (x - r * .75, y - h * .7), (x - r * .1, y - h), (x + r * .6, y - h * .8), (x + r, y - h * .1), (x + r * .5, y + 5), (x - r * .5, y + 6)], None)
        d.fin()


def baies():
    d = Dessin("baies", 72, 56, 36, 42)
    d.ombre(27, 12)
    for x, y, r in [(-13, -10, 14), (13, -9, 14), (0, -18, 16), (0, -5, 14)]:
        d.rond(x, y, r, r * .85, "#4c8a3f")
        d.rond(x - 3, y - 4, r * .55, r * .4, "#6cab52", None)
    for x, y in [(-17, -11), (-9, -4), (-6, -21), (4, -14), (8, -25), (16, -13), (12, -2), (-1, -5), (20, -5), (-14, -19)]:
        d.rond(x, y, 3.4, 3.4, "#d8324a", CONTOUR, 1)
        d.rond(x - 1, y - 1, 1, 1, "#ffd0d6", None)
    d.fin()


def gibier():
    d = Dessin("gibier", 100, 64, 50, 48)
    d.ombre(38, 15)
    d.courbe([(-36, 2), (-38, -22, -10, -32, 8, -28), (30, -26, 40, -10, 34, 4), (10, 12, -20, 12, -36, 2)], "#7a4a30")
    d.courbe([(-14, 4), (-16, -14, 0, -22, 12, -20), (24, -16, 26, -4, 22, 5), (10, 9, -4, 9, -14, 4)], "#c4544a")
    for i in range(4):
        x = -7 + i * 8
        d.courbe([(x, 6), (x - 4, -8, x, -18, x + 6, -21)], None, "#f3e8d2", 3, False)
    d.courbe([(-34, 0), (-48, 4, -48, -12, -42, -18)], None, "#f3e8d2", 4, False)
    d.fin()


# ------------------------------------------------------------------ bâtiments

def cone(d, x, y, r, h, coul, pas, brins=13, debord=0):
    """Toit conique de chaume."""
    ry = r * .5
    d.courbe([(x - r, y), (x - r * .9, y + ry * 1.25, x + r * .9, y + ry * 1.25, x + r, y), (x + r * .45, y - h * .45, x + 5, y - h), (x - 5, y - h), (x - r * .45, y - h * .45, x - r, y)][:2] + [(x + 5, y - h), (x - 5, y - h)], coul)
    # face éclairée et brins
    d.courbe([(x - r + 2, y), (x - r * .8, y + ry * .7, x - r * .45, y + ry * .85, x - r * .3, y + ry * .88), (x - 2, y - h + 2), (x - 5, y - h + 1)], nuance(coul, 1.2), None)
    d.courbe([(x + r * .45, y + ry * .8), (x + r * .7, y + ry * .65, x + r * .9, y + ry * .4, x + r - 2, y), (x + 5, y - h + 1), (x + 2, y - h + 2)], nuance(coul, .8), None)
    for i in range(brins):
        a = math.pi * (i + .5) / brins
        bx, by = x + r * math.cos(a) * .97, y + ry * math.sin(a) * .93
        d.ligne([(bx, by), (x + (bx - x) * .25, y - h * .78 + (by - y) * .2)], nuance(coul, .72), 1, False)
    for k in pas:
        rr = r * (1 - k)
        yy = y - h * k
        d.courbe([(x - rr, yy), (x - rr * .9, yy + rr * .6, x + rr * .9, yy + rr * .6, x + rr, yy)], None, nuance(coul, .6), 2, False)


def mur_rond(d, x, y, r, h, coul, pierre=False):
    d.courbe([(x - r, y - h), (x - r, y), (x - r * .9, y + r * .62, x + r * .9, y + r * .62, x + r, y), (x + r, y - h)], coul)
    d.courbe([(x + r * .3, y - h), (x + r * .3, y + r * .43), (x + r * .7, y + r * .35, x + r - 1, y + r * .15, x + r - 1, y), (x + r - 1, y - h)], nuance(coul, .8), None)
    if pierre:
        random.seed(int(r * 7))
        for i in range(int(r * .8)):
            a = math.pi * random.uniform(.05, .95)
            px, py = x + r * .93 * math.cos(a), y + r * .44 * math.sin(a) - random.uniform(2, h * .8)
            d.rond(px, py, random.uniform(3, 5), 2.3, nuance(coul, random.uniform(.7, 1.25)), nuance(coul, .55), .8)


def porte(d, x, y, l, h):
    d.courbe([(x - l, y), (x - l, y - h), (x - l * .6, y - h - l, x + l * .6, y - h - l, x + l, y - h), (x + l, y + 1)], "#2b1a12")
    d.courbe([(x - l, y - 1), (x - l, y - h), (x - l * .9, y - h - l * .6, x - l * .4, y - h - l * .75, x, y - h - l * .75), (x - l * .5, y - h * .4)], T(.9))


def banniere(d, x, y, h, l=17):
    d.ligne([(x, y), (x, y - h)], "#7a5333", 3)
    d.courbe([(x + 2, y - h + 2), (x + l * .5, y - h - 3, x + l * .7, y - h + 6, x + l + 2, y - h + 3), (x + l - 4, y - h + 11), (x + l + 2, y - h + 20), (x + l * .7, y - h + 22, x + l * .5, y - h + 14, x + 2, y - h + 19)], T(1))
    d.rond(x, y - h - 2, 3, 3, "#e8d9b8")


def sol(d, t, coul="#a98658"):
    r = t * 34
    d.rond(0, 2, r, r * .5, coul, None, 0, .55)


CHAUME = ["#c9a055", "#d6b062"]
MUR = ["#9c6b43", "#c8a27a"]


def hutte(a):
    d = Dessin(f"hutte_{a}", 150, 142, 75, 104)
    sol(d, 2)
    d.ombre(56, 26, 6, 6)
    mur_rond(d, 0, 0, 42, 22, MUR[a], a == 1)
    porte(d, -14, 19, 10, 18)
    cone(d, 0, -20, 56, 66, CHAUME[a], [.42, .8] if a == 0 else [.3, .55, .8])
    if a == 0:
        for dx in (-9, -3, 5):
            d.ligne([(dx * .4, -78), (dx * 1.3, -97)], "#7a5333", 2.4)
    else:
        d.rond(0, -90, 6, 6, "#c98a3a")
        d.rond(-2, -92, 2, 2, "#ffe0a0", None)
    d.rond(34, 24, 7, 8, "#b0643c"); d.rond(34, 18, 4.5, 2.4, "#4a2a1a")
    d.fin()


def foyer(a):
    d = Dessin(f"foyer_{a}", 250, 236, 125, 158)
    sol(d, 3)
    d.ombre(98, 46, 6, 6)
    # annexes
    for x, y, r in [(-62, -22, 26), (64, -20, 26)]:
        mur_rond(d, x, y, r, 18, MUR[a], a == 1)
        cone(d, x, y - 16, r + 9, 40, CHAUME[a], [.45, .8], 8)
    mur_rond(d, 0, -4, 60, 36, MUR[a], a == 1)
    if a == 1:
        for x in (-46, 44):
            d.ligne([(x, 20), (x, -34)], "#e2cfae", 8)
    porte(d, 0, 31, 16, 30)
    cone(d, 0, -38, 80, 86, CHAUME[a], [.28, .55, .82] if a == 0 else [.2, .4, .6, .82], 19)
    # défenses de mammouth à l'entrée
    for s in (-1, 1):
        d.courbe([(s * 24, 38), (s * 40, 20, s * 38, -6, s * 14, -18), (s * 28, -4, s * 30, 18, s * 18, 38)], "#f4ead6")
    if a == 0:
        for dx in (-12, -4, 7):
            d.ligne([(dx * .4, -114), (dx * 1.5, -138)], "#7a5333", 3)
    else:
        d.rond(0, -130, 9, 9, "#c98a3a"); d.rond(-3, -133, 3, 3, "#ffe0a0", None)
    banniere(d, -86, 14, 84, 24)
    # feu
    d.rond(62, 34, 18, 9, "#6d6a66"); d.rond(62, 33, 12, 6, "#2d1d16")
    d.ligne([(53, 36), (71, 29)], "#7a4b2a", 4); d.ligne([(53, 29), (71, 36)], "#7a4b2a", 4)
    d.fin()


def depot(a):
    d = Dessin(f"depot_{a}", 210, 180, 105, 134)
    sol(d, 2)
    d.ombre(60, 28, 4, 4)
    p = .72
    d.ligne([iso(-p, -p), iso(-p, -p, 52)], "#7a5333", 5)
    # rondins
    for k, (x, y) in enumerate([(-26, 2), (-17, 7), (-8, 12), (-21, -7), (-12, -2)]):
        d.ligne([(x, y), (x + 25, y - 13)], "#8a5a34", 8)
        d.rond(x - 1, y + .5, 4.6, 5, "#d6a76c", CONTOUR, 1.3)
    # paniers et pierres
    for x, y, c in [(30, 8, "#d8324a"), (16, 17, "#d9b25c")]:
        d.courbe([(x - 9, y - 7), (x - 7, y + 5), (x - 4, y + 9, x + 4, y + 9, x + 7, y + 5), (x + 9, y - 7)], "#a8743f")
        d.rond(x, y - 7, 9, 4.4, c)
    for q in [(-p, p), (p, -p), (p, p)]:
        d.ligne([iso(*q), iso(*q, 44)], "#7a5333", 5)
    c = CHAUME[a]
    f1, f2 = iso(-.05, -.95, 82), iso(-.05, .95, 82)
    d.poly([f1, f2, iso(-1, .95, 48), iso(-1, -.95, 48)], nuance(c, .75))
    d.poly([f1, f2, iso(1, .95, 40), iso(1, -.95, 40)], c)
    for i in range(1, 12):
        y = -.95 + 1.9 * i / 12
        d.ligne([iso(-.05, y, 80), iso(.98, y, 41)], nuance(c, .78 if i % 2 else 1.15), 1.2, False)
    d.poly([iso(.3, .95, 68), iso(.45, .95, 62), iso(.45, -.95, 62), iso(.3, -.95, 68)], T(.95), CONTOUR, 1.2)
    if a:
        d.ligne([f1, f2], "#c98a3a", 4)
    d.fin()


def camp(a):
    d = Dessin(f"camp_{a}", 276, 196, 138, 118)
    sol(d, 3, "#93714a")
    r = 1.3
    bois = "#8a5a34" if a == 0 else "#a9805a"

    def pieu(x, y, h):
        px, py = iso(x, y)
        d.poly([(px - 5, py), (px - 5, py - h + 9), (px, py - h), (px + 5, py - h + 9), (px + 5, py)], bois, CONTOUR, 1.4)
        d.ligne([(px - 2.4, py - 2), (px - 2.4, py - h + 10)], nuance(bois, 1.25), 1.3, False)

    n = 13
    for i in range(n):
        pieu(-r + 2 * r * i / (n - 1), -r, 38 + (i % 3) * 3)
    for i in range(1, n):
        pieu(-r, -r + 2 * r * i / (n - 1), 38 + (i % 3) * 3)
    # tente
    x, y = -20, -8
    d.poly([(x - 40, y + 14), (x - 6, y - 52), (x + 12, y + 32)], T(.92))
    d.poly([(x + 12, y + 32), (x - 6, y - 52), (x + 30, y - 58), (x + 52, y + 12)], T(.68))
    d.poly([(x - 20, y + 20), (x - 7, y - 26), (x + 1, y + 27)], "#2b1a12")
    d.ligne([(x - 6, y - 52), (x - 12, y - 64)], "#7a5333", 2.5); d.ligne([(x - 6, y - 52), (x + 2, y - 65)], "#7a5333", 2.5)
    # râtelier
    d.ligne([(46, 26), (46, 0)], "#7a5333", 4); d.ligne([(80, 9), (80, -17)], "#7a5333", 4); d.ligne([(46, 3), (80, -14)], "#7a5333", 4)
    for k in range(4):
        px, py = 51 + k * 8, 26 - k * 4
        d.ligne([(px, py), (px + 3, py - 42)], "#9b6d42", 2.4)
        d.poly([(px, py - 41), (px + 4, py - 54), (px + 7, py - 41)], "#c9ced2" if a == 0 else "#d08c3c", CONTOUR, 1.2)
    # crâne sur totem
    d.ligne([(6, 52), (6, 8)], "#7a5333", 6)
    d.rond(6, 6, 9, 8, "#f1e6d0"); d.rond(3, 6, 2, 2.4, "#2b1a12", None); d.rond(9, 6, 2, 2.4, "#2b1a12", None)
    d.courbe([(-2, 1), (-16, 0, -17, -10, -14, -15)], None, "#f1e6d0", 4, False); d.courbe([(14, 1), (28, 0, 29, -10, 26, -15)], None, "#f1e6d0", 4, False)
    for i in range(4):
        pieu(-r + i * .19, r, 30 + (i % 3) * 3)
    for i in range(4):
        pieu(r, -r + i * .19, 30 + (i % 3) * 3)
    banniere(d, 100, 2, 74, 20)
    d.fin()


def champ(a):
    d = Dessin(f"champ_{a}", 200, 120, 100, 66)
    r = .94
    d.poly([iso(-r, -r), iso(r, -r), iso(r, r), iso(-r, r)], "#7d5735", "#5d3f26", 2)
    for i in range(7):
        x = -r + 2 * r * (i + .5) / 7
        d.ligne([iso(x, -r + .06), iso(x, r - .06)], "#66452a", 4, False)
    random.seed(4)
    for i in range(7):
        x = -r + 2 * r * (i + .5) / 7
        for k in range(10):
            y = -r + .1 + (2 * r - .2) * k / 9
            px, py = iso(x, y)
            px += random.uniform(-1, 1)
            h = random.uniform(11, 16)
            d.ligne([(px, py), (px + 1, py - h)], "#8fa443", 1.6, False)
            d.rond(px + 1.2, py - h - 2, 2, 4, "#e8bf4a", "#a57b25", .7)
    for q in [(-r, r), (r, -r), (r, r), (-r, -r)]:
        d.ligne([iso(*q), iso(*q, 13)], "#7a5333", 3.4)
    d.fin()


def tour(a):
    d = Dessin(f"tour_{a}", 116, 214, 58, 182)
    d.ombre(34, 16, 3, 2)
    p, q = .36, .26
    bois = "#8a5a34"
    if a == 1:
        d.poly([iso(-.42, .42), iso(.42, .42), iso(.36, .36, 40), iso(-.36, .36, 40)], "#c8a27a")
        d.poly([iso(.42, .42), iso(.42, -.42), iso(.36, -.36, 40), iso(.36, .36, 40)], "#a07d58")
    for s in [(-1, -1), (-1, 1), (1, -1), (1, 1)]:
        d.ligne([iso(s[0] * p, s[1] * p, 0 if a == 0 else 38), iso(s[0] * q, s[1] * q, 90)], bois, 5)
    for z in ((26, 56) if a == 0 else (62,)):
        d.ligne([iso(-p, p, z), iso(p * .9, p * .9, z + 16)], "#a06c40", 3); d.ligne([iso(p, p, z), iso(p * .9, -p * .9, z + 16)], "#7d5230", 3)
    t = .44
    d.poly([iso(-t, -t, 92), iso(t, -t, 92), iso(t, t, 92), iso(-t, t, 92)], "#b98452")
    d.poly([iso(-t, t, 92), iso(t, t, 92), iso(t, t, 108), iso(-t, t, 108)], T(.95))
    d.poly([iso(t, t, 92), iso(t, -t, 92), iso(t, -t, 108), iso(t, t, 108)], T(.7))
    for s in [(-1, 1), (1, 1), (1, -1)]:
        d.ligne([iso(s[0] * .4, s[1] * .4, 106), iso(s[0] * .4, s[1] * .4, 124)], bois, 3)
    c = CHAUME[a]
    d.poly([iso(-.56, .56, 118), iso(.56, .56, 118), iso(0, 0, 160)], c)
    d.poly([iso(.56, .56, 118), iso(.56, -.56, 118), iso(0, 0, 160)], nuance(c, .78))
    d.fin()


def chantier(t):
    d = Dessin(f"chantier_{t}", t * 104, t * 52 + 40, t * 52, t * 26 + 32)
    r = t / 2 - .08
    d.poly([iso(-r, -r), iso(r, -r), iso(r, r), iso(-r, r)], "#a98658", "#6d5233", 2)
    n = t * 2 + 1
    for i in range(n):
        k = -r + 2 * r * i / (n - 1)
        for q in ((k, -r), (-r, k), (k, r), (r, k)):
            d.ligne([iso(*q), iso(*q, 12)], "#8a5a34", 3)
    d.ligne([iso(-r * .5, r * .4), iso(r * .4, r * .1)], "#a06c40", 6); d.ligne([iso(-r * .4, r * .1), iso(r * .5, -r * .3)], "#8a5a34", 6)
    d.rond(0, -4, 11, 7, "#9a9ea3"); d.rond(12, 2, 8, 5, "#83878c")
    d.fin()


# ------------------------------------------------------------------ personnages

def humain(d, cfg, pose, i):
    """pose : 0 repos, 1-4 marche, 5 élan, 6 frappe. Regarde vers la droite."""
    pas = {1: 1, 2: .1, 3: -1, 4: -.1}.get(pose, 0)
    saut = {2: 2.2, 4: 2.2}.get(pose, 0)
    peau, poil = cfg["peau"], cfg["poil"]
    d.ombre(12, 5.5)
    d.save(); d.move(0, -saut)
    # jambes
    for s, c in ((-1, .82), (1, 1)):
        x = s * 4
        d.ligne([(x, -13), (x + pas * s * 6, -1.5)], nuance(peau, c), 5)
        d.ligne([(x + pas * s * 6, -1.5), (x + pas * s * 6 + 3, -1.5)], "#5a3c26", 4.4)
    d.save()
    if pose == 6: d.tourne(.16)
    if pose == 5: d.tourne(-.12)
    # bras arrière
    cfg["arriere"](d, pose)
    # tunique
    d.courbe([(-9, -12), (-9, -22, -8, -28, -6, -31), (6, -31), (8, -28, 9, -22, 10, -12), (5, -8), (1, -12), (-4, -8)], T(.98))
    d.courbe([(3, -31), (8, -28, 9, -22, 10, -12), (5, -8), (3, -11)], T(.76), None)
    d.courbe([(-9, -27), (-6, -34, 6, -34, 9, -27), (5, -24), (1, -27), (-3, -24), (-6, -27)], cfg["fourrure"], CONTOUR, 1.3)
    d.ligne([(-8.5, -17), (9, -17)], "#5a3c26", 2.4, False)
    # tête
    d.save(); d.move(1, -40)
    if cfg.get("long"):
        d.courbe([(-10, -4), (-15, 6, -12, 12, -8, 13), (0, 12), (4, 0)], poil)
    d.rond(0, 0, 9.6, 9.4, peau)
    d.rond(4, .5, 1.3, 1.9, CONTOUR, None); d.rond(8, .5, 1, 1.8, CONTOUR, None)
    d.courbe([(-10, 2), (-12, -8, -6, -13, 1, -12), (8, -12, 11, -7, 9.5, -3), (5, -7), (1, -4), (-4, -5), (-6, 3)], poil)
    if cfg.get("barbe"):
        d.courbe([(-3, 4), (2, 6, 6, 6, 9.5, 3), (9, 11, 4, 14, 0, 12), (-3, 10, -4, 7, -3, 4)], poil, CONTOUR, 1.3)
    if cfg.get("coiffe"): cfg["coiffe"](d)
    d.restore()
    # bras avant + arme
    angle = {0: 0, 5: cfg["elan"], 6: cfg["frappe"]}.get(pose, pas * .22)
    d.save(); d.move(-1, -27); d.tourne(angle)
    cfg["arme"](d, pose)
    d.ligne([(0, 0), (5, 9), (11, 8)], peau, 4.6)
    d.restore()
    d.restore(); d.restore()


def rien(d, pose): pass


def outil(d, pose):
    d.ligne([(11, 14), (11, -10)], "#8a5a34", 2.8)
    d.poly([(6, -13), (18, -12), (19, -6), (6, -7)], "#a9aeb3", CONTOUR, 1.4)


def massue(d, pose):
    d.courbe([(9, 14), (6, -6, 3, -22, 9, -25), (16, -27, 19, -20, 17, -12), (15, -2, 13, 8, 12, 14)], "#8a5a34")
    for x, y in [(7, -14), (13, -23), (16, -14), (11, -8)]:
        d.poly([(x - 2, y), (x, y - 4), (x + 2.4, y)], "#ece3d0", CONTOUR, 1)


def lance(d, pose):
    if pose == 6:
        d.ligne([(-14, 9), (34, 7)], "#9b6d42", 2.8); d.poly([(33, 3), (46, 7), (33, 11)], "#c9ced2", CONTOUR, 1.4)
    else:
        d.ligne([(9, 26), (13, -30)], "#9b6d42", 2.8); d.poly([(9, -29), (14, -43), (17.5, -28)], "#c9ced2", CONTOUR, 1.4)


def fronde(d, pose):
    if pose == 5:
        d.ligne([(11, 8), (4, 26)], "#4a3020", 1.6, False); d.rond(4, 27, 4, 4, "#9a9ea3")
    elif pose == 6:
        d.ligne([(11, 8), (26, 0)], "#4a3020", 1.6, False)
    else:
        d.ligne([(11, 8), (10, 22)], "#4a3020", 1.6, False); d.rond(10, 23, 4, 4, "#9a9ea3")


def bouclier(d, pose):
    d.rond(-10, -20, 7, 11, "#a8743f"); d.rond(-10, -20, 3, 5, T(1), CONTOUR, 1)


def sac(d, pose):
    d.rond(-9, -16, 6, 7, "#a8743f")


def cornes(d):
    d.courbe([(-10, -5), (-10, -15, 10, -16, 10.5, -4)], "#7a5a3e")
    for s in (-1, 1):
        d.courbe([(s * 8, -8), (s * 16, -9, s * 17, -16, s * 14, -20), (s * 12, -14, s * 9, -13, s * 5, -12)], "#f1e6d0", CONTOUR, 1.3)


def bonnet(d):
    d.courbe([(-11, -3), (-12, -18, 11, -19, 11, -3), (4, -6), (-4, -6)], "#a5835c")
    d.courbe([(-11, -5), (-4, -9, 5, -9, 11, -5), (11, -1), (5, -5, -4, -5, -11, -1)], T(1), CONTOUR, 1.2)
    d.rond(-2, -17, 3.5, 3.5, "#d8c09a", CONTOUR, 1.2)


def capuche(d):
    d.courbe([(-11, 4), (-14, -12, 2, -17, 9, -8), (4, -8), (-2, -5), (-5, 5)], "#8c8f86")
    d.poly([(-8, -10), (-9, -18), (-3, -13)], "#8c8f86", CONTOUR, 1.3)


def personnages():
    base = {"arriere": rien, "fourrure": "#8b6646", "elan": -1.5, "frappe": .75}
    types = {
        "villageois_0": {**base, "peau": "#d9a074", "poil": "#5b3a22", "barbe": True, "arme": outil},
        "villageois_1": {**base, "peau": "#b87b50", "poil": "#2e1f18", "long": True, "arme": outil, "fourrure": "#c9ac84"},
        "massier": {**base, "peau": "#cf9468", "poil": "#6b3f20", "barbe": True, "arme": massue, "arriere": bouclier, "coiffe": cornes, "fourrure": "#5f4632", "frappe": .9},
        "lancier": {**base, "peau": "#a96f48", "poil": "#2e1f18", "long": True, "arme": lance, "coiffe": bonnet, "elan": -.35, "frappe": 0},
        "frondeur": {**base, "peau": "#dba67c", "poil": "#8a5a2c", "arme": fronde, "arriere": sac, "coiffe": capuche, "elan": -2.2, "frappe": -.5, "fourrure": "#8c8f86"},
    }
    for nom, cfg in types.items():
        d = Dessin(nom, 88, 88, 40, 76, 7)
        for i in range(7):
            d.image(i)
            humain(d, cfg, i, i)
        d.fin()


def mammouth():
    d = Dessin("mammouth", 168, 124, 80, 104, 7)
    poil = "#7a4f33"
    for i in range(7):
        d.image(i)
        pas = {1: 1, 2: 0, 3: -1, 4: 0}.get(i, 0)
        d.ombre(52, 19)
        for x, s, k in [(-27, 1, .72), (19, -1, .72), (-36, -1, 1), (11, 1, 1)]:
            dx = pas * s * 6
            d.courbe([(x - 9, -34), (x - 9 + dx, -2), (x - 6 + dx, 2, x + 8 + dx, 2, x + 10 + dx, -2), (x + 10, -34)], nuance(poil, k * .92))
        # corps et bosse
        d.courbe([(-50, -30), (-58, -62, -34, -74, -14, -72), (2, -88, 24, -86, 34, -66), (40, -44, 36, -26, 28, -24), (10, -16, -30, -16, -50, -30)], poil)
        for k in range(12):
            x = -46 + k * 6.6
            d.poly([(x, -27), (x + 3.4, -13 - (k % 2) * 4), (x + 7, -27)], nuance(poil, .82), None)
        d.courbe([(-46, -48), (-46, -66, -28, -68, -14, -66), (0, -80, 18, -80, 26, -68), (4, -66, -20, -58, -46, -48)], nuance(poil, 1.18), None)
        d.courbe([(-50, -48), (-60, -42, -59, -32, -57, -28)], None, nuance(poil, .6), 3.4, False)
        # tête
        ang = {5: -.28, 6: .3}.get(i, 0)
        d.save(); d.move(34, -58); d.tourne(ang)
        d.courbe([(-12, 14), (-18, -12, -4, -28, 8, -24), (22, -22, 26, -6, 24, 8), (22, 20, -2, 24, -12, 14)], nuance(poil, 1.05))
        d.courbe([(18, 6), (32, 14, 30, 34, 24, 44), (19, 43), (22, 30, 18, 20, 8, 16)], nuance(poil, .95))
        d.courbe([(10, 12), (14, 36, 38, 40, 46, 18), (36, 28, 24, 24, 20, 10)], "#f7eedc")
        d.courbe([(-10, -8), (-22, -4, -20, 12, -10, 12), (-3, 8, -3, -4, -10, -8)], nuance(poil, .8))
        d.rond(13, -4, 2.2, 2.6, "#1d120c", None); d.rond(13.7, -4.8, .8, .8, "#ffffff", None)
        d.courbe([(-4, -22), (2, -32, 12, -30, 15, -21), (8, -18, 2, -18, -4, -22)], nuance(poil, .75))
        d.restore()
    d.fin()


# ------------------------------------------------------------------ icônes

def icones():
    def ico(nom):
        return Dessin("i_" + nom, 48, 48, 24, 24)
    d = ico("nourriture")
    for x, y in [(-8, 5), (8, 6), (0, -5)]:
        d.rond(x, y, 9, 9, "#d8324a"); d.rond(x - 3, y - 3, 2.4, 2.4, "#ffc9d0", None)
    d.courbe([(0, -12), (4, -22, 14, -22, 18, -18), (12, -12, 6, -10, 0, -12)], "#6cab52"); d.fin()
    d = ico("bois")
    for x, y in [(-14, 9), (-10, -4)]:
        d.ligne([(x, y), (x + 24, y - 8)], "#8a5a34", 11); d.rond(x, y, 5.8, 6, "#dcae74")
        d.rond(x, y, 2.5, 2.7, None, "#8a5a34", 1.2)
    d.fin()
    d = ico("pierre")
    d.poly([(-19, 12), (-15, -6), (-3, -16), (12, -12), (19, 4), (13, 14), (-10, 16)], "#92979c")
    d.poly([(-15, -6), (-3, -16), (12, -12), (0, -3)], "#c3c8cc", None); d.poly([(0, -3), (12, -12), (19, 4), (13, 14)], "#73787e", None); d.fin()
    d = ico("population")
    for x, y, c in [(8, 3, "#cbb89a"), (-7, 5, "#f3e6cd")]:
        d.courbe([(x - 11, y + 14), (x - 11, y - 2, x + 11, y - 2, x + 11, y + 14)], c); d.rond(x, y - 9, 7.4, 7.6, c)
    d.fin()
    d = ico("batir")
    d.ligne([(-14, 16), (8, -8)], "#a06c40", 5.5); d.poly([(-3, -15), (6, -21), (20, -6), (13, 2), (7, -6)], "#b4b9be"); d.fin()
    d = ico("armee")
    d.ligne([(-14, 17), (11, -13)], "#a06c40", 4); d.poly([(6, -11), (19, -21), (14, -5)], "#d5dade")
    d.ligne([(14, 17), (-9, -10)], "#a06c40", 4); d.courbe([(-4, -2), (-20, -8, -18, -20, -10, -20), (-2, -20, 2, -12, -4, -2)], "#8a5a34"); d.fin()
    d = ico("evoluer")
    d.poly([(0, -20), (18, 0), (8, 0), (8, 8), (-8, 8), (-8, 0), (-18, 0)], "#f2c14e"); d.poly([(-8, 12), (8, 12), (8, 19), (-8, 19)], "#f2c14e"); d.fin()
    d = ico("pause")
    for x in (-9, 9): d.ligne([(x, -11), (x, 11)], "#f6ead2", 7)
    d.fin()
    d = ico("jouer")
    d.poly([(-11, -16), (17, 0), (-11, 16)], "#f6ead2"); d.fin()
    d = ico("valider")
    d.ligne([(-14, 1), (-4, 12), (15, -11)], "#8fdc6a", 7); d.fin()
    d = ico("fermer")
    d.ligne([(-12, -12), (12, 12)], "#f07a63", 7); d.ligne([(12, -12), (-12, 12)], "#f07a63", 7); d.fin()
    d = ico("repli")
    d.courbe([(16, 14), (18, -10, 0, -14, -6, -8)], None, CONTOUR, 9, False); d.courbe([(16, 14), (18, -10, 0, -14, -6, -8)], None, "#f6ead2", 6, False)
    d.poly([(-20, -5), (-2, -18), (-1, 6)], "#f6ead2"); d.fin()
    d = ico("ouvrier")
    d.rond(0, -3, 11, 11, "#d9a074"); d.courbe([(-12, -2), (-14, -20, 14, -20, 12, -2), (4, -8), (-4, -8)], "#5b3a22"); d.courbe([(-18, 21), (-17, 6, 17, 6, 18, 21)], "#c9ac84"); d.fin()
    d = ico("supprimer")
    d.poly([(-12, -8), (12, -8), (9, 18), (-9, 18)], "#c9543f"); d.ligne([(-15, -12), (15, -12)], "#c9543f", 4); d.ligne([(-4, -17), (4, -17)], "#c9543f", 3)
    for x in (-4, 4): d.ligne([(x, -2), (x, 12)], "#f6ead2", 2, False)
    d.fin()


def icone_appli():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 512, 512)
    c = cairo.Context(s)
    g = cairo.LinearGradient(0, 0, 0, 512)
    for k, h in ((0, "#22314f"), (.55, "#c8683a"), (1, "#f0b45a")): g.add_color_stop_rgb(k, *hexa(h))
    c.set_source(g); c.paint()
    c.set_source_rgb(*hexa("#fff2d0")); c.arc(372, 120, 44, 0, 7); c.fill()
    c.set_source_rgb(*hexa("#3c2a1e")); c.move_to(0, 400); c.curve_to(150, 340, 360, 350, 512, 410); c.line_to(512, 512); c.line_to(0, 512); c.fill()
    m = cairo.ImageSurface.create_from_png(os.path.join(SORTIE, "mammouth.png"))
    c.save(); c.translate(62, 176); c.scale(1.12, 1.12); c.rectangle(0, 0, 336, 248); c.clip()
    c.set_source_surface(m, 0, 0); c.paint(); c.restore()
    s.write_to_png(os.path.join(SORTIE, "..", "icone.png"))


if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True)
    arbres(); rochers(); baies(); gibier()
    for a in (0, 1):
        hutte(a); foyer(a); depot(a); camp(a); champ(a); tour(a)
    for t in (1, 2, 3): chantier(t)
    personnages(); mammouth(); icones(); icone_appli()
    json.dump(META, open(os.path.join(ICI, "..", "data", "sprites.json"), "w"), indent=0)
    print(len(META), "images")
