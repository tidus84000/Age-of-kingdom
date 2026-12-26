#!/usr/bin/env python3
"""Montage du film : images intermédiaires, finition à 24 i/s, son, vidéo. python3 monter.py /chemin/voix"""
import json, math, os, subprocess, sys
import cv2, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import finition as F, generer_sons as G
from premier_feu import *
R = G.R; SON = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sons"); POLICE = os.path.join(SON, "..", "polices"); POLICE = next(os.path.join(POLICE, f) for f in sorted(os.listdir(POLICE)) if f.endswith(".ttf"))
SORTIE_V = "/tmp/film/premier_feu.mp4"; FPS = 24; ORDRE = "ABCD"


def entre(a, b, k, dis=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)):
    """Image intermédiaire par flot optique, dans les deux sens."""
    if k < 1e-3: return a
    g = [(np.clip(F.film(x[..., :3] * 1.4).mean(-1), 0, 1) * 255).astype(np.uint8) for x in (a, b)]; h, w = g[0].shape; X, Y = np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32)); ab, ba = dis.calc(g[0], g[1], None), dis.calc(g[1], g[0], None)
    w_ = lambda im, f, q: cv2.remap(im, X - f[..., 0] * q, Y - f[..., 1] * q, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); A, B = w_(a, ab, k), w_(b, ba, 1 - k); return A * (1 - k) + B * k


class Vue:
    """Projette un point du monde sans rouvrir le décor : on garde les coordonnées écran par image."""


def plan(p, ecrire, n0):
    ips = IPS[p]; n = int(DUREE[p] * FPS); lus = {}; S = {"A": A_, "B": B_, "C": C_, "D": D_}[p]; o = object.__new__(S); pts = json.load(open(f"/tmp/film/{p}_points.json")) if os.path.exists(f"/tmp/film/{p}_points.json") else {}
    def charge(i):
        if i not in lus:
            for q in [q for q in lus if q < i - 1]: del lus[q]
            lus[i] = np.load(f"/tmp/film/{p}_{i:04d}.npy").astype(np.float32)
        return lus[i]
    der = max(int(f[2:6]) for f in os.listdir("/tmp/film") if f.startswith(p + "_0") and f.endswith(".npy"))
    class L:  # stand-in : .location sert de clé
        location = None
    o.torche = L(); o.l = L()
    for i in range(n):
        t = i / FPS; q = min(t * ips, der); a = int(q); x = entre(charge(a), charge(min(a + 1, der)), q - a) if a < der else charge(a)
        def ec(_): P = pts.get(str(a)); P2 = pts.get(str(min(a + 1, der)), P); return tuple(P[j] + (P2[j] - P[j]) * (q - a) for j in (0, 1)) if P else (-999., -999.)
        o.ecran = ec; y = o.finir(x[..., :3].copy(), x[..., 3].copy(), t, n0 + i)
        if p != "A": y = y * adouci(t / .35)
        fin = DUREE[p] - t; y = y * adouci(fin / (.35 if p != "D" else 1.1))
        if p == "D": k = adouci((t - 3.9) / .9) * adouci((fin - .1) / 1.0); y = F.titre(y, "LE PREMIER FEU", "ÂGE DE PIERRE", k, POLICE) if k > 0 else y
        ecrire(y)
        if i % 24 == 0: print(p, i, n, flush=True)
    return n


def son(voix):
    tot = sum(DUREE[p] for p in ORDRE); N_ = int(tot * R); mix = np.zeros(N_); deb = {}; q = 0
    for p in ORDRE: deb[p] = q; q += DUREE[p]
    def poser(s, t, v): i = int(t * R); s = s[:max(0, N_ - i)]; mix[i:i + len(s)] += s * v
    def lire_(f): w = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f, "-ar", str(R), "-ac", "1", "-f", "f32le", "-"], capture_output=True).stdout; return np.frombuffer(w, np.float32).astype(float)
    rg = np.random.default_rng(3); T = np.arange(N_) / R; env = lambda pts: np.interp(T, *zip(*pts))
    v = G.filtre(rg.standard_normal(N_), 160, 900); g = G.filtre(rg.standard_normal(N_), 700, 1500); raf = .6 + .4 * np.sin(T * 1.3) * np.sin(T * .47 + 1); f = env([(0, 0), (1, 1), (deb["B"], 1), (deb["B"] + .4, .5), (deb["C"], .45), (deb["C"] + 3, .18), (deb["D"], .2), (tot - 1, .22), (tot, 0)]); mix += (v / abs(v).max() * .5 + g / abs(g).max() * .32 * raf ** 2) * raf * f * .55
    for i in range(11): c = G.filtre(rg.standard_normal(int(R * .22)), 900, 5000) * np.exp(-np.arange(int(R * .22)) / R * 17); poser(c / abs(c).max(), .35 + i * .47 + rg.uniform(-.05, .05), .16)
    fe = env([(0, 0), (deb["B"], 0), (deb["B"] + .3, .12), (deb["C"], .15), (deb["C"] + 1.5, .2), (deb["C"] + 3.4, 1), (deb["D"], .9), (deb["D"] + .3, 0), (tot, 0)]); r = G.filtre(rg.standard_normal(N_), 60, 420); mix += r / abs(r).max() * fe * .30
    for _ in range(330):
        t = rg.uniform(0, tot - .1); k = np.interp(t, T[::2000], fe[::2000])
        if rg.random() < k: c = G.filtre(rg.standard_normal(int(R * .03)), 1200, 7000) * np.exp(-np.arange(int(R * .03)) / R * rg.uniform(120, 500)); poser(c / abs(c).max(), t, rg.uniform(.05, .3))
    s = G.filtre(rg.standard_normal(int(R * 1.5)), 500, 2600); s *= np.sin(np.linspace(0, math.pi, len(s))) ** 1.4; poser(s / abs(s).max(), deb["B"] + 1.1, .22)
    for t, a, fr in ((deb["D"] + .9, .8, 1.), (deb["D"] + 3.6, .55, .86)): c = lire_(os.path.join(SON, "combat", "cri_mammouth_%d.ogg" % (0 if fr == 1 else 1))); c = np.interp(np.arange(0, len(c), fr * .8), np.arange(len(c)), c); poser(G.salle(c, 2.6, .55, 1800), t, a * .5)
    for i in range(12): x = np.arange(int(R * .5)) / R; c = np.sin(2 * np.pi * np.cumsum(48 * (1 + .5 * np.exp(-x * 30))) / R) * np.exp(-x * 11); poser(c, deb["D"] + .3 + i * .52, .34)
    for f_, t in voix: poser(lire_(f_), deb[t[0]] + t[1], 1.05)
    m = lire_(os.path.join(SON, "musique", "age_0.ogg"))[:N_]; m = np.pad(m, (0, N_ - len(m))); mix += m * env([(0, .0), (deb["B"], .18), (deb["C"] + 1.5, .22), (deb["C"] + 3.5, .55), (deb["D"], .55), (tot - 1.2, .6), (tot, 0)])
    mix = np.tanh(mix / max(1, abs(mix).max()) * 1.35) * .85; import wave
    with wave.open("/tmp/film/son.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((mix * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    son([(sys.argv[1], ("B", 3.25)), (sys.argv[2], ("D", 1.9))])
    pr = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{L_}x{H_}", "-r", str(FPS), "-i", "-", "-i", "/tmp/film/son.wav", "-vf", "scale=1280:544:flags=lanczos", "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", SORTIE_V], stdin=subprocess.PIPE)
    n = 0
    for p in ORDRE: n += plan(p, lambda y: pr.stdin.write((y * 255 + .5).astype(np.uint8).tobytes()), n)
    pr.stdin.close(); pr.wait(); print(SORTIE_V, os.path.getsize(SORTIE_V))
