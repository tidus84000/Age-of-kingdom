#!/usr/bin/env python3
"""Fabrique les petits bruitages du jeu (pip install numpy)."""
import os, wave
import numpy as np
R = 22050
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
rng = np.random.default_rng(1)

def t(d): return np.arange(int(R * d)) / R
def env(x, a, k): return np.minimum(1, x / a) * np.exp(-x * k)
def note(f, d, k=6, harm=(1, .4, .15)):
    x = t(d); return sum(h * np.sin(2 * np.pi * f * (i + 1) * x) for i, h in enumerate(harm)) * env(x, .008, k)
def tambour(f, d, k=14):
    x = t(d); return np.sin(2 * np.pi * (f * x + f * .06 * (1 - np.exp(-x * 30)))) * env(x, .003, k)
def souffle(d, k, lisse):
    x = t(d); b = np.convolve(rng.standard_normal(len(x)), np.ones(lisse) / lisse, "same"); return b / abs(b).max() * env(x, .004, k)
def suite(parts):
    n = max(int(R * d) + len(s) for d, s in parts); o = np.zeros(n)
    for d, s in parts: o[int(R * d):int(R * d) + len(s)] += s
    return o
def ecrire(nom, s, vol=.7):
    s = s / abs(s).max() * vol; s[-200:] *= np.linspace(1, 0, 200)
    with wave.open(os.path.join(D, nom + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((s * 32767).astype("<i2").tobytes())

os.makedirs(D, exist_ok=True)
ecrire("clic", tambour(420, .09, 45), .4)
ecrire("pose", suite([(0, tambour(150, .2, 20)), (.09, tambour(120, .25, 18)), (0, souffle(.15, 30, 6) * .4)]))
ecrire("coup", suite([(0, tambour(190, .13, 30)), (0, souffle(.09, 45, 4) * .6)]), .5)
ecrire("tir", souffle(.16, 22, 9), .35)
ecrire("fini", suite([(0, note(523, .35)), (.1, note(784, .5))]), .5)
ecrire("forme", suite([(0, tambour(260, .12, 25)), (.08, tambour(330, .16, 22))]), .45)
ecrire("alerte", suite([(i * .19, note(196, .4, 7, (1, .7, .5, .3)) + 0) for i in range(3)]), .7)
ecrire("age", suite([(0, tambour(80, .7, 5) * 1.3)] + [(i * .14, note(f, .9, 3)) for i, f in enumerate((262, 330, 392, 523, 659))]), .75)
ecrire("victoire", suite([(0, tambour(80, .8, 5)), (.6, tambour(80, .8, 5))] + [(i * .17, note(f, 1.1, 2.6)) for i, f in enumerate((392, 392, 523, 659, 523, 784))]), .75)
ecrire("defaite", suite([(i * .3, note(f, 1.1, 2.8)) for i, f in enumerate((330, 294, 247, 196))]), .65)
