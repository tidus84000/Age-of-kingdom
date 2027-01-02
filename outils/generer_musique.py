#!/usr/bin/env python3
"""Compose et joue la musique du jeu : un morceau en boucle par âge, un thème et trois
rythmes de bataille. Tout est original et synthétisé (pip install numpy scipy, et ffmpeg).

    python3 outils/generer_musique.py [age_3,menu,...]
"""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt
R = 32000
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons", "musique")
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
T = lambda d: np.arange(int(R * d)) / R


def filtre(s, bas=None, haut=None, o=2):
    if bas and haut: return sosfilt(butter(o, [bas, haut], "band", fs=R, output="sos"), s)
    return sosfilt(butter(o, bas or haut, "high" if bas else "low", fs=R, output="sos"), s)

# ------------------------------------------------------------------ instruments : f(midi, durée, force)

def corde(m, d, v=1, eclat=.5, tenue=.996, rng=np.random.default_rng(7)):
    """Corde pincée (luth, lyre, clavecin) : modèle de Karplus-Strong."""
    f = hz(m); L = max(2, int(R / f - .5)); n = int(R * min(6, d + 1.6)); x = np.zeros(n); b = rng.uniform(-1, 1, L)
    b = b * eclat + np.convolve(b, np.ones(5) / 5, "same") * (1 - eclat); x[:L] = b; a = np.zeros(L + 2); a[0] = 1; a[L] = -.5 * tenue; a[L + 1] = -.5 * tenue
    y = lfilter([1], a, x); t = T(n / R); y *= np.exp(-np.clip(t - d, 0, None) * 5); return y * v * .8
luth = lambda m, d, v=1: corde(m, d, v, .35, .995)
lyre = lambda m, d, v=1: corde(m, d, v, .2, .998)
oud = lambda m, d, v=1: filtre(corde(m, d, v, .55, .990), haut=2600) * 1.3
clavecin = lambda m, d, v=1: (corde(m, d, v, .95, .997) + .5 * corde(m + 12, d, v, .95, .995)) * .6

def enveloppe(d, a, r): t = T(d + r); return np.clip(t / a, 0, 1) * np.clip((d + r - t) / r, 0, 1)
def flute(m, d, v=1, souffle=.12, vib=5.2):
    e = enveloppe(d, .07, .16); t = T(d + .16); t = t[:len(e)]; ph = 2 * np.pi * np.cumsum(hz(m) * (1 + .006 * np.sin(2 * np.pi * vib * t) * np.clip(t * 3 - .4, 0, 1))) / R
    n = filtre(np.random.default_rng(int(m * 10)).standard_normal(len(t)), max(200, hz(m) * .8), min(12000, hz(m) * 3)); return (np.sin(ph) + .28 * np.sin(2 * ph) + .08 * np.sin(3 * ph) + souffle * n) * e * v * .5
def cordes(m, d, v=1, coupe=2200):
    e = enveloppe(d, .35, .7); t = T(d + .7)[:len(e)]; s = 0
    for k, det in enumerate((-.006, -.002, .003, .007)): s = s + ((t * hz(m) * (1 + det) + k * .27) % 1 - .5) * (1 + .1 * np.sin(2 * np.pi * (4.6 + k * .3) * t))
    return filtre(s, haut=min(coupe, 9000)) * e * v * .32
def choeur(m, d, v=1):
    e = enveloppe(d, .5, .9); t = T(d + .9)[:len(e)]; s = 0
    for k, det in enumerate((-.005, .0, .006)): s = s + ((t * hz(m) * (1 + det + .003 * np.sin(2 * np.pi * (4.8 + k * .4) * t + k))) % 1 - .5)
    return sum(filtre(s, f * .88, f * 1.13) * g for f, g in ((650, 1), (1080, .55), (2500, .2))) * e * v * 1.1
def cuivre(m, d, v=1):
    e = enveloppe(d, .09, .2); t = T(d + .2)[:len(e)]; ph = 2 * np.pi * np.cumsum(hz(m) * (1 + .003 * np.sin(2 * np.pi * 5 * t))) / R
    return sum(np.sin(ph * h + h) * h ** -.8 * np.clip(e * 1.3 - h * .07, 0, 1) for h in range(1, 13)) * e * v * .32
def piano(m, d, v=1):
    t = T(d + 1.8); f = hz(m); return sum(np.sin(2 * np.pi * f * h * np.sqrt(1 + .0004 * h * h) * t) * np.exp(-t * (1.1 + h * .7)) * h ** -1.25 for h in range(1, 9)) * np.minimum(1, t / .004) * np.exp(-np.clip(t - d, 0, None) * 4) * v * .55
def electrique(m, d, v=1): t = T(d + 1.2); f = hz(m); return np.sin(2 * np.pi * f * t + 1.6 * np.exp(-t * 4) * np.sin(2 * np.pi * f * 2 * t) + .3 * np.exp(-t * 14) * np.sin(2 * np.pi * f * 14 * t)) * np.exp(-t * 1.6) * np.minimum(1, t / .003) * np.exp(-np.clip(t - d, 0, None) * 5) * v * .5
def onde(m, d, v=1): e = enveloppe(d, .18, .3); t = T(d + .3)[:len(e)]; return np.sin(2 * np.pi * np.cumsum(hz(m) * (1 + .013 * np.sin(2 * np.pi * 5.6 * t))) / R) * e * v * .42
def synthe(m, d, v=1): t = T(d + .35); s = sum((t * hz(m) * (1 + q)) % 1 - .5 for q in (-.004, .004)); return (filtre(s, haut=900) + filtre(s, haut=4200) * np.exp(-t * 9)) * np.minimum(1, t / .004) * np.exp(-t * 3.2) * v * .42
def basse(m, d, v=1): t = T(d + .1); e = enveloppe(d, .012, .1)[:len(t)]; return filtre(((t * hz(m)) % 1 - .5) + .7 * np.sin(2 * np.pi * hz(m) * t), haut=520)[:len(e)] * e * v * .8
def bourdon(m, d, v=1): e = enveloppe(d, 1.2, 1.4); t = T(d + 1.4)[:len(e)]; return filtre(sum(((t * hz(m + q) * (1 + w)) % 1 - .5) * g for q, w, g in ((0, .001, 1), (0, -.002, .8), (7, 0, .5), (12, .001, .3))), haut=620) * e * v * .5

bruit = lambda d, k=1: np.random.default_rng(k).standard_normal(int(R * d))
def peau(f, d=.5, k=9, v=1, chute=.7): t = T(d); return (np.sin(2 * np.pi * np.cumsum(f * (1 + chute * np.exp(-t * 35))) / R) * np.exp(-t * k) + filtre(bruit(d, int(f)), haut=2200) * np.exp(-t * 60) * .35) * v
grave = lambda v=1: peau(62, .9, 5, v); tam = lambda v=1: peau(118, .4, 12, v); dum = lambda v=1: peau(84, .45, 10, v); tak = lambda v=1: filtre(peau(420, .12, 40, v) + filtre(bruit(.12, 3), 1800) * np.exp(-T(.12) * 55) * v * .5, 250)
hochet = lambda v=1: filtre(bruit(.09, 5), 5000) * np.exp(-T(.09) * 45) * v * .35
caisse = lambda v=1: (filtre(bruit(.16, 6), 900, 9000) * np.exp(-T(.16) * 26) + peau(190, .16, 30, .6)) * v * .6
tictac = lambda v=1: np.sin(2 * np.pi * 2600 * T(.03)) * np.exp(-T(.03) * 190) * v * .4
kick = lambda v=1: peau(50, .4, 9, v * 1.2, 2.2); clap = lambda v=1: filtre(bruit(.14, 8), 1000, 5000) * np.exp(-T(.14) * 30) * v * .6

# ------------------------------------------------------------------ écriture

GAMMES = {"yo": [0, 2, 5, 7, 9], "in": [0, 1, 5, 7, 8], "gong": [0, 2, 4, 7, 9], "bhairav": [0, 1, 4, 5, 7, 8, 11], "blues": [0, 2, 4, 7, 9], "penta": [0, 3, 5, 7, 10], "hijaz": [0, 1, 4, 5, 7, 8, 10], "dorien": [0, 2, 3, 5, 7, 9, 10], "majeur": [0, 2, 4, 5, 7, 9, 11], "mineur": [0, 2, 3, 5, 7, 8, 10], "harmo": [0, 2, 3, 5, 7, 8, 11], "lydien": [0, 2, 4, 6, 7, 9, 11], "mixo": [0, 2, 4, 5, 7, 9, 10]}

class Morceau:
    def __init__(s, bpm, temps, mesures, tonique, gamme, graine):
        s.b = 60 / bpm; s.tm = temps; s.nm = mesures; s.t = tonique; s.g = GAMMES[gamme]; s.rng = np.random.default_rng(graine); s.duree = s.b * temps * mesures; s.son = np.zeros((int(R * (s.duree + 7)), 2))
    def deg(s, d): return s.t + s.g[d % len(s.g)] + 12 * (d // len(s.g))
    def note(s, inst, m, quand, d, v=1, pan=0.0):
        x = inst(m, d * s.b, v) if m is not None else inst(v); i = int(R * quand * s.b); x = x[:len(s.son) - i]
        s.son[i:i + len(x), 0] += x * np.cos((pan + 1) * np.pi / 4); s.son[i:i + len(x), 1] += x * np.sin((pan + 1) * np.pi / 4)
    def melodie(s, accords, motifs, forme, haut):
        """Développe de courts motifs rythmiques sur la grille d'accords ; notes d'accord sur les temps forts."""
        cache, res, d = {}, [], haut
        for i, lettre in enumerate(forme):
            if lettre == "-": continue
            r = cache.setdefault(lettre, (motifs[s.rng.integers(len(motifs))], s.rng.integers(-2, 3, 12)))
            q = 0
            for k, l in enumerate(r[0]):
                a = accords[i % len(accords)]; d += int(r[1][k]); d = min(max(d, haut - 4), haut + 5)
                if q % 2 == 0 or l >= 1.5: d = min((a + o + j * len(s.g) for o in (0, 2, 4) for j in range(-1, 4)), key=lambda x: (abs(x - d), x))
                if l > 0: res.append((i * s.tm + q, l, d))
                q += abs(l)
        if res: res[-1] = (res[-1][0], res[-1][1], min((j * len(s.g) for j in range(4)), key=lambda x: abs(x - d)))
        return res
    def finir(s, nom, reverb=2.0, mix=.28, vol=.62):
        t = T(reverb); g = np.random.default_rng(1); o = s.son
        for c in (0, 1):
            ir = filtre(g.standard_normal(len(t)) * np.exp(-t * 4.6 / reverb), haut=4200); ir /= np.sqrt((ir ** 2).sum()); w = fftconvolve(o[:, c], ir)[:len(o)]; o[:, c] = o[:, c] * (1 - mix) + w * mix
        n = int(R * s.duree); b = o[:n].copy(); q = o[n:]; b[:len(q)] += q  # la fin résonne sur le début : boucle sans couture
        b = np.tanh(b / np.percentile(abs(b), 99.7) * .95) * vol; os.makedirs(D, exist_ok=True)
        with wave.open("/tmp/mus.wav", "wb") as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(R); f.writeframes((b * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/mus.wav", "-c:a", "libvorbis", "-q:a", "1.5", os.path.join(D, nom + ".ogg")], check=True); print(nom, round(s.duree, 1), "s")


def age_0():
    m = Morceau(66, 4, 16, 45, "penta", 3); m.note(bourdon, 33, 0, 32, .8); m.note(bourdon, 33, 32, 32, .8)
    for q, l, d in m.melodie([0, 0, 2, 0], [[1.5, .5, 2], [1, 1, .5, .5, 1], [3, -1], [.5, .5, 1, 2]], "AAB-AAC-DDB-AAE-", 8): m.note(flute, m.deg(d), q, l * .95, .8, .15)
    for b in range(16):
        for q, f, v in ((0, grave, .8), (1.5, tam, .35), (2, tam, .5), (3.5, tam, .3)): m.note(f, None, b * 4 + q, 0, v, -.2)
        for q in range(8): m.note(hochet, None, b * 4 + q / 2, 0, .5 if q % 2 else .25, .4)
    m.finir("age_0", 2.6, .38)
def age_1():
    m = Morceau(84, 4, 20, 50, "hijaz", 5); ac = [0, 0, 1, 0, 3, 3, 1, 0]
    for b in range(20):
        a = ac[b % 8]
        for q, o in ((0, 0), (.75, 4), (1.5, 2), (2, 4), (2.75, 2), (3.5, 1)): m.note(oud, m.deg(a + o) - 12, b * 4 + q, .8, .55, -.25)
        for q, f, v in ((0, dum, .8), (.5, tak, .4), (1.5, tak, .45), (2, dum, .55), (3, tak, .5), (3.5, tak, .25)): m.note(f, None, b * 4 + q, 0, v, .2)
        if b % 4 == 0: m.note(bourdon, 38, b * 4, 15, .5)
    for q, l, d in m.melodie(ac, [[1.5, .5, 1, 1], [.5, .5, .5, .5, 2], [1, .5, .5, 2]], "--AABBA'AACCB-AABD-A".replace("'", ""), 7): m.note(flute if (q // 32) % 2 else oud, m.deg(d), q, l, .75, .1)
    m.finir("age_1", 1.8, .27)
def age_2():
    m = Morceau(76, 4, 20, 52, "dorien", 9); ac = [0, 3, 6, 0, 2, 3, 4, 0]
    for b in range(20):
        a = ac[b % 8]
        for q, o in enumerate((0, 2, 4, 7, 4, 2, 4, 2)): m.note(lyre, m.deg(a + o), b * 4 + q / 2, 1.2, .5, -.3 + q * .06)
        m.note(cordes, m.deg(a) - 12, b * 4, 3.9, .5); m.note(grave, None, b * 4, 0, .5); m.note(tam, None, b * 4 + 2.5, 0, .3)
    for q, l, d in m.melodie(ac, [[2, 1, 1], [1.5, .5, 2], [1, 1, 1, 1], [3, 1]], "--ABAC-DAB--ABAEFFB-", 9): m.note(flute, m.deg(d), q, l * .97, .75, .2)
    m.finir("age_2", 2.4, .33)
def age_3():
    m = Morceau(104, 3, 32, 50, "dorien", 14); ac = [0, 6, 0, 4, 2, 6, 4, 0]
    for b in range(32):
        a = ac[b % 8]
        for q, o in ((0, 0), (1, 4), (1.5, 2), (2, 4)): m.note(luth, m.deg(a + o) - (12 if o == 0 else 0), b * 3 + q, 1, .55, -.3)
        if b >= 8: [m.note(f, None, b * 3 + q, 0, v, .25) for q, f, v in ((0, dum, .6), (1, tak, .25), (2, tak, .35), (2.5, hochet, .8))]
        if b % 2 == 0: m.note(cordes, m.deg(a) - 12, b * 3, 5.8, .32)
    for q, l, d in m.melodie(ac, [[1, .5, .5, 1], [2, 1], [1.5, .5, 1], [1, 1, 1], [.5, .5, .5, .5, 1]], "ABAC" + "ABDC" + "EFEC" + "ABAC" + "--G-" + "EFGC" + "ABDC" + "ABAC", 10): m.note(flute, m.deg(d), q, l * .93, .7, .2)
    m.finir("age_3", 1.9, .28)
def age_4():
    m = Morceau(96, 3, 32, 55, "majeur", 21); ac = [0, 4, 5, 2, 3, 0, 3, 4]
    for b in range(32):
        a = ac[b % 8]
        for q, o in enumerate((0, 4, 7, 9, 7, 4)): m.note(clavecin, m.deg(a + o) - 12, b * 3 + q / 2, .5, .34, -.35)
        for o in (0, 4): m.note(cordes, m.deg(a + o) - 12, b * 3, 2.9, .34, .3)
        m.note(basse, m.deg(a) - 24, b * 3, 2.6, .22)
    for q, l, d in m.melodie(ac, [[1, .5, .5, 1], [1.5, .5, 1], [2, 1], [.5, .5, .5, .5, 1]], "ABAC" + "ABDE" + "FGFC" + "ABDE" + "HIHC" + "FGFE" + "ABAC" + "ABDE", 9): m.note(cordes, m.deg(d) + 12, q, l * .9, .75, .1); m.note(clavecin, m.deg(d) + 12, q, l, .22, -.1)
    m.finir("age_4", 1.9, .27)
def age_5():
    m = Morceau(88, 4, 24, 48, "harmo", 27); ac = [0, 0, 5, 5, 3, 3, 4, 4]
    for b in range(24):
        a = ac[b % 8]
        for q, o in enumerate((0, 4, 7, 4, 2, 4, 7, 4)): m.note(piano, m.deg(a + o) - (12 if o == 0 else 0), b * 4 + q / 2, .7, .42, -.2)
        for q in range(8): m.note(tictac, None, b * 4 + q / 2, 0, .5 if q % 2 == 0 else .3, .5 if q % 2 else -.5)
        if b >= 8: m.note(cordes, m.deg(a) - 12, b * 4, 3.9, .5, .3); m.note(cordes, m.deg(a + 4), b * 4, 3.9, .35, .3); m.note(grave, None, b * 4, 0, .5)
    for q, l, d in m.melodie(ac, [[2, 1, 1], [1.5, .5, 1, 1], [3, 1], [1, .5, .5, 2]], "--------ABACABDEFGFCABAE", 9): m.note(cordes, m.deg(d) + 12, q, l * .95, .7, .1)
    m.finir("age_5", 2.1, .3)
def age_6():
    m = Morceau(80, 4, 20, 45, "mineur", 33); ac = [0, 5, 2, 6, 0, 5, 3, 4]
    for b in range(20):
        a = ac[b % 8]
        for o, p in ((0, -.3), (4, .3), (7, 0)): m.note(cordes, m.deg(a + o), b * 4, 3.9, .42, p)
        m.note(basse, m.deg(a) - 12, b * 4, 3.4, .28)
        for q, v in ((0, .5), (1, .3), (1.5, .16), (1.75, .16), (2, .45), (3, .3), (3.25, .14), (3.5, .2), (3.75, .22)): m.note(caisse, None, b * 4 + q, 0, v * .55, .25)
        m.note(grave, None, b * 4, 0, .6)
    for q, l, d in m.melodie(ac, [[2, 1, 1], [3, 1], [1.5, .5, 2], [4]], "----ABACDEDC--ABFFAC", 7): m.note(cuivre, m.deg(d), q, l * .93, .6, -.1)
    m.finir("age_6", 2.5, .34)
def age_7():
    m = Morceau(92, 4, 24, 50, "lydien", 41); ac = [0, 1, 5, 4, 0, 1, 2, 1]
    for b in range(24):
        a = ac[b % 8]
        for q, o in ((0, 0), (.75, 2), (1.5, 4), (2.25, 6), (3, 4), (3.5, 2)): m.note(electrique, m.deg(a + o), b * 4 + q, .9, .42, -.3 + q * .18)
        for q in (0, 1.5, 2.5): m.note(basse, m.deg(a) - 24, b * 4 + q, .9, .5)
        for q in range(8): m.note(hochet, None, b * 4 + q / 2, 0, .45 if q % 2 else .2, .45)
        if b >= 4: m.note(kick, None, b * 4, 0, .5); m.note(caisse, None, b * 4 + 2, 0, .22)
    for q, l, d in m.melodie(ac, [[3, 1], [1.5, .5, 2], [2, 2], [1, 1, 2]], "----ABACDEDC----ABFGABAC", 9): m.note(onde, m.deg(d) + 12, q, l, .55, .2)
    m.finir("age_7", 2.4, .34)
def age_8():
    m = Morceau(104, 4, 28, 45, "mineur", 47); ac = [0, 0, 5, 5, 2, 2, 6, 6]
    for b in range(28):
        a = ac[b % 8]
        for q, o in enumerate((0, 4, 7, 9, 7, 4, 11, 7, 0, 4, 7, 9, 14, 11, 9, 7)): m.note(synthe, m.deg(a + o), b * 4 + q / 4, .22, .26 + .06 * (q % 4 == 0), np.sin(q + b) * .6)
        if b % 2 == 0: [m.note(cordes, m.deg(a + o), b * 4, 7.8, .34, p) for o, p in ((0, -.4), (4, .4), (9, 0))]
        if b >= 4: [m.note(kick, None, b * 4 + q, 0, .62) for q in range(4)]; [m.note(basse, m.deg(a) - 12, b * 4 + q + .5, .4, .5) for q in range(4)]; [m.note(hochet, None, b * 4 + q / 2 + .25, 0, .5, .3) for q in range(8)]
        if b >= 8: m.note(clap, None, b * 4 + 1, 0, .3); m.note(clap, None, b * 4 + 3, 0, .3)
    for q, l, d in m.melodie(ac, [[2, 2], [3, 1], [1.5, 1.5, 1]], "--------ABACDEDC----ABACABAF", 9): m.note(electrique, m.deg(d) + 12, q, l, .5, .1)
    m.finir("age_8", 1.9, .27)
def age_9():
    m = Morceau(60, 4, 16, 48, "lydien", 53); ac = [0, 4, 1, 5, 0, 4, 2, 1]
    for b in range(16):
        a = ac[b % 8]
        for o, p, i in ((0, -.4, cordes), (4, .4, cordes), (8, 0, choeur), (11, .2, choeur)): m.note(i, m.deg(a + o), b * 4, 4.2, .42, p)
        m.note(bourdon, m.deg(a) - 24, b * 4, 3.6, .5)
        for q, o in enumerate((0, 4, 8, 11, 14, 11, 8, 4)): m.note(electrique, m.deg(a + o) + 12, b * 4 + q / 2, 1.2, .2, np.sin(q * 1.3) * .8)
    for q, l, d in m.melodie(ac, [[3, 1], [2, 2], [4], [1.5, .5, 2]], "--ABAC--ABDEFGAC", 9): m.note(cuivre if q >= 40 else onde, m.deg(d), q, l, .42, 0)
    m.finir("age_9", 4.2, .45)


def menu():
    """Thème de la Flamme : il monte de la quinte à l'octave, puis redescend en paix."""
    m = Morceau(72, 4, 16, 50, "dorien", 60); ac = [0, 5, 2, 6, 0, 3, 4, 0]; th = [(0, 1.5, 4), (1.5, .5, 5), (2, 2, 7), (4, 1.5, 9), (5.5, .5, 8), (6, 2, 7), (8, 1.5, 6), (9.5, .5, 7), (10, 1, 8), (11, 1, 6), (12, 4, 4), (16, 1.5, 4), (17.5, .5, 5), (18, 2, 7), (20, 1.5, 10), (21.5, .5, 9), (22, 2, 7), (24, 1, 6), (25, 1, 5), (26, 1, 4), (27, 1, 1), (28, 4, 0)]
    for b in range(16):
        a = ac[b % 8]
        for o, p in ((0, -.3), (4, .3), (7, .1)): m.note(cordes, m.deg(a + o) - 12, b * 4, 3.9, .5, p)
        for q, o in enumerate((0, 4, 7, 9, 7, 4, 2, 4)): m.note(lyre, m.deg(a + o), b * 4 + q / 2, 1, .3, -.4)
        m.note(grave, None, b * 4, 0, .75); m.note(tam, None, b * 4 + 2.5, 0, .3); m.note(tam, None, b * 4 + 3, 0, .4)
        if b >= 8: m.note(choeur, m.deg(a + 7), b * 4, 3.9, .5)
    for q, l, d in th: m.note(flute, m.deg(d) + 12, q, l * .96, .6, .1); m.note(cuivre, m.deg(d), q + 32, l * .95, .62, 0); m.note(cordes, m.deg(d) + 12, q + 32, l, .5, .2)
    m.finir("menu", 2.8, .35)


def bataille_0():
    m = Morceau(112, 4, 8, 45, "mineur", 70)
    for b in range(8):
        for q, f, v in ((0, grave, 1), (.75, tam, .5), (1.5, tam, .6), (2, grave, .8), (2.5, tam, .5), (3, dum, .7), (3.5, tam, .6), (3.75, tam, .4)): m.note(f, None, b * 4 + q, 0, v, .2 if f is tam else -.1)
        if b % 2 == 0: m.note(cuivre, 33, b * 4, 3, .55); m.note(cuivre, 40, b * 4, 3, .4)
    m.finir("bataille_0", 1.8, .27, .7)
def bataille_1():
    m = Morceau(116, 4, 8, 45, "mineur", 71)
    for b in range(8):
        for q in np.arange(0, 4, .25): m.note(caisse, None, b * 4 + q, 0, {0: .8, .5: .5}.get(q % 1, .25) if (q * 4) % 7 else .55, .15)
        m.note(grave, None, b * 4, 0, 1); m.note(grave, None, b * 4 + 2, 0, .7); r = [33, 33, 36, 31][b // 2]
        for q in (0, .5, 1, 1.5, 2, 2.5, 3, 3.5): m.note(cordes, r + 12, b * 4 + q, .3, .6, -.3)
        if b % 2: m.note(cuivre, r + 19, b * 4, 1.4, .5); m.note(cuivre, r + 24, b * 4 + 2, 1.6, .5)
    m.finir("bataille_1", 1.6, .24, .7)
def bataille_2():
    m = Morceau(124, 4, 8, 45, "mineur", 72)
    for b in range(8):
        r = [33, 33, 29, 31][b // 2]
        for q in range(4): m.note(kick, None, b * 4 + q, 0, 1); m.note(clap, None, b * 4 + q + .5, 0, .18)
        for q in range(16): m.note(basse, r + (12 if q % 4 == 3 else 0), b * 4 + q / 4, .2, .7 if q % 4 else .4); m.note(hochet, None, b * 4 + q / 4, 0, .45 if q % 2 else .25, .3)
        m.note(clap, None, b * 4 + 1, 0, .6); m.note(clap, None, b * 4 + 3, 0, .6)
        for q, o in ((0, 0), (.75, 3), (1.5, 7), (2.25, 10), (3, 7)): m.note(synthe, r + 24 + o, b * 4 + q, .5, .5, -.2)
    m.finir("bataille_2", 1.4, .2, .7)


# ------------------------------------------------------------------ un thème par peuple : autrefois, puis à l'ère des machines
# L'Europe garde les morceaux par âge.

koto = lambda m, d, v=1: corde(m, d, v, .8, .9965)
def pipa(m, d, v=1): return corde(m, d, v, .9, .991) * 1.1
def erhu(m, d, v=1): return filtre(cordes(m, d, v, 5000), 350) * 1.5
def sitar(m, d, v=1):
    x = corde(m, d + .6, v, .9, .9975); t = T(len(x) / R)[:len(x)]; y = np.tanh(x * 5) * .3 * np.exp(-t * 1.5); y[:len(t)] += .12 * np.sin(2 * np.pi * hz(m) * 4 * t) * np.exp(-t * 2.4) * v; return filtre(x * .55 + y, 180)
def balalaika(m, d, v=1):  # la même note, répétée très vite
    n = max(1, int(d * 11)); L = int(R / 11); r = np.zeros(int(R * (d + 1.6)))
    for k in range(n): x = corde(m, .12, v * (1 if k % 2 == 0 else .75), .7, .993)[:len(r) - k * L]; r[k * L:k * L + len(x)] += x
    return r * .55
def banjo(m, d, v=1): return filtre(corde(m, d * .6, v, 1, .985), 300) * 1.2
def accordeon(m, d, v=1): e = enveloppe(d, .06, .12); t = T(d + .12)[:len(e)]; return filtre(sum(((t * hz(m) * q) % 1 - .5) for q in (1, 1.006, .5)), 200, 3200) * e * v * .3
def harmonica(m, d, v=1): e = enveloppe(d, .05, .12); t = T(d + .12)[:len(e)]; f = hz(m) * (1 + .012 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t * 3 - .3, 0, 1)); p = np.cumsum(f) / R; return filtre((p % 1 - .5) + .6 * ((p * 1.004) % 1 - .5), 500, 3800) * e * v * .5
def voix_basse(m, d, v=1): return choeur(m - 12, d, v) * .9 + choeur(m, d, v) * .5
gong = lambda v=1: sum(np.sin(2 * np.pi * f * T(4)) * np.exp(-T(4) * k) for f, k in ((82, .9), (131, 1.2), (197, 1.6), (301, 2.4))) * v * .3
claves = lambda v=1: np.sin(2 * np.pi * 1150 * T(.08)) * np.exp(-T(.08) * 60) * v * .5
taiko = lambda v=1: peau(72, 1.0, 5, v * 1.1, 1.1)
def tabla(f): return lambda v=1: peau(f, .35, 11, v * .8, .35)
na, ge = tabla(330), tabla(98)
stomp = lambda v=1: peau(75, .25, 16, v) ; balai = lambda v=1: filtre(bruit(.18, 9), 2500) * np.exp(-T(.18) * 16) * v * .3


def _theme(nom, bpm, tm, nm, ton, gamme, graine, ac, motifs, forme, chant, haut, oct_, accomp, rythme, nappe=None, reverb=2.0, mix=.28, entree=0, moderne=False):
    """accomp : [(temps, degré, instrument, durée, force, côté)] ; rythme : [(temps, son, force, côté)], joués à chaque mesure."""
    m = Morceau(bpm, tm, nm, ton, gamme, graine)
    for b in range(nm):
        a = ac[b % len(ac)]
        for q, o, inst, d, v, p in accomp: m.note(inst, m.deg(a + o) - 12, b * tm + q, d, v, p)
        if b >= entree:
            for q, f, v, p in rythme: m.note(f, None, b * tm + q, 0, v, p)
        if nappe and b % 2 == 0: [m.note(nappe[0], m.deg(o) - 12 + nappe[2], b * tm, tm * 2 - .1, nappe[1], p) for o, p in ((a, -.3), (a + len(m.g) * 0 + 2, .3))]
        if moderne and b >= entree: [m.note(basse, m.deg(a) - 24, b * tm + q, .45, .42) for q in np.arange(0, tm, 1) + (.5 if moderne == 2 else 0)]; [m.note(kick, None, b * tm + q, 0, .42) for q in range(0, tm, 2 if tm == 4 else 3)]; [m.note(hochet, None, b * tm + q, 0, .35, .4) for q in np.arange(.5, tm, 1)]
    for q, l, d in m.melodie(ac, motifs, forme, haut): m.note(chant[int(q // (tm * 8)) % len(chant)], m.deg(d) + oct_, q, l * .95, .72, .12)
    m.finir(nom, reverb, mix)


def peuple(civ, ere):
    o = ere == 1; n = f"{civ}_{ere}"; M = [[1.5, .5, 2], [1, 1, 2], [1, .5, .5, 1, 1], [3, 1], [.5, .5, 1, 2]]
    if civ == "chine":
        _theme(n, 72 if not o else 92, 4, 20, 50, "gong", 101 + ere, [0, 0, 3, 4, 0, 3, 2, 0], M, "--ABAC-DAB--AEAEFFB-", [erhu, flute] if not o else [erhu, onde], 7, 12, [(q / 2, d, pipa, .7, .42, -.3 + q * .06) for q, d in enumerate((0, 2, 4, 5, 4, 2, 3, 2))], [(0, taiko, .4, -.1), (2.5, claves, .25, .4), (3, claves, .3, .4)], (cordes, .28, 0), 2.6, .34, 2, 1 if o else False)
    elif civ == "japon":
        _theme(n, 60 if not o else 84, 4, 16, 50, "in" if not o else "yo", 111 + ere, [0, 0, 2, 0, 3, 3, 1, 0], [[3, -1], [2, 1, 1], [1.5, .5, 2], [4]], "-A-BAC-DAB-CEFA-", [flute, koto], 7, 12, [(0, 0, koto, 1.5, .55, -.3), (1, 2, koto, 1, .4, -.2), (1.5, 4, koto, 1, .38, .0), (2.75, 5, koto, 1, .4, .2), (3.25, 4, koto, 1, .34, .3)], [(0, taiko, .65, 0), (3, taiko, .3, .15), (3.5, taiko, .22, .15), (2, claves, .2, .5)], (onde, .14, 12) if o else (bourdon, .3, -12), 3.2, .4, 2, 2 if o else False)
    elif civ == "inde":
        _theme(n, 88 if not o else 104, 4, 20, 50, "bhairav" if not o else "mixo", 121 + ere, [0, 0, 1, 0, 3, 3, 4, 0], [[1, .5, .5, 1, 1], [.5, .5, .5, .5, 2], [1.5, .5, 1, 1], [3, 1]], "--ABAC-ABD-AEAEFFAB-", [sitar, flute], 8, 0, [(0, 0, sitar, 2, .3, -.4), (1, 4, sitar, 1.5, .24, -.4), (2, 7, sitar, 1.5, .26, -.35), (3, 7, sitar, 1.5, .22, -.35)], [(0, ge, .8, -.1), (.5, na, .4, .2), (1, na, .5, .2), (1.5, ge, .45, -.1), (2, na, .55, .2), (2.75, na, .3, .2), (3, ge, .55, -.1), (3.5, na, .45, .2), (3.75, na, .25, .2)], (bourdon, .34, -12), 2.0, .3, 2, 1 if o else False)
    elif civ == "russie":
        _theme(n, 76 if not o else 96, 4, 20, 45, "mineur" if not o else "harmo", 131 + ere, [0, 3, 0, 4, 5, 3, 4, 0], [[2, 1, 1], [1.5, .5, 1, 1], [1, 1, 2], [3, 1]], "--ABAC--ABAC-EFEFABAC"[:20], [voix_basse, balalaika] if not o else [accordeon, cuivre], 7, 12, [(0, 0, corde, 1, .55, -.2), (1, 4, balalaika, .4, .3, .3), (1.5, 7, balalaika, .4, .26, .3), (2, 4, corde, 1, .45, -.2), (3, 7, balalaika, .8, .3, .3)], [(0, grave, .55, 0), (2, tam, .35, .2), (3, tam, .28, .2)], (cordes, .4, 0), 2.6, .36, 4, 1 if o else False)
    else:
        _theme(n, 104 if not o else 112, 4, 24, 50, "blues", 141 + ere, [0, 0, 3, 0, 0, 4, 3, 0], [[1, .5, .5, 1, 1], [1.5, .5, 2], [.5, .5, 1, 2], [3, 1], [1, 1, 1, 1]], "--ABAC--ABADEFEC--ABADEC", [harmonica, banjo] if not o else [electrique, harmonica], 7, 12, [(q / 2, d, banjo if not o else piano, .5, .4, -.25 + q * .05) for q, d in enumerate((0, 2, 3, 5, 4, 3, 2, 3))], [(0, stomp, .7, 0), (1, clap, .25, .1), (2, stomp, .6, 0), (3, clap, .28, .1)] + [(q + .5, balai, .6, .3) for q in range(4)], (cordes, .2, 0), 1.6, .22, 2, 1 if o else False)


PEUPLES = ("etats_unis", "russie", "chine", "inde", "japon")


def cor(civ):
    """L'appel aux armes de chaque peuple."""
    m = Morceau(96, 4, 2, 45, "mineur", 5); joue = lambda i, *l: [m.note(i, n, q, d, v, p) for n, q, d, v, p in l]
    if civ == "chine": m.note(gong, None, 0, 0, 1.3); joue(cuivre, (62, .5, .8, .6, -.2), (67, 1.3, .8, .7, .1), (69, 2.1, 2.2, .8, 0)); [m.note(taiko, None, q, 0, .7) for q in (0, 1.25, 2)]
    elif civ == "japon": joue(cuivre, (50, 0, 1.6, .8, 0), (57, 1.6, 2.4, .9, 0)); joue(bourdon, (50, 0, 3, .4, 0)); [m.note(taiko, None, q, 0, v) for q, v in ((0, 1), (2, .5), (2.5, .6), (2.9, .75), (3.2, .9), (3.45, 1.1))]
    elif civ == "inde": joue(harmonica, (62, 0, .6, .7, -.1), (63, .6, .4, .7, .1), (66, 1.0, .5, .8, -.1), (69, 1.5, 2.6, .9, 0)); joue(bourdon, (50, 0, 3, .5, 0)); [m.note(ge if k % 3 else grave, None, k * .33, 0, .8) for k in range(12)]
    elif civ == "russie": joue(cuivre, (45, 0, .9, .8, -.2), (52, .9, .9, .8, .2), (57, 1.8, 2.6, .9, 0)); joue(voix_basse, (57, 1.8, 2.6, .8, 0), (60, 1.8, 2.6, .5, .2)); [m.note(grave, None, q, 0, 1) for q in (0, .9, 1.8)]
    else: joue(cuivre, *[(n, q, d, .75, 0) for n, q, d in ((67, 0, .25), (67, .3, .25), (67, .6, .25), (72, .9, .6), (67, 1.6, .25), (72, 1.9, .3), (76, 2.25, 2.0))]); [m.note(caisse, None, k * .15, 0, .5) for k in range(18)]
    o = m.son[:int(R * 4.2)].sum(1); o *= np.clip((4.2 - T(len(o) / R)[:len(o)]) / .8, 0, 1); ir = filtre(np.random.default_rng(1).standard_normal(R) * np.exp(-T(1) * 5), haut=4000); ir /= np.sqrt((ir ** 2).sum()); o = o * .8 + fftconvolve(o, ir)[:len(o)] * .25; o = np.tanh(o / np.percentile(abs(o), 99.5)) * .8
    with wave.open("/tmp/cor.wav", "wb") as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((o * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/cor.wav", "-c:a", "libvorbis", "-q:a", "3", os.path.join(D, "..", f"cor_{civ}.ogg")], check=True); print("cor", civ)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "peuples":
        for c in (sys.argv[2].split(",") if len(sys.argv) > 2 else PEUPLES): cor(c); peuple(c, 0); peuple(c, 1)
        sys.exit()
    noms = [f"age_{i}" for i in range(10)] + ["menu", "bataille_0", "bataille_1", "bataille_2"]
    for n in (sys.argv[1].split(",") if len(sys.argv) > 1 else noms): globals()[n]()
