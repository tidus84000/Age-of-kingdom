#!/usr/bin/env python3
"""Repères des bâtiments : un écusson par fonction, une couleur par famille (vie, récolte, armée, défense)."""
import math, os
import cairocffi as cairo
from PIL import Image
import json
SPRITES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sprites")
VIE, RECOLTE, ARMEE, DEFENSE, ESPACE = "#2f7d5b", "#b9741a", "#a8332b", "#43556b", "#6a3f9e"
BLANC = (1, .98, .93)
rgb = lambda h: [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]


class Crayon:
    def __init__(s, c, fond): s.c, s.fond = c, rgb(fond)
    def plein(s, pts, creux=False):
        s.c.new_path(); [s.c.line_to(*p) for p in pts]; s.c.close_path(); s.c.set_source_rgb(*(s.fond if creux else BLANC)); s.c.fill_preserve(); s.c.set_line_width(1.2); s.c.stroke()
    def trait(s, pts, e=3, creux=False):
        s.c.new_path(); [s.c.line_to(*p) for p in pts]; s.c.set_source_rgb(*(s.fond if creux else BLANC)); s.c.set_line_width(e); s.c.stroke()
    def rond(s, x, y, r, creux=False, e=0, a0=0, a1=2 * math.pi):
        s.c.new_path(); s.c.arc(x, y, r, a0, a1); s.c.set_source_rgb(*(s.fond if creux else BLANC))
        if e: s.c.set_line_width(e); s.c.stroke()
        else: s.c.fill()
    def courbe(s, d, creux=False, e=0):
        s.c.new_path(); s.c.move_to(*d[0]); [s.c.curve_to(*q) for q in d[1:]]; s.c.set_source_rgb(*(s.fond if creux else BLANC))
        if e: s.c.set_line_width(e); s.c.stroke()
        else: s.c.close_path(); s.c.fill()
    def tourner(s, a, f, x=0, y=0): s.c.save(); s.c.translate(x, y); s.c.rotate(a); f(); s.c.restore()
    def boite(s, x, y, l, h, creux=False): s.plein([(x, y), (x + l, y), (x + l, y + h), (x, y + h)], creux)


def foyer(p):
    p.courbe([(0, -15), (2, -7, 12, -3, 11, 5), (10, 12, 4, 14, 0, 14), (-6, 14, -11, 10, -11, 4), (-11, -1, -8, -3, -7, -7), (-5, -5, -4, -4, -3, -2), (0, -6, 1, -10, 0, -15)])
    p.courbe([(1, 1), (4, 4, 5, 6, 4, 9), (3, 12, -3, 12, -4, 9), (-5, 6, 0, 5, 1, 1)], True)
def hutte(p): p.plein([(-14, 0), (0, -13), (14, 0)]); p.boite(-9.5, 0, 19, 12); p.boite(-3, 4, 6, 8.6, True)
def depot(p): p.boite(-12, -11, 24, 23); [p.trait(x, 2, True) for x in ([(-12, -4), (12, -4)], [(-12, 12), (12, -4)], [(-12, -4), (12, 12)])]
def champ(p):
    p.trait([(0, 15), (0, -8)], 2.4)
    for y in (-6, 0, 6):
        for s in (-1, 1): p.courbe([(s * .8, y + 4), (s * 2, y - 3, s * 6, y - 5, s * 9, y - 5), (s * 9, y, s * 6, y + 4, s * .8, y + 4)])
    p.courbe([(0, -7), (-4, -10, -3, -14, 0, -16), (3, -14, 4, -10, 0, -7)])
def enclos(p):  # tête de mouton
    for a in range(7): p.rond(9 * math.cos(math.pi + a * math.pi / 6), -4 + 8 * math.sin(math.pi + a * math.pi / 6), 5)
    p.boite(-8, -6, 16, 6); [p.courbe([(s * 7, -3), (s * 12, -5, s * 16, -2, s * 16, 1), (s * 12, 3, s * 8, 2, s * 7, -3)]) for s in (-1, 1)]
    p.courbe([(-7, -4), (-7, 6, -4, 14, 0, 14), (4, 14, 7, 6, 7, -4)]); p.c.new_path(); [p.rond(s * 3.2, 1.5, 1.5, True) for s in (-1, 1)]; p.rond(0, 9.5, 1.6, True)
def mine(p):  # pioche
    def f(): p.trait([(0, -9), (0, 16)], 3.6); p.courbe([(-15, -5), (-9, -14, 9, -14, 15, -5), (8, -9.5, -8, -9.5, -15, -5)])
    p.tourner(.7, f, 1, 0)
def fonderie(p):  # enclume
    p.plein([(-9, -8), (13, -8), (13, -3), (5, 1), (4, 5), (9, 10), (-7, 10), (-2, 5), (-3, 1), (-9, -3)]); p.plein([(-16, -7), (-9, -7), (-9, -2)])
def _goutte(p, y=0): p.courbe([(0, -15 + y), (5, -6 + y, 10, -1 + y, 10, 5 + y), (10, 11 + y, 5, 14 + y, 0, 14 + y), (-5, 14 + y, -10, 11 + y, -10, 5 + y), (-10, -1 + y, -5, -6 + y, 0, -15 + y)]); p.rond(0, 5 + y, 6, True, 2, .3, 1.5)
def derrick(p): _goutte(p)
def plateforme(p):
    p.c.save(); p.c.scale(.78, .78); _goutte(p, -5); p.c.restore()
    p.courbe([(-15, 12), (-11, 8, -9, 8, -5, 12), (-2, 15, 2, 15, 5, 12), (9, 8, 11, 8, 15, 12)], e=2.8)
def centrale(p): p.plein([(3, -16), (-9, 2), (-1, 2), (-4, 16), (10, -4), (2, -4)])
def marche(p): p.rond(0, 0, 13); p.rond(0, 0, 9.8, True, 1.6); p.trait([(0, -5.5), (0, 5.5)], 3.2, True)
def port(p):
    p.rond(0, -11, 3.2, e=2.6); p.trait([(0, -7), (0, 13)], 3.2); p.trait([(-6, -3), (6, -3)], 3); p.rond(0, 2, 11.5, e=3.2, a0=.25, a1=math.pi - .25)
    for s in (-1, 1): p.plein([(s * 15, 5), (s * 8, 5), (s * 12.5, -1)])
def universite(p): p.plein([(0, -11), (17, -3), (0, 5), (-17, -3)]); p.plein([(-9, 3), (0, 7.5), (9, 3), (9, 9), (0, 13), (-9, 9)]); p.trait([(14, -2), (14, 8)], 2); p.rond(14, 9, 2)
def camp(p):  # épées croisées
    def ep(): p.plein([(-2, 5), (-2, -13), (0, -17), (2, -13), (2, 5)]); p.trait([(-6, 6), (6, 6)], 3); p.trait([(0, 7), (0, 14)], 3.2)
    p.tourner(.75, ep); p.tourner(-.75, ep)
def atelier(p):  # engrenage
    for k in range(8): p.tourner(k * math.pi / 4, lambda: p.plein([(-3.4, -9), (-2.4, -15), (2.4, -15), (3.4, -9)]))
    p.rond(0, 0, 11); p.rond(0, 0, 4.8, True)
def eglise(p): p.boite(-4, -13, 8, 26); p.boite(-13, -4, 26, 8)
def chateau(p):
    p.boite(-13, -6, 26, 19); [p.boite(x, -13, 5.5, 8) for x in (-13, -2.75, 7.5)]
    p.boite(-3.5, 5, 7, 8.6, True); p.rond(0, 5, 3.9, True)
def aerodrome(p):  # avion vu de dessus
    p.courbe([(0, -17), (3, -13, 3, -9, 3, -5), (3, 0, 2, 8, 0, 15), (-2, 8, -3, 0, -3, -5), (-3, -9, -3, -13, 0, -17)]); p.plein([(0, -6), (16, 4), (16, 7), (0, 3), (-16, 7), (-16, 4)]); p.plein([(0, 8), (6.5, 13), (6.5, 15), (0, 13), (-6.5, 15), (-6.5, 13)])
def serveur(p):  # puce
    p.boite(-9, -9, 18, 18); p.boite(-4, -4, 8, 8, True)
    for x in (-5.5, 0, 5.5): [p.trait(q, 2.2) for q in ([(x, -14), (x, -9)], [(x, 9), (x, 14)], [(-14, x), (-9, x)], [(9, x), (14, x)])]
def _fusee(p): p.courbe([(0, -17), (6, -11, 6, -2, 5, 7), (2, 7, -2, 7, -5, 7), (-6, -2, -6, -11, 0, -17)]); [p.plein([(s * 5, 0), (s * 11, 9), (s * 5, 7)]) for s in (-1, 1)]
def silo(p):  # missile, marqué du danger
    def f(): _fusee(p); p.trait([(-5, -6), (5, -6)], 2.2, True); p.plein([(-3, 9.5), (3, 9.5), (0, 16)])
    p.tourner(.7, f, 0, 1)
def fusee(p): _fusee(p); p.rond(0, -5, 2.6, True); p.plein([(-3, 9.5), (3, 9.5), (0, 17)])
def dome(p):  # bouclier
    p.courbe([(0, -15), (5, -11, 9, -10, 13, -10), (13, 3, 9, 10, 0, 16), (-9, 10, -13, 3, -13, -10), (-9, -10, -5, -11, 0, -15)]); p.plein([(2, -8), (-5, 2), (-1, 2), (-2, 9), (5, -1), (1, -1)], True)
def tour(p):  # viseur
    p.rond(0, 0, 10, e=3); p.rond(0, 0, 2.6)
    for k in range(4): p.tourner(k * math.pi / 2, lambda: p.trait([(0, -7), (0, -16)], 3))
def iem(p):  # éclair au milieu de ses ondes : l'impulsion du centre de données
    p.plein([(2, -11), (-6, 2), (-1, 2), (-2, 11), (6, -3), (1, -3)])
    for r in (11, 16): [p.rond(0, 0, r, e=2.8, a0=m - .62, a1=m + .62) for m in (0, math.pi)]
def station(p):  # astéroïde et anneau
    p.rond(0, 0, 8.5); p.c.save(); p.c.rotate(-.45); p.c.scale(1, .32); p.rond(0, 0, 17, e=3.4, a0=-.35 + math.pi * 0, a1=math.pi + .35); p.c.restore()
def terraformeur(p):  # pousse
    p.trait([(0, 15), (0, -2)], 3); p.courbe([(0, 2), (-3, -8, -9, -11, -15, -10), (-14, -2, -9, 3, 0, 2)]); p.courbe([(0, -3), (1, -12, 8, -16, 15, -15), (15, -7, 9, -1, 0, -3)])
def portail(p): p.rond(0, 0, 13, e=3.6); p.rond(0, 0, 7.4, e=2.6, a0=.4, a1=5.2); p.rond(0, 0, 2.6)


FAMILLES = {VIE: [foyer, hutte, universite, eglise, marche, port], RECOLTE: [depot, champ, enclos, mine, fonderie, derrick, plateforme, centrale, station, terraformeur],
            ARMEE: [camp, atelier, aerodrome, serveur, silo], DEFENSE: [tour, chateau, dome, iem], ESPACE: [fusee, portail]}
if __name__ == "__main__":
    os.makedirs("/tmp/fiches", exist_ok=True)
    for couleur, l in FAMILLES.items():
        for f in l:
            s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 96, 96); c = cairo.Context(s); c.set_line_cap(1); c.set_line_join(1); c.translate(48, 48); c.scale(2, 2)
            c.arc(0, .8, 23, 0, 7); c.set_source_rgba(0, 0, 0, .45); c.fill(); c.arc(0, 0, 22, 0, 7); c.set_source_rgb(*BLANC); c.fill(); c.arc(0, 0, 19.8, 0, 7); c.set_source_rgb(*rgb(couleur)); c.fill()
            c.scale(.84, .84); f(Crayon(c, couleur)); s.write_to_png(os.path.join(SPRITES, f"r_{f.__name__}.png")); json.dump([48, 48, 24, 24, 1, 1], open(f"/tmp/fiches/r_{f.__name__}.json", "w"))
