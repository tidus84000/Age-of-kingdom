#!/usr/bin/env python3
"""Bruitages synthétisés (pip install numpy scipy, et ffmpeg)."""
import os, subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
R = 32000
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
rng = np.random.default_rng(1)

t = lambda d: np.arange(int(R * d)) / R
env = lambda x, a, k: np.minimum(1, x / a) * np.exp(-x * k)
def filtre(s, bas=None, haut=None, o=2):
    if bas and haut: return sosfilt(butter(o, [bas, haut], "band", fs=R, output="sos"), s)
    return sosfilt(butter(o, bas or haut, "high" if bas else "low", fs=R, output="sos"), s)
bruit = lambda d: rng.standard_normal(int(R * d))
def note(f, d, k=6, harm=(1, .4, .15)):
    x = t(d); return sum(h * np.sin(2 * np.pi * f * (i + 1) * x) for i, h in enumerate(harm)) * env(x, .008, k)
def tambour(f, d, k=14, chute=.5):
    x = t(d); return np.sin(2 * np.pi * np.cumsum(f * (1 + chute * np.exp(-x * 30))) / R) * env(x, .002, k)
def suite(*parts):
    n = max(int(R * d) + len(s) for d, s in parts); o = np.zeros(n)
    for d, s in parts: o[int(R * d):int(R * d) + len(s)] += s
    return o
def salle(s, d=1.2, mix=.3, sourd=3500):
    x = t(d); ir = filtre(rng.standard_normal(len(x)) * np.exp(-x * 5 / d), haut=sourd); ir /= np.sqrt((ir ** 2).sum())
    w = fftconvolve(s, ir); o = np.zeros(len(w)); o[:len(s)] = s * (1 - mix); return o + w * mix
def ecrire(nom, s, vol=.8, dossier=D):
    s = np.asarray(s, float); s = np.tanh(s / abs(s).max() * 1.3) / np.tanh(1.3) * vol; n = min(len(s), R // 40); s[-n:] *= np.linspace(1, 0, n)
    os.makedirs(dossier, exist_ok=True); w = "/tmp/son.wav"
    with wave.open(w, "wb") as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((s * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "3", os.path.join(dossier, nom + ".ogg")], check=True)

def metal(f, d=.5, k=9):
    x = t(d); return sum(a * np.sin(2 * np.pi * f * r * x + p) * np.exp(-x * k * q) for a, r, q, p in ((1, 1, 1, 0), (.8, 2.32, 1.3, 1), (.7, 3.87, 1.7, 2), (.5, 5.21, 2.2, 3), (.35, 7.9, 3, 4)))
def detonation(d=.7, corps=90, k=9, sec=3500):
    x = t(d); return filtre(bruit(d), haut=sec) * env(x, .001, k) * 1.2 + filtre(bruit(d), 600, 6000) * env(x, .0005, 45) * 1.5 + tambour(corps, d, 11) * .9
def cuivre(f0, f1, d, glisse=.18, force=1.0):
    """Une corne : timbre qui s'ouvre avec le souffle, légère instabilité."""
    x = t(d); a = np.minimum(1, x / .22) * np.minimum(1, (d - x) / .35); a = np.clip(a, 0, 1) ** .8
    f = f0 + (f1 - f0) * np.clip((x - .02) / glisse, 0, 1); f = f * (1 + .004 * np.sin(2 * np.pi * 5 * x) * np.clip(x - .5, 0, 1)); s = 0
    for det in (-.004, .003, .0):
        ph = 2 * np.pi * np.cumsum(f * (1 + det)) / R
        for h in range(1, 15): s = s + np.sin(ph * h + h) * (h ** -.75) * np.clip(a * 1.25 - h * .055, 0, 1)
    return (s + filtre(bruit(d), 300, 1500) * .25 * a) * a * force
def cor(*notes):
    s = suite(*[(d, cuivre(a, b, l)) for d, a, b, l in notes]); return salle(filtre(s, 70, 2600), 2.4, .42, 2200)

if __name__ == "__main__":
    for f in os.listdir(D):
        if f.endswith((".wav", ".wav.import")): os.remove(os.path.join(D, f))
    # interface
    ecrire("clic", tambour(420, .09, 45), .35)
    ecrire("pose", suite((0, tambour(150, .25, 20)), (.09, tambour(120, .3, 18)), (0, filtre(bruit(.15), haut=2500) * env(t(.15), .004, 30) * .5)))
    ecrire("fini", salle(suite((0, note(523, .35)), (.1, note(784, .6))), .8, .25), .5)
    ecrire("forme", suite((0, tambour(260, .15, 25)), (.08, tambour(330, .2, 22))), .4)
    ecrire("age", salle(suite((0, tambour(70, 1.2, 4) * 1.4), (.55, tambour(70, 1.2, 4) * 1.4), *[(.1 + i * .16, cuivre(f, f, 1.5 - i * .12, force=.35)) for i, f in enumerate((131, 165, 196, 262, 330))]), 2, .35), .85)
    ecrire("victoire", salle(suite(*[(d, tambour(75, .9, 5) * 1.2) for d in (0, .5, 1, 1.25, 1.5)], *[(d, cuivre(f, f, l, force=.4)) for d, f, l in ((0, 196, .45), (.5, 196, .45), (1, 262, .5), (1.5, 330, 1.8), (1.5, 392, 1.8), (1.5, 262, 1.8))]), 2, .3), .85)
    ecrire("defaite", salle(suite(*[(i * .55, cuivre(f, f * .97, 1.3, force=.5)) for i, f in enumerate((196, 175, 147, 110))]), 2.4, .4), .75)
    ecrire("soin", salle(suite(*[(i * .07, note(f, .5, 7, (1, .2)) * .6) for i, f in enumerate((784, 988, 1175))]), .8, .35), .4)
    ecrire("compte", salle(suite((0, note(880, .25, 10)), (.3, note(880, .25, 10))), .6, .3), .6)
    # le cor : appel à l'attaque, puis alarme quand on est attaqué
    ecrire("cor_attaque", cor((0, 98, 110, .9), (.85, 110, 165, 2.3)), .95)
    ecrire("cor_alerte", cor((0, 147, 147, .5), (.55, 147, 147, .5), (1.1, 147, 196, 1.3)), .9)
    # armes, trois variantes chacune
    for v in range(3):
        q = 1 + (v - 1) * .13
        ecrire(f"lame_{v}", salle(suite((0, metal(1150 * q, .55, 10)), (.004, filtre(bruit(.08), 2000) * env(t(.08), .001, 60)), (.03 + v * .02, metal(1730 * q, .35, 14) * .5)), .5, .2), .5)
        ecrire(f"masse_{v}", suite((0, tambour(125 * q, .22, 22) * 1.2), (0, filtre(bruit(.12), haut=1800) * env(t(.12), .001, 40)), (.01, filtre(bruit(.05), 1500, 4000) * env(t(.05), .001, 90) * .5)), .6)
        x = t(.35); ecrire(f"arc_{v}", suite((0, np.sin(2 * np.pi * 150 * q * x * (1 - .3 * x)) * env(x, .001, 28)), (0, filtre(bruit(.03), 1000) * .6), (.03, filtre(bruit(.3), 1500 * q, 5000) * np.sin(np.pi * t(.3) / .3) ** 2 * .35)), .45)
        x = t(.4); ecrire(f"fronde_{v}", suite((0, filtre(bruit(.4), 500, 2200) * (.5 + .5 * np.sin(2 * np.pi * 11 * q * x)) * np.sin(np.pi * x / .4)), (.36, filtre(bruit(.05), 1500) * env(t(.05), .001, 70))), .4)
        ecrire(f"fusil_{v}", salle(detonation(.5, 120 * q, 16), 1.3, .3, 2600), .6)
        ecrire(f"mitraille_{v}", salle(suite(*[(i * .075, detonation(.16, 130 * q, 34) * (1 - i * .08)) for i in range(4 + v)]), .9, .25), .55)
        ecrire(f"canon_{v}", salle(suite((0, detonation(1.1, 55 * q, 5, 1600) * 1.2), (0, tambour(42 * q, 1.1, 4, 1.5) * 1.6)), 2, .35, 1500), .85)
        ecrire(f"catapulte_{v}", suite((0, filtre(bruit(.25), 300, 900) * np.repeat(rng.uniform(0, 1, 50), int(R * .25) // 50 + 1)[:int(R * .25)]), (.22, tambour(95 * q, .3, 14) * 1.4), (.24, filtre(bruit(.6), 200, 900) * np.sin(np.pi * t(.6) / .6) ** 2 * .7)), .6)
        x = t(.7); ecrire(f"roquette_{v}", salle(suite((0, filtre(bruit(.7), 400 * q, 4000) * np.minimum(1, x / .05) * np.exp(-x * 4)), (0, detonation(.3, 110, 25) * .7)), 1.2, .3), .6)
        x = t(.4); ecrire(f"laser_{v}", salle(np.sin(2 * np.pi * np.cumsum(260 * q + 2400 * np.exp(-x * 16)) / R) * env(x, .002, 11) + .4 * np.sign(np.sin(2 * np.pi * np.cumsum(130 * q + 1200 * np.exp(-x * 16)) / R)) * env(x, .002, 16), .7, .25), .4)
        ecrire(f"explosion_{v}", salle(suite((0, detonation(1.2, 48 * q, 4, 1100) * 1.3), (.05, filtre(bruit(1.2), haut=700) * env(t(1.2), .02, 3.5))), 2, .4, 1200), .85)
    x = t(1.5); f = 330 + 220 * np.sin(np.pi * np.clip(x / 1.1, 0, 1)) + 25 * np.sin(2 * np.pi * 27 * x); ph = 2 * np.pi * np.cumsum(f) / R
    ecrire("barrit", salle(sum(np.sin(ph * h) / h ** .6 for h in range(1, 9)) * np.minimum(1, x / .08) * np.clip((1.4 - x) / .4, 0, 1) + filtre(bruit(1.5), 400, 2500) * .7 * np.exp(-x * 2), 1.5, .35), .7)
    # montures et moteurs
    ecrire("galop", suite(*[(b * .42 + o, tambour(f, .12, 34) * a + np.pad(filtre(bruit(.05), haut=1400) * env(t(.05), .001, 70) * .5, (0, int(R * .12) - int(R * .05)))) for b in range(3) for o, f, a in ((0, 135, .7), (.09, 110, .9), (.18, 95, 1.1))]), .55)
    x = t(1.6); r = 26 + 16 * np.clip(x / .7, 0, 1); ph = 2 * np.pi * np.cumsum(r) / R
    ecrire("moteur", filtre(sum(np.sin(ph * h + h * h) / h ** .5 for h in range(1, 22)) + bruit(1.6) * .8 * (.5 + .5 * np.sin(ph * 2)), 40, 900) * np.minimum(1, x / .15) * np.clip((1.6 - x) / .5, 0, 1), .55)
    x = t(1.1); ecrire("mecha", salle(suite((0, np.sin(2 * np.pi * np.cumsum(140 + 240 * np.clip(x / .5, 0, 1)) / R) * np.sin(np.pi * x / 1.1) * .6), (.45, metal(210, .6, 8)), (.45, tambour(60, .5, 9) * 1.5)), 1, .3), .55)
    x = t(2.2); ecrire("ecroulement", salle(suite((0, filtre(bruit(2.2), haut=500) * np.minimum(1, x / .1) * np.exp(-x * 1.8)), *[(rng.uniform(0, 1.2), tambour(rng.uniform(60, 160), .3, 16) * rng.uniform(.3, .9)) for _ in range(16)], *[(rng.uniform(0, 1.3), filtre(bruit(.1), 800, 3000) * env(t(.1), .001, 50) * .6) for _ in range(20)]), 1.4, .3), .75)
    x = t(5.0); ecrire("decollage", salle(filtre(bruit(5), haut=900) * np.minimum(1, x / 1.2) * np.clip((5 - x) / 2, 0, 1) + filtre(bruit(5), 1000, 5000) * .15 * np.minimum(1, x / 1.5) * np.clip((5 - x) / 2.5, 0, 1), 2, .3), .9)
    # travail des villageois
    for v in range(3):
        ecrire(f"bois_{v}", suite((0, tambour(210 + v * 25, .12, 32)), (0, filtre(bruit(.09), 700, 3500) * env(t(.09), .001, 50))), .35)
        ecrire(f"pioche_{v}", suite((0, metal(2100 + v * 170, .2, 28)), (0, filtre(bruit(.06), 1500) * env(t(.06), .001, 70))), .28)
        ecrire(f"marteau_{v}", suite((0, tambour(320 + v * 40, .09, 42)), (0, filtre(bruit(.05), 900, 4000) * env(t(.05), .001, 80))), .32)
    # ambiance : vent et oiseaux, en boucle de 24 s
    d = 24; x = t(d); s = filtre(bruit(d), 150, 700) * (.5 + .3 * np.sin(2 * np.pi * x / 12) + .2 * np.sin(2 * np.pi * x / 8)) * .5
    for _ in range(15):
        o = rng.uniform(.5, d - 2); f = rng.uniform(2300, 4300)
        for k in range(rng.integers(2, 6)):
            y = t(.13); c = np.sin(2 * np.pi * np.cumsum(f + 700 * np.sin(2 * np.pi * rng.uniform(4, 9) * y + k)) / R) * np.sin(np.pi * y / .13) ** 2 * rng.uniform(.05, .22); i = int(R * (o + k * .17)); s[i:i + len(c)] += c
    n = R; s[:n] = s[:n] * np.linspace(0, 1, n) + s[-n:] * np.linspace(1, 0, n); s = s[:-n]
    ecrire("ambiance", s, .3)
    print(len(os.listdir(D)), "sons")
