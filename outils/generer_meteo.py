#!/usr/bin/env python3
"""Pluie, grillons et tonnerre (mêmes besoins que generer_sons.py)."""
import numpy as np
from generer_sons import R, t, bruit, filtre, ecrire
rng = np.random.default_rng(9)


def boucle(s, n=R):
    s = s.copy(); s[:n] = s[:n] * np.linspace(0, 1, n) ** .5 + s[-n:] * np.linspace(1, 0, n) ** .5; return s[:-n]


# Pluie : souffle doux et milliers de gouttes
d = 17; s = filtre(bruit(d), 500, 7000) * .22 + filtre(bruit(d), 90, 420) * .16
for _ in range(5200):
    f = rng.uniform(900, 5200); y = t(rng.uniform(.004, .022)); g = np.sin(2 * np.pi * f * y * (1 + y * 9)) * np.exp(-y * rng.uniform(180, 420)) * rng.exponential(.20); i = rng.integers(0, len(s) - len(g)); s[i:i + len(g)] += g
ecrire("pluie", boucle(s), .55)
# Grillons : quelques insectes décalés, sur une nuit presque silencieuse
d = 13; s = filtre(bruit(d), 200, 600) * .02
for f, per, v in ((4150, .62, .30), (4480, .81, .20), (3900, 1.07, .16), (4700, .73, .10)):
    o = rng.uniform(0, per)
    while o < d - .4:
        for k in range(3):
            y = t(.045); c = np.sin(2 * np.pi * f * y) * np.sin(np.pi * y / .045) ** 2 * v * rng.uniform(.8, 1); i = int(R * (o + k * .058)); s[i:i + len(c)] += c
        o += per * rng.uniform(.94, 1.1) + (rng.uniform(1, 2) if rng.random() < .10 else 0)
ecrire("grillons", boucle(s), .4)
# Tonnerre : claquement plus ou moins proche, puis roulement
for v, (claque, d) in enumerate(((1., 5.), (.35, 6.), (0., 7.))):
    y = t(d); s = np.zeros(len(y))
    for _ in range(16): q = rng.uniform(0, d * .55); a = rng.uniform(.3, 1) * np.exp(-q * .7); s += filtre(bruit(d), 28, rng.uniform(90, 320)) * np.where(y > q, np.minimum(1, (y - q) / .05) * np.exp(-np.maximum(0, y - q) * rng.uniform(1.2, 3)), 0) * a
    s /= abs(s).max(); s += claque * filtre(bruit(d), 300, 5200) * (np.exp(-y * 16) + .6 * np.exp(-abs(y - .16) * 40)) * .35
    ecrire(f"tonnerre_{v}", s * np.minimum(1, (d - y)), .85)
