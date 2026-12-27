#!/usr/bin/env python3
"""Bruits d'attaque : un par unité et par époque, un par bâtiment, et le choc sur chaque matière.

Tout est calculé, sans aucun enregistrement. Le métal est simulé par ses vibrations propres : une lame
est une barre d'acier dont on additionne les modes, chacun s'éteignant à sa vitesse. Quand deux lames
se heurtent, les deux résonnent, rebondissent l'une sur l'autre, puis glissent.

  python3 outils/generer_combat.py            tout refaire
  python3 outils/generer_combat.py melee_3    un seul bruit
"""
import os, subprocess, sys, wave
import numpy as np
import generer_sons as g
g.R = R = 44100
from generer_sons import t, env, filtre, bruit, tambour, suite, salle
D = os.path.join(g.D, "combat")
rng = np.random.default_rng(7); g.rng = rng
u = rng.uniform

# ------------------------------------------------------------------ matières

def modes(f, dur, amorti=1.0, n=9, clair=7000, torsion=4.6, dur_max=1.4):
    """Une barre d'acier qui vibre : modes de flexion (1, 2.76, 5.4, 8.9…) et de torsion, dédoublés."""
    x = t(dur); s = np.zeros(len(x)); l = []
    for k in range(n): l.append((f * ((2 * k + 3) / 3) ** 2, 1.0))
    for k in range(1, 6): l.append((f * torsion * k * u(.97, 1.03), .7))
    for fr, a in l:
        if fr > 17000: continue
        a *= u(.35, 1) * np.exp(-(fr / clair) ** 2) * min(1, (fr / 900) ** .7)
        # La main qui tient la poignée étouffe vite les graves : ce qui reste, c'est le chant clair de l'acier
        k = (4.6 + 5.5 * (fr / 5000) ** 1.1 + 16 * np.exp(-(fr / 1100) ** 2)) * amorti; a *= 1 - .55 * np.exp(-(fr / 1300) ** 2)
        for det in (1, 1 + u(.0012, .005)): s += a * .6 * np.sin(2 * np.pi * fr * det * x + u(0, 6.28)) * np.exp(-x * k * u(.85, 1.2))
    return s * np.minimum(1, x / .0004)

def contact(d=.012, haut=2500): return filtre(bruit(d), haut) * env(t(d), .0002, 420)
def plaque(f, dur=.5, amorti=2.2, n=26, clair=4200):
    """Tôle, bouclier, blindage : beaucoup de modes serrés, vite étouffés."""
    x = t(dur); s = np.zeros(len(x))
    for k in range(n):
        fr = f * (1 + k * .73 + u(-.2, .2)) ** 1.12; s += u(.3, 1) * np.exp(-(fr / clair) ** 2) * np.sin(2 * np.pi * fr * x + u(0, 6)) * np.exp(-x * (7 + fr / 420) * amorti)
    return s / 3 * np.minimum(1, x / .0005)

def bois(f=180, dur=.3, sec=1.0):
    x = t(dur); s = sum(a * np.sin(2 * np.pi * f * r * u(.98, 1.02) * x) * np.exp(-x * k * sec) for r, a, k in ((1, 1, 24), (2.4, .7, 38), (4.1, .5, 60), (6.6, .35, 85), (9.3, .2, 110)))
    return s + filtre(bruit(dur), 500, 4500) * env(x, .0006, 75 * sec) * .8
def craque(d=.35, n=14): return suite(*[(u(0, d) ** 1.4, filtre(bruit(.02), u(700, 1500), u(2500, 6500)) * env(t(.02), .0004, 260) * u(.3, 1)) for _ in range(n)])
def pierre(f=520, dur=.3):
    x = t(dur); return filtre(bruit(dur), 300, 5200) * env(x, .0006, 42) + sum(np.sin(2 * np.pi * f * r * x) * np.exp(-x * (60 + 25 * r)) * .5 for r in (1, 1.7, 2.9, 4.3)) + tambour(95, dur, 26) * .8
def gravats(d=.5, n=26, f=2200): return suite(*[(u(.02, d) , filtre(bruit(.025), u(500, f), u(f + 500, 7000)) * env(t(.025), .0005, 190) * u(.1, .6)) for _ in range(n)])
def corps(force=1.0): return suite((0, tambour(u(95, 120), .16, 30) * force), (0, filtre(bruit(.12), 250, 1500) * env(t(.12), .002, 45) * .7 * force))
def cuir(): return filtre(bruit(.09), 500, 2600) * env(t(.09), .002, 60)
def mailles(n=16, d=.16): return suite(*[(u(0, d), modes(u(2300, 3900), .07, 7, 3, 9000) * u(.1, .35)) for _ in range(n)])

def fend(d=.2, f=900, f1=2600, force=1.0):
    """L'air fendu par une arme."""
    x = t(d); n = bruit(d); c = np.clip(x / d, 0, 1); s = np.zeros(len(x))
    for k in range(6): fr = f * (f1 / f) ** (k / 5); s += filtre(n, fr * .75, min(fr * 1.3, 18000)) * np.exp(-((c - .25 - k * .11) / .16) ** 2)
    return s * force
def glisse(f, d=.28, monte=1.35):
    """Acier contre acier qui racle : un frottement qui excite les modes des deux lames."""
    x = t(d); n = bruit(d) * (.55 + .45 * np.sign(np.sin(2 * np.pi * np.cumsum(u(90, 130) + 170 * x / d) / R))); s = np.zeros(len(x))
    for r in (2.76, 4.6, 5.4, 8.93, 9.2, 13.3):
        fr = f * r
        if fr > 14000: continue
        s += filtre(n, fr * .985, fr * 1.015) * 3.2 * u(.5, 1) + filtre(n, fr * monte * .95, min(fr * monte * 1.05, 19000)) * .7 * (x / d)
    return s * np.sin(np.pi * np.clip(x / d, 0, 1)) ** .7

def lames(f1, f2, force=1.0, dur=.9, amorti=1.0, rebonds=3, racle=.0, clair=7500):
    """Deux lames qui se heurtent."""
    l = []; q = 0.0; a = 1.0
    for k in range(1 + rebonds):
        l += [(q, (modes(f1, dur, amorti, clair=clair) + modes(f2, dur, amorti * 1.15, clair=clair) * .85) * a), (q, contact() * 2.4 * a)]
        q += u(.011, .034) * (1 + .3 * k); a *= u(.32, .55)
    if racle: l.append((q * .7, glisse(f1, u(.18, .32)) * racle))
    return suite(*l) * force

# ------------------------------------------------------------------ armes blanches ; bat : l'arme frappe un bâtiment

def tranche(f1, f2, air=.5, poids=.0, amorti=1.0, racle=.25, dur=.8, bouclier=0, rebonds=3, clair=7500):
    def fab(v, bat=False):
        q = (.94, 1.0, 1.07)[v]; d = .1
        if bat:  # la lame mord et s'arrête net : presque plus de résonance
            return salle(suite((0, fend(.17, 700, 2300) * air), (d, modes(f1 * q, .3, amorti * 4.5, clair=clair * .8) * .75), (d, contact(.02, 1500) * 2.2), (d, tambour(120, .16, 30) * (.7 + poids))), .4, .12)
        l = [(0, fend(.17, 700, 2600) * air), (d, lames(f1 * q, f2 * q, 1, dur, amorti, rebonds + (v == 1), racle * (.5, 1.5, 1)[v], clair))]
        if poids: l.append((d, tambour(105, .2, 24) * poids))
        if bouclier and v != 1: l.append((d + .004, plaque(bouclier, .45) * 1.3))
        if v == 2: l.append((d + u(.13, .2), lames(f1 * 1.12, f2 * .95, .5, dur * .7, amorti * 1.3, 1, 0, clair)))  # parade et riposte
        return salle(suite(*l), .55, .16, 5200)
    return fab
def pique(manche=210, pointe=900, air=.35, gros=0.0):
    def fab(v, bat=False):
        q = (.93, 1, 1.08)[v]; l = [(0, fend(.12, 1100, 3200) * air), (.08, bois(manche * q, .25, 1.2) * .8), (.08, contact(.015, 1800) * 1.6)]
        if pointe: l.append((.08, modes(pointe * q, .5 if not bat else .2, 1.8 if not bat else 5, clair=8000) * (.75 if not bat else .5)))
        if not bat: l += [(.085, plaque(u(420, 520), .3, 3) * .55 if pointe and v != 1 else cuir() * .9), (.09, corps(.6))]
        if gros: l.append((.08, tambour(100, .2, 24) * gros))
        return salle(suite(*l), .4, .12)
    return fab
def assomme(f=120, bois_f=240, air=.4):
    def fab(v, bat=False): q = (.92, 1, 1.1)[v]; return salle(suite((0, fend(.15, 400, 1400) * air), (.1, bois(bois_f * q, .22, 1.3)), (.1, corps(1.2) if not bat else tambour(f * q, .22, 20) * 1.3)), .35, .12)
    return fab
def sabots(n=3, f=110, fer=.25): return suite(*[(k * .105 + u(0, .014), suite((0, tambour(f * u(.9, 1.1), .1, 36) * .9), (0, filtre(bruit(.06), 200, 1800) * env(t(.06), .001, 65) * .6), (0, modes(1900, .05, 8, 2) * fer))) for k in range(n)])
def monture(coup, armure=.4, n=3):
    def fab(v, bat=False): c = coup(v, bat); return suite((0, sabots(n) * .75), (.1, c / abs(c).max() * 1.25), (.06, mailles(12) * armure))
    return fab

def gueule(f=90, d=.7, grave=1.0, rauque=.6, monte=.3, voyelle=(520, 1150)):
    """Un cri de bête : cordes vocales rauques, filtrées par la gorge."""
    x = t(d); c = x / d; f0 = f * (1 + monte * np.sin(np.pi * c) + .05 * filtre(bruit(d), haut=18) * 8); ph = 2 * np.pi * np.cumsum(f0) / R
    s = sum(np.sin(ph * h + h * h * .7) / h ** .75 for h in range(1, 34)) * (1 - rauque * .5 + rauque * .5 * np.sin(ph * .5 + 2 * filtre(bruit(d), haut=60)))
    s = s + bruit(d) * rauque * 1.6 * (.4 + .6 * np.maximum(0, np.sin(ph)))
    return (filtre(s, voyelle[0] * .6, voyelle[0] * 1.5) + filtre(s, voyelle[1] * .8, voyelle[1] * 1.25) * .6 + filtre(s, haut=260) * .5 * grave) * np.minimum(1, x / .05) * np.clip((1 - c) / .45, 0, 1) ** 1.3
def griffes(f=1700): return suite(*[(k * .022, filtre(bruit(.11), f * (1 + k * .15), 9000) * np.sin(np.pi * t(.11) / .11) ** 1.5 * .8) for k in range(3)])
def bete(cri, coup): return lambda v, bat=False: salle(suite((0, cri(v)), (.2, coup(v, bat))), .8, .2)

# ------------------------------------------------------------------ tir

def corde(f=150, fort=1.0):
    x = t(.3); s = sum(np.sin(2 * np.pi * f * h * x * (1 - .12 * x)) * np.exp(-x * (20 + 9 * h)) / h ** .8 for h in range(1, 9)); return (s * np.minimum(1, x / .0008) + filtre(bruit(.3), 900, 5000) * env(x, .0006, 130)) * fort
def fleche(d=.28, f=2600): x = t(d); return filtre(bruit(d), f * .6, f * 2.1) * (.7 + .3 * np.sin(2 * np.pi * 38 * x)) * np.sin(np.pi * x / d) ** 1.6 * .55
def arc(f, grince=.0, fort=1.0): return lambda v, bat=False: suite((0, filtre(bruit(.12), 350, 1100) * np.linspace(0, 1, len(t(.12))) ** 2 * grince), (.11, corde(f * (.93, 1, 1.08)[v], fort)), (.112, bois(260, .1, 2.2) * .35), (.13, fleche(.27, u(2300, 3000))))
def arbalete(f, n=1, pas=.0): return lambda v, bat=False: salle(suite(*[(k * pas + u(0, .012), suite((0, modes(1500, .06, 9, 3) * .6), (.018, bois(310 * (.94, 1, 1.07)[v], .13, 1.6) * 1.1), (.018, corde(f, .8)), (.03, fleche(.2, 3300)))) for k in range(n)]), .3, .1)
def fronde(v, bat=False): x = t(.42); q = (.9, 1, 1.12)[v]; return suite((0, filtre(bruit(.42), 350, 1700) * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(5 + 26 * x * q) / R)) ** 2 * np.minimum(1, x / .12)), (.4, cuir() * 1.6), (.41, fleche(.22, 1700) * 1.2))

def coup_feu(claque=1.0, corps_f=90, long=.55, sourd=2600, grave=1.0, k=9):
    """Onde de choc très brève, souffle qui s'assombrit, puis grave."""
    x = t(long); onde = np.zeros(len(x)); m = int(R * .0011); onde[:m] = np.linspace(1, -1, m) * 3.2 * claque
    n = bruit(long); s = filtre(n, 900, 9000) * np.exp(-x * 55) * 1.5 * claque + filtre(n, 250, sourd) * np.exp(-x * k * 1.6) * 1.3 + filtre(n, haut=420) * np.exp(-x * k) * 1.3 * grave
    return onde + s + tambour(corps_f, long, k * 1.3, .9) * .9 * grave
def echo(s, retards=(.11, .19, .31), a=.3, sourd=1900): b = filtre(s, haut=sourd); return suite((0, s), *[(r * u(.93, 1.07), b * a / (1 + i * .8)) for i, r in enumerate(retards)])
def silex(v, bat=False): q = (.93, 1, 1.07)[v]; return salle(echo(suite((0, modes(1900, .05, 9, 3) * .5), (.025, filtre(bruit(.07), 1500, 9000) * env(t(.07), .004, 35) * .7), (.07, coup_feu(.8, 100 * q, .6, 2200, 1.1, 8)))), 1.0, .22, 2600)
def fusil(claque=1.0, f=105, culasse=True, loin=.28, long=.5): return lambda v, bat=False: salle(suite((0, echo(coup_feu(claque, f * (.94, 1, 1.06)[v], long, 3000, .9, 11), a=loin)), *([(.34, modes(2100, .05, 10, 3) * .35), (.4, modes(1500, .06, 10, 3) * .4)] if culasse else [])), 1.1, .22, 3000)
def rafale(n=5, pas=.075, f=120, claque=.8, douille=True, sourd=3200, long=.16, k=26): return lambda v, bat=False: salle(suite(*[(i * pas * u(.97, 1.03), coup_feu(claque * u(.85, 1), f * u(.95, 1.05), long, sourd, .7, k) * (1 - i * .04)) for i in range(n + (0, 1, -1)[v])], *([(pas * n + u(.05, .3), modes(u(2600, 4200), .12, 4, 4, 9000) * .13) for _ in range(5)] if douille else [])), .9, .2, 2800)
def canon(f=60, claque=.6, long=1.0, roue=False, k=5): return lambda v, bat=False: salle(echo(suite((0, coup_feu(claque, f * (.93, 1, 1.07)[v], long, 1500, 1.7, k)), *([(.12, bois(130, .3) * .3), (.2, craque(.3, 8) * .2)] if roue else [])), (.17, .33, .55), .35, 900), 1.7, .28, 1500)
def fusee(d=.75, f=500, depart=1.0, siffle=.0, n=1, pas=.12):
    def un(v): x = t(d); s = filtre(bruit(d), f * (.9, 1, 1.12)[v], 5200) * np.minimum(1, x / .03) * np.exp(-x * 3.2) + filtre(bruit(d), haut=500) * np.exp(-x * 5) * 1.1; return suite((0, coup_feu(.4, 95, .25, 1800, 1, 18) * depart), (.02, s * 1.1), (.05, np.sin(2 * np.pi * np.cumsum(1900 - 1100 * t(d) / d) / R) * np.exp(-t(d) * 4) * siffle))
    return lambda v, bat=False: salle(suite(*[(i * pas, un(v)) for i in range(n)]), 1.0, .22, 2600)
def energie(f0=1900, f1=180, d=.35, k=10, dur=.35, grave=.0, charge=.0, n=1, pas=.09, gresille=.3):
    """Décharge : le son plonge très vite ; charge = condensateurs qui montent avant le tir."""
    def un(v):
        q = (.92, 1, 1.09)[v]; x = t(d); f = f1 * q + (f0 - f1) * q * np.exp(-x * 22); ph = 2 * np.pi * np.cumsum(f) / R
        s = (np.sin(ph + 1.8 * np.sin(ph * 1.5)) + dur * np.tanh(3 * np.sin(ph * .5))) * env(x, .0015, k) + filtre(bruit(d), 2500, 11000) * env(x, .0008, 38) * .7
        s += filtre(bruit(d), 1500, 8000) * (rng.random(len(x)) < .02) * np.exp(-x * 7) * 5 * gresille + tambour(70, d, 11) * grave
        return s
    def fab(v, bat=False):
        l = [(charge + i * pas, un(v)) for i in range(n)]
        if charge: x = t(charge); l.append((0, np.sin(2 * np.pi * np.cumsum(180 + 1500 * (x / charge) ** 2.5) / R) * (x / charge) ** 2 * .5))
        return salle(suite(*l), .8, .22, 4200)
    return fab
def foudre(v, bat=False):
    d = .9; x = t(d); s = np.zeros(len(x)); q = 0
    while q < .3: i = int(q * R); b = filtre(bruit(.03), 1200, 14000) * env(t(.03), .0002, 160) * u(.4, 1.6); s[i:i + len(b)] += b; q += u(.003, .03)
    return salle(s * 1.6 + filtre(bruit(d), haut=380) * env(x, .03, 4.5) * 2.2 + coup_feu(.9, 65, d, 2400, 1.2, 6) * .8, 1.6, .28, 1700)
def bras(f=95, bois_=True, pierre_=True): return lambda v, bat=False: salle(suite((0, modes(900, .08, 8, 3) * .5), (.02, craque(.22, 12) * .8), (.0, filtre(bruit(.26), 180, 700) * np.linspace(.2, 1, len(t(.26))) ** 2 * (.6 + .4 * np.sin(2 * np.pi * 31 * t(.26)))), (.25, tambour(f * (.92, 1, 1.08)[v], .35, 12) * 1.5), (.25, bois(140, .35, .7) * 1.3), (.27, fend(.5, 250, 900) * 1.3)), .8, .16, 2200)
def plus(a, b, da=0.0, db=0.0, ka=1.0, kb=1.0):
    def fab(v, bat=False): x, y = a(v, bat), b(v, bat); return suite((da, x / abs(x).max() * ka), (db, y / abs(y).max() * kb))
    return fab
def moteur(f=30, d=.7, k=1.0):
    def fab(v, bat=False): x = t(d); ph = 2 * np.pi * np.cumsum(f * (1 + .5 * x / d)) / R; return filtre(sum(np.sin(ph * h + h * h) / h ** .5 for h in range(1, 24)) + bruit(d) * .7, 60, 1300) * np.sin(np.pi * x / d) ** .6 * k
    return fab
def servo(f=300, d=.3): return lambda v, bat=False: np.sin(2 * np.pi * np.cumsum(f + f * 1.2 * np.sin(np.pi * t(d) / d)) / R) * np.sin(np.pi * t(d) / d) * .6 + filtre(bruit(d), 2000, 5000) * .08
def belier(f=75, fer=.0, chaine=.6): return lambda v, bat=False: salle(suite((0, filtre(bruit(.3), 250, 800) * np.sin(np.pi * t(.3) / .3) * .4), (.1, mailles(10, .2) * chaine), (.3, tambour(f * (.93, 1, 1.07)[v], .5, 9) * 1.7), (.3, bois(110, .4, .6) * 1.3), (.3, plaque(210, .6, 1.4) * fer), (.31, craque(.4, 14) * .8)), .9, .2, 1900)
def foreuse(v, bat=False): d = .8; x = t(d); return salle(moteur(55, d)(v) + glisse(620, d) * .7 + filtre(bruit(d), 1500, 7000) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 46 * x))) * .5, .5, .15)
trompe = lambda v: (lambda x: (lambda ph: sum(np.sin(ph * h) / h ** .55 for h in range(1, 12)))(2 * np.pi * np.cumsum(310 + (190 + 40 * v) * np.sin(np.pi * np.clip(x / .75, 0, 1)) + 28 * np.sin(2 * np.pi * 29 * x)) / R) * np.minimum(1, x / .06) * np.clip((.95 - x) / .3, 0, 1) * .3 + filtre(bruit(.95), 500, 3000) * .5 * np.exp(-x * 3))(t(.95))

pietine = lambda v, bat=False: suite((0, tambour(62, .4, 9) * 1.8), (0, pierre(200, .25) * .5), (.03, craque(.2, 7) * .5))

# ------------------------------------------------------------------ qui fait quel bruit (type_âge : l'âge où l'unité prend ce nom)

SONS = {
    # Outils des villageois
    "villageois_0": (assomme(130, 300), .45), "villageois_5": (tranche(820, 1500, .3, .3, 2.6, 0, .35, 0, 1), .45), "villageois_8": (plus(servo(420, .2), tranche(1000, 1700, .2, .2, 3, 0, .3, 0, 0), 0, .08, .3), .45), "villageois_9": (energie(1500, 300, .18, 22), .4),
    # Fantassins : hache de bronze, épée de fer, épée longue et écu, rapière et rondache
    "melee_1": (tranche(560, 830, .6, .8, 2.1, .05, .5, 300, 1, 5200), .62), "melee_2": (tranche(690, 960, .5, .4, 1.25, .25, .7, 380, 2, 6800), .62), "melee_3": (tranche(610, 745, .6, .6, .8, .35, 1.0, 330, 3), .66), "melee_4": (tranche(930, 1130, .5, .1, .85, .6, .85, 520, 2, 9500), .56),
    "melee_5": (plus(lambda v, b=False: suite((0, filtre(bruit(.2), 3000, 9000) * np.linspace(.3, 1, len(t(.2))) * .3), (.05, fend(.16, 400, 1300))), canon(82, .8, .7, False, 8), 0, .22, .4), .72),
    "melee_6": (rafale(6, .082, 125, .85), .62), "melee_7": (rafale(4, .062, 150, .45, True, 2300, .12, 34), .5), "melee_8": (rafale(5, .055, 170, .9, False, 4200, .11, 36), .55), "melee_9": (energie(1700, 210, .3, 12, .5, .5), .52),
    # Lances : bois et silex, bronze, fer sur bouclier, hallebarde, forêt de piques, baïonnette
    "lance_0": (pique(230, 0), .5), "lance_1": (pique(215, 1050), .54), "lance_2": (plus(pique(200, 880), lambda v, b=False: plaque(290, .5, 1.6) if not b else cuir(), 0, .085, 1, .75), .6), "lance_3": (tranche(480, 720, .8, .9, 1.3, .1, .7, 260, 1, 5600), .66), "lance_4": (plus(pique(185, 980), pique(205, 1120), 0, .07, 1, .7), .58),
    "lance_5": (plus(silex, pique(260, 1250), 0, .3, 1, .55), .66), "lance_6": (fusee(.6, 420, 1.4), .7), "lance_7": (fusee(.8, 560, 1.0, .25), .7), "lance_8": (fusee(.65, 800, .7, .5), .66), "lance_9": (energie(2600, 420, .4, 9, .2, .2, .08), .52),
    # Tireurs
    "tir_0": (fronde, .5), "tir_1": (arc(165, .3), .5), "tir_2": (arc(215, .5, 1.15), .52), "tir_3": (arbalete(120), .56), "tir_4": (silex, .68), "tir_5": (fusil(1.0, 110), .66), "tir_6": (rafale(7, .068, 105, .95), .66), "tir_7": (fusil(1.5, 80, True, .5, .7), .74), "tir_8": (fusil(.35, 160, False, .1, .22), .5), "tir_9": (energie(2300, 260, .26, 14, .35), .5),
    # Montés : sabre au galop, lance de joute, sabre lourd, sabre et pistolet, puis chenilles
    "monte_2": (monture(tranche(740, 1010, .5, .2, 1.2, .2, .6, 0, 1)), .62), "monte_3": (monture(plus(pique(150, 640, .5, .8), lambda v, b=False: plaque(240, .6, 1.2) if not b else bois(150), 0, .08, 1, .9), .8), .68), "monte_4": (monture(tranche(800, 990, .6, .2, .75, .4, .9, 410, 2, 8500), .6), .62), "monte_5": (monture(plus(silex, tranche(900, 1200, .4, 0, .9, .3, .6, 0, 1), 0, .22, .9, .6), .2), .66),
    "monte_6": (plus(canon(74, .9, .8, False, 7), moteur(26), 0, .1, 1, .3), .78), "monte_7": (plus(canon(56, 1.0, 1.1, False, 5), moteur(22), 0, .15, 1, .3), .84), "monte_8": (plus(canon(92, .8, .6, False, 9), servo(520, .3), 0, .16, 1, .2), .74), "monte_9": (plus(servo(240, .3), energie(1300, 90, .5, 8, .6, 1.0), 0, .16, .35), .66),
    # Siège
    "siege_3": (bras(82), .74), "siege_4": (canon(64, .55, 1.1, True), .84), "siege_5": (canon(52, .75, 1.2, True, 4.5), .88), "siege_6": (canon(46, 1.0, 1.4, False, 4), .92), "siege_7": (fusee(1.0, 380, 1.2, .1, 3, .16), .8), "siege_8": (energie(3600, 120, .6, 7, .3, 1.4, .3), .74), "siege_9": (energie(900, 60, .8, 5, .8, 1.6, .25), .8),
    "belier_2": (belier(80), .74), "belier_3": (belier(70, .8), .78), "belier_5": (plus(belier(64, 1.1), lambda v, b=False: filtre(bruit(.35), 2500, 9000) * env(t(.35), .01, 9), 0, .32, 1, .4), .8), "belier_6": (plus(moteur(24, .8), belier(56, 1.8, 0), 0, .1, .6), .8), "belier_9": (foreuse, .66),
    # Marine
    "navire_2": (arbalete(95, 4, .07), .58), "navire_3": (plus(arbalete(80, 3, .09), lambda v, b=False: craque(.3, 9), 0, .1, 1, .3), .6), "navire_4": (lambda v, b=False: suite(*[(k * .13 + u(0, .04), canon(66 + k * 3, .5, .8, k == 0, 6)(v) * u(.7, 1)) for k in range(3)]), .84), "navire_5": (canon(60, .9, 1.0, False, 5.5), .84), "navire_6": (lambda v, b=False: suite((0, canon(54, 1.1, 1.0)(v)), (.16, canon(56, 1.1, 1.0)(v) * .9)), .88), "navire_8": (fusee(1.0, 700, .8, .35), .72), "navire_9": (energie(1500, 130, .45, 8, .5, .8, 0, 2, .13), .64),
    "bombarde_4": (canon(44, .5, 1.5, True, 3.6), .9), "bombarde_6": (lambda v, b=False: suite((0, canon(36, 1.2, 1.7, False, 3)(v)), (.09, canon(38, 1.1, 1.6, False, 3)(v) * .8)), .95), "bombarde_8": (energie(4200, 80, .9, 5, .3, 1.8, .4), .8),
    "peche_1": (assomme(110, 210), .4), "peche_3": (assomme(105, 190), .4), "peche_5": (plus(assomme(90, 170), moteur(28, .5), 0, 0, 1, .3), .4), "peche_8": (servo(300), .3), "transport_1": (assomme(90, 150), .4), "transport_4": (assomme(80, 140), .4), "transport_6": (rafale(3, .09, 120), .4), "transport_8": (energie(), .4),
    # Ciel
    "ballon_5": (assomme(120, 260), .35), "ballon_6": (rafale(3, .08, 150), .4), "ballon_8": (energie(2400, 700, .15, 25), .3), "chasseur_6": (plus(rafale(9, .055, 140, .8), moteur(62, .8), 0, 0, 1, .35), .62), "chasseur_7": (plus(rafale(12, .03, 165, .9, False, 3600, .08, 45), lambda v, b=False: filtre(bruit(.9), 500, 3800) * np.sin(np.pi * t(.9) / .9) ** 2, 0, 0, 1, .4), .64), "chasseur_9": (energie(2900, 330, .2, 16, .3, .2, 0, 3, .08), .54),
    "bombardier_5": (plus(lambda v, b=False: np.sin(2 * np.pi * np.cumsum(1250 - 900 * t(.5) / .5) / R) * np.sin(np.pi * t(.5) / .5) ** .5, canon(58, .5, 1.0), 0, .45, .35), .78), "bombardier_6": (plus(lambda v, b=False: np.sin(2 * np.pi * np.cumsum(1700 - 1200 * t(.55) / .55) / R) * np.sin(np.pi * t(.55) / .55) ** .5, canon(46, .9, 1.3), 0, .5, .35), .86), "bombardier_8": (fusee(.7, 900, .3, .8), .7), "bombardier_9": (energie(700, 70, .8, 5, .9, 1.4, .2), .74),
    # Uniques
    "paladin_3": (monture(tranche(570, 690, .7, .7, .65, .3, 1.2, 280, 3, 7000), .9), .7), "paladin_6": (plus(canon(68, 1.0, .9), lambda v, b=False: plaque(230, .6, 1), 0, .02, 1, .5), .82),
    "trappeur_3": (lambda v, b=False: salle(echo(suite((0, modes(1700, .05, 9, 3) * .5), (.03, coup_feu(1.2, 95, .6, 2700, 1, 9))), (.16, .3, .5), .45), 1.5, .28), .7), "trappeur_6": (fusil(1.3, 125, True, .4, .45), .68),
    "droujinnik_3": (tranche(430, 590, .9, 1.2, 1.1, .15, .9, 220, 2, 5200), .72), "droujinnik_6": (plus(servo(170, .3), canon(62, .8, .8, False, 7), 0, .14, .4), .8),
    "repetition_3": (arbalete(150, 3, .1), .54), "repetition_6": (fusee(.4, 650, .5, .3, 3, .11), .62),
    "elephant_3": (bete(trompe, pietine), .74), "elephant_6": (energie(1100, 150, .55, 7, .15, .9, .15, 2, .16, .1), .66),
    "samourai_3": (tranche(1080, 1240, 1.1, 0, .62, .75, 1.1, 0, 1, 11000), .6), "samourai_6": (lambda v, b=False: suite((0, servo(380, .2)(v) * .3), (.06, energie(700, 240, .4, 6, .8, .2)(v) * .7), (.1, modes(1150, .7, .8, clair=11000) * (.9 if not b else .25))), .58),
    "heros_0": (tranche(1000, 1290, .8, 0, 1.0, .3, .7, 0, 1, 9000), .54),
    "mammouth_0": (bete(lambda v: trompe(v) * .8 + np.pad(gueule(58, .8, 1.6, .7, .2, (380, 800)), (0, int(R * .95) - int(R * .8))) * .7, pietine), .78),
    # Champions
    "tortue_4": (lambda v, b=False: suite(*[(k * .075 + u(0, .02), canon(70 + 6 * k, .6, .7, False, 7)(v) * u(.6, 1)) for k in range(4)], (.3, craque(.3, 10) * .3)), .86),
    "aigle_4": (plus(foudre, lambda v, b=False: (lambda x: np.sin(2 * np.pi * np.cumsum(3000 - 1500 * x / .5 + 160 * np.sin(2 * np.pi * 47 * x)) / R) * np.sin(np.pi * x / .5) ** .6)(t(.5)), .12, 0, 1, .4), .8),
    "ours_4": (bete(lambda v: gueule(72 - 5 * v, .85, 1.5, .8, .35, (430, 980)), lambda v, b=False: suite((0, griffes(1300)), (.05, corps(1.6) if not b else pietine(v)), (.04, mailles(10) * .5))), .8),
    "dragon_4": (lambda v, b=False: salle(suite((0, gueule(64 + 4 * v, .8, 1.3, 1.0, .5, (480, 1300)) * .7), (.12, filtre(bruit(1.2), 180, 2600) * np.minimum(1, t(1.2) / .12) * np.exp(-t(1.2) * 2) * (.7 + .3 * filtre(bruit(1.2), haut=14) * 9)), (.15, craque(.9, 40) * .5)), 1.2, .22), .8),
    "tigre_4": (bete(lambda v: gueule(118 + 9 * v, .6, .9, .9, .45, (620, 1500)), lambda v, b=False: suite((0, griffes(2000)), (.03, foudre(v)[:int(R * .7)] * .6))), .74),
    "renard_4": (lambda v, b=False: salle(suite((0, gueule(330 + 30 * v, .28, .2, .5, .6, (1100, 2600)) * .6), (.12, griffes(2600)), (.14, corps(.7)), *[(.2 + i * .05, g.note(f, .5, 7, (1, .25)) * .14) for i, f in enumerate((1319, 1568, 2093))]), .8, .26), .6),
    # Bâtiments : on tire depuis les murs. Foyer : tout ce qui tombe sous la main ; tour : tir posé ; château : salve
    "foyer_0": (fronde, .5), "foyer_1": (arc(150, .4), .5), "foyer_4": (silex, .62), "foyer_6": (rafale(4, .1, 110, .8), .58), "foyer_9": (energie(1400, 230, .3, 12, .4, .3), .5),
    "tour_1": (arc(125, .6, 1.2), .54), "tour_3": (arbalete(88), .6), "tour_4": (lambda v, b=False: suite((0, silex(v)), (.1, silex((v + 1) % 3) * .7)), .68), "tour_5": (canon(92, .9, .6, False, 9), .7), "tour_6": (rafale(8, .058, 88, 1.0, True, 2800), .68), "tour_8": (rafale(14, .022, 150, .8, False, 4200, .07, 50), .6), "tour_9": (energie(2000, 170, .3, 11, .6, .6, .06), .56),
    "chateau_3": (lambda v, b=False: suite(*[(k * .035 + u(0, .03), arbalete(105)(k % 3) * u(.5, 1)) for k in range(5)]), .64), "chateau_4": (canon(72, .6, 1.0, True, 6), .8), "chateau_5": (canon(62, .9, 1.0, False, 6), .82), "chateau_6": (plus(rafale(10, .06, 82, 1.0), canon(70, .8, .8, False, 7), 0, .3), .78), "chateau_8": (fusee(.8, 600, 1.0, .3, 2, .14), .76), "chateau_9": (energie(1600, 100, .5, 7, .6, 1.2, .12, 2, .12), .68),
}
BLANCHES = "melee_1 melee_2 melee_3 melee_4 lance_0 lance_1 lance_2 lance_3 lance_4 monte_2 monte_3 monte_4 villageois_0 villageois_5 villageois_8 paladin_3 droujinnik_3 samourai_3 samourai_6 heros_0 ours_4".split()

# Animaux qui se défendent, puis cris de ceux que l'on touche
SONS["sanglier_0"] = (bete(lambda v: gueule(95 + 12 * v, .4, 1, 1.1, .5, (420, 1300)), lambda v, b=False: suite((0, corps(1.3)), (0, sabots(2, 130, 0) * .6))), .58)
SONS["bison_0"] = (bete(lambda v: gueule(62 + 5 * v, .7, 1.6, .9, .15, (330, 760)), lambda v, b=False: suite((0, corps(1.8)), (0, sabots(3, 85, 0)))), .68)
SONS["loup_0"] = (bete(lambda v: gueule(150 + 25 * v, .38, .9, 1.0, .6, (620, 1700)), lambda v, b=False: suite((0, corps(.8)), (0, sabots(2, 190, 0) * .3))), .5)
SONS["ours_brun_0"] = (bete(lambda v: gueule(72 + 8 * v, .8, 1.5, 1.2, .5, (420, 1050)), lambda v, b=False: suite((0, corps(1.7)), (0, sabots(2, 95, 0) * .5))), .66)
SONS["tigre_bengale_0"] = (bete(lambda v: gueule(88 + 9 * v, .7, 1.4, 1.3, .7, (520, 1500)), lambda v, b=False: suite((0, corps(1.4)), (0, sabots(2, 130, 0) * .3))), .64)
CRIS = {
    "loup": (lambda v: salle(gueule(360 + 40 * v, .55, .5, .3, .5, (700, 1500)), 1.6, .4), .46), "ours_brun": (lambda v: salle(gueule(80 + 9 * v, .9, 1.2, 1.1, .5, (430, 1100)), 1.0, .2), .58),
    "tigre_bengale": (lambda v: salle(gueule(98 + 10 * v, .8, 1.1, 1.2, .6, (560, 1600)), 1.1, .25), .56), "goupil": (lambda v: suite((0, gueule(700 + 80 * v, .16, .2, .8, .5, (1300, 2900))), (.2, gueule(660, .14, .2, .8, .5, (1300, 2900)))), .36),
    "dindon": (lambda v: suite(*[(k * .055, gueule(u(430, 520), .05, 0, .8, .3, (900, 2300)) * (1 - k * .06)) for k in range(9 + v)]), .42), "paon": (lambda v: salle(suite((0, gueule(620 + 50 * v, .30, .2, .5, .6, (1200, 2700))), (.34, gueule(780 + 40 * v, .42, .2, .5, .5, (1300, 2900)))), 1.2, .3), .4),
    "faisan": (lambda v: suite((0, gueule(760 + 60 * v, .10, .2, 1.1, .3, (1500, 3100))), (.13, gueule(840, .16, .2, 1.1, .4, (1500, 3100)))), .4), "macaque": (lambda v: suite(*[(k * .13, gueule(u(820, 1050), .10, .2, .7, .5, (1400, 3200))) for k in range(3 + v)]), .38),
    "panda": (lambda v: gueule(240 + 30 * v, .35, .4, .7, .4, (700, 1800)), .4), "mouton": (lambda v: gueule(330 + 45 * v, .62, 1.6, .5, .1, (800, 1800)), .4),
    "cerf": (lambda v: salle(gueule(185 + 25 * v, .9, .7, .6, .45, (520, 1250)), 1.4, .3), .5), "biche": (lambda v: salle(gueule(430 + 60 * v, .28, .1, .25, .35, (900, 1900)), .9, .25), .42),
    "oie": (lambda v: salle(suite(*[(k * u(.17, .24), gueule(u(390, 470), .16, .1, .7, .3, (850, 2100)) * u(.6, 1)) for k in range(3 + v)]), .7, .2), .46),
    "sanglier": (lambda v: gueule(120 + 20 * v, .45, .6, 1.2, .9, (600, 1700)), .5), "bison": (lambda v: salle(gueule(58 + 5 * v, 1.0, 1.7, .8, .2, (300, 700)), 1.0, .2), .6),
    "castor": (lambda v: suite((0, gueule(520 + 60 * v, .13, 0, .4, .4, (1100, 2600))), (.16, gueule(560, .12, 0, .4, .4, (1100, 2600)))), .36), "lapin": (lambda v: gueule(900 + 90 * v, .14, 0, .2, .3, (1500, 3200)), .32),
    "mammouth": (lambda v: salle(trompe(v), 1.4, .3), .62),
}

# Ce que l'on frappe
CHOCS = {
    "bois": (lambda v: suite((0, bois(170 + 25 * v, .3)), (0, tambour(100, .2, 22) * .8), (.01, craque(.3, 12 + 4 * v) * .8)), .6),
    "pierre": (lambda v: suite((0, pierre(480 + 70 * v)), (.02, gravats(.5, 22) * .7)), .6),
    "brique": (lambda v: suite((0, pierre(700 + 80 * v, .2)), (.015, gravats(.6, 38, 3000) * .9)), .58),
    "beton": (lambda v: suite((0, pierre(330 + 40 * v, .3) * 1.1), (0, tambour(70, .3, 16)), (.03, gravats(.45, 20, 1700) * .6)), .62),
    "metal": (lambda v: suite((0, plaque(170 + 25 * v, .8, .9)), (0, contact(.02, 1500) * 1.5), (0, tambour(85, .25, 18) * .7)), .6),
    "champ": (lambda v: suite((0, energie(500 + 90 * v, 380, .35, 9, .1, 0, 0, 1, 0, .6)(v))), .45),
    "coque": (lambda v: suite((0, bois(120 + 15 * v, .4, .7)), (.0, tambour(75, .35, 13)), (.05, filtre(bruit(.4), 500, 4000) * np.sin(np.pi * t(.4) / .4) ** 2 * .35)), .55),
    "explosion": (lambda v: salle(echo(suite((0, coup_feu(.8, 44 + 4 * v, 1.4, 1300, 1.9, 3.6)), (.12, gravats(1.0, 45, 1500) * .5)), (.21, .4), .3, 700), 2, .3, 1200), .88),
}

def niveau(s):
    """Force perçue (pondération A) des 50 ms les plus fortes, en dB."""
    f = np.fft.rfftfreq(len(s), 1 / R) + 1e-6; a = 12194 ** 2 * f ** 4 / ((f ** 2 + 20.6 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)) * (f ** 2 + 12194 ** 2)) * 1.26
    e = np.convolve(np.fft.irfft(np.fft.rfft(s) * a, len(s)) ** 2, np.ones(R // 20) / (R // 20), "same"); return 10 * np.log10(e.max() + 1e-12)

def ecrire(nom, s, cible):
    """Réglé pour un haut-parleur de téléphone : les graves qu'il ne rend pas deviennent des harmoniques, et chaque bruit atteint sa force perçue."""
    s = np.pad(s / abs(s).max(), (0, R // 20)); bas = filtre(s, haut=190); s = s - bas * .6; s = s + filtre(np.tanh(bas * 5), 180, 1100) * .55; s /= abs(s).max(); gain = .5
    for _ in range(12):
        o = np.tanh(s * gain); gain = np.clip(gain * 10 ** ((cible - niveau(o)) / 20 * .8), .05, 9)
    o = np.tanh(s * gain) * .97; m = R // 40; o[-m:] *= np.linspace(1, 0, m); w = f"/tmp/combat_{os.getpid()}.wav"
    with wave.open(w, "wb") as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((o * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "3", os.path.join(D, nom + ".ogg")], check=True)

if __name__ == "__main__":
    seul = sys.argv[1:]
    os.makedirs(D, exist_ok=True)
    n = 0
    def poser(nom, s, vol):
        global n
        s = filtre(np.asarray(s, float), 45, 17500); z = np.flatnonzero(abs(s) > abs(s).max() * .004); s = s[z[0]:z[-1] + 1]  # pas de silence avant ni après
        ecrire(nom, s, -27 + (vol - .4) * 28); n += 1
    for k, (f, vol) in list(SONS.items()) + [("choc_" + a, b) for a, b in CHOCS.items()] + [("cri_" + a, b) for a, b in CRIS.items()]:
        if seul and k not in seul: continue
        for v in range(3):
            poser(f"{k}_{v}", f(v), vol)
            if k in BLANCHES: poser(f"{k}_mur_{v}", f(v, True), vol * .85)
    if not seul:
        garder = {f"{k}_{v}.ogg" for k in list(SONS) + ["choc_" + c for c in CHOCS] + ["cri_" + c for c in CRIS] + [b + "_mur" for b in BLANCHES] for v in range(3)}
        for f in os.listdir(D):
            if f.removesuffix(".import") not in garder: os.remove(os.path.join(D, f))
    print(n, "bruits de combat")
