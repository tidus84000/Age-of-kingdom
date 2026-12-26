#!/usr/bin/env python3
"""Montage d'un acte : images intermédiaires, finition à 24 i/s, voix, sons, musique.
python3 monter.py acte1  → $FILM/acte1.mp4 (aperçu), $FILM/acte1.ogv (jeu) et $FILM/acte1.json (sous-titres)"""
import importlib, json, math, os, subprocess, sys, wave
import cv2, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import finition as F, generer_sons as G
import voix as V
SORTIE = os.environ.get("FILM", "/tmp/films"); FPS = 24; ICI = os.path.dirname(os.path.abspath(__file__)); SON = os.path.join(ICI, "..", "..", "assets", "sons"); POLICE = "/tmp/Cinzel.ttf"; R = 44100
adouci = lambda x: (lambda t: t * t * (3 - 2 * t))(max(0., min(1., x)))


def police():
    if not os.path.exists(POLICE):
        from fontTools.ttLib import TTFont
        f = TTFont(os.path.join(ICI, "..", "..", "assets", "polices", "Cinzel.woff2")); f.flavor = None; f.save(POLICE)


def entre(a, b, k, dis=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)):
    """Image intermédiaire par flot optique, dans les deux sens."""
    if k < 1e-3: return a
    g = [(np.clip(F.film(x[..., :3] * 1.4).mean(-1), 0, 1) * 255).astype(np.uint8) for x in (a, b)]; h, w = g[0].shape; X, Y = np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32)); ab, ba = dis.calc(g[0], g[1], None), dis.calc(g[1], g[0], None)
    w_ = lambda im, f, q: cv2.remap(im, X - f[..., 0] * q, Y - f[..., 1] * q, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); return w_(a, ab, k) * (1 - k) + w_(b, ba, 1 - k) * k


def plan(M, nom, p, ecrire, n0):
    d = f"{SORTIE}/{nom}"; ips = M.IPS[p]; n = int(M.DUREE[p] * FPS); lus = {}; o = object.__new__(M.PLANS[p]); der = max(int(f[2:6]) for f in os.listdir(d) if f.startswith(p + "_") and f.endswith(".npy"))
    def charge(i):
        if i not in lus:
            for q in [q for q in lus if q < i - 1]: del lus[q]
            j = f"{d}/{p}_{i:04d}.json"; lus[i] = (np.load(f"{d}/{p}_{i:04d}.npy").astype(np.float32), json.load(open(j)) if os.path.exists(j) else (-999., -999.))
        return lus[i]
    for i in range(n):
        t = i / FPS; q = min(t * ips, der); a = int(q); b = min(a + 1, der); k = q - a; (xa, pa), (xb, pb) = charge(a), charge(b); x = entre(xa, xb, k) if b > a else xa; P = tuple(u + (v - u) * k for u, v in zip(pa, pb)); o.ecran = lambda _: P
        y = o.finir(x[..., :3].copy(), x[..., 3].copy(), t, n0 + i); fin = M.DUREE[p] - t; prem, dern = p == M.ORDRE[0], p == M.ORDRE[-1]; y = y * adouci(t / (1.2 if prem else .35)) * adouci(fin / (1.1 if dern else .35))
        if dern: k = adouci((t - M.DUREE[p] + 3.1) / .9) * adouci((fin - .1) / 1.); y = F.titre(y, M.TITRE, M.ACTE, k, POLICE) if k > 0 else y
        ecrire(np.clip(y, 0, 1))
        if i % 48 == 0: print(p, i, n, flush=True)
    return n


class Bande:
    """La bande son : bruitages, musique et voix sur une même ligne de temps."""
    def __init__(s, M):
        s.debut = {}; s.total = 0.
        for p in M.ORDRE: s.debut[p] = s.total; s.total += M.DUREE[p]
        s.n = int(s.total * R); s.x = np.zeros(s.n); s.v = np.zeros(s.n); s.rg = np.random.default_rng(3); s.T = np.arange(s.n) / R; G.R = R
    env = lambda s, pts: np.interp(s.T, *zip(*pts))
    def bruit(s, a, b, n=None): y = G.filtre(s.rg.standard_normal(n or s.n), a, b); return y / abs(y).max()
    def poser(s, y, t, v, ou=None):
        i = int(t * R); y = y[:max(0, s.n - i)]; c = s.x if ou is None else ou; c[i:i + len(y)] += y * v
    def lire(s, f): w = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f, "-ar", str(R), "-ac", "1", "-f", "f32le", "-"], capture_output=True).stdout; return np.frombuffer(w, np.float32).astype(float)
    def vent(s, pts, v=.55): raf = .6 + .4 * np.sin(s.T * 1.3) * np.sin(s.T * .47 + 1); s.x += (s.bruit(160, 900) * .5 + s.bruit(700, 1500) * .32 * raf ** 2) * raf * s.env(pts) * v
    def mer(s, pts, v=.6): s.x += (s.bruit(90, 700) * .6 + s.bruit(900, 4500) * .25) * (.55 + .45 * np.sin(s.T * 1.05)) * s.env(pts) * v
    def grondement(s, pts, v=.6, a=35, b=170): s.x += s.bruit(a, b) * s.env(pts) * v
    def pluie(s, pts, v=.3): s.x += s.bruit(1800, 9000) * s.env(pts) * v
    def feu(s, pts, v=1.):
        e = s.env(pts) * v; s.x += s.bruit(60, 420) * e * .3
        for _ in range(int(s.total * 15)):
            t = s.rg.uniform(0, s.total - .1)
            if s.rg.random() < e[int(t * R)]: n = int(R * .03); c = s.bruit(1200, 7000, n) * np.exp(-np.arange(n) / R * s.rg.uniform(120, 500)); s.poser(c, t, s.rg.uniform(.05, .3))
    def pas(s, t, v): n = int(R * .22); s.poser(s.bruit(900, 5000, n) * np.exp(-np.arange(n) / R * 17), t + s.rg.uniform(-.05, .05), v)
    def souffle(s, t, v, d=1.5): n = int(R * d); s.poser(s.bruit(500, 2600, n) * np.sin(np.linspace(0, math.pi, n)) ** 1.4, t, v)
    def sourd(s, t, v, f=48, k=11.): x = np.arange(int(R * .9)) / R; s.poser(np.sin(2 * np.pi * np.cumsum(f * (1 + .5 * np.exp(-x * 30))) / R) * np.exp(-x * k), t, v)
    def explosion(s, t, v): n = int(R * 2.6); x = np.arange(n) / R; s.poser((s.bruit(30, 260, n) * np.exp(-x * 1.9) + s.bruit(300, 2500, n) * .35 * np.exp(-x * 6)), t, v); s.sourd(t, v * .9, 38, 4.)
    def bip(s, t, v, f=880, d=.12): x = np.arange(int(R * d)) / R; s.poser(np.sin(2 * np.pi * f * x) * np.minimum(1, x * 200) * np.exp(-x * 14), t, v)
    def moteur(s, pts, f=62, v=.5): e = s.env(pts); w = np.cumsum(f * (1 + .015 * np.sin(s.T * 5.1))) / R; s.x += sum(np.sin(2 * np.pi * w * k + k) / k for k in range(1, 9)) * (.7 + .3 * np.sin(2 * np.pi * s.T * 11)) * e * v * .4
    def fichier(s, f, t, v, etire=1., loin=False): c = s.lire(os.path.join(SON, f)); c = np.interp(np.arange(0, len(c), 1 / etire), np.arange(len(c)), c); s.poser(G.salle(c, 2.6, .55, 1800) if loin else c, t, v)
    def musique(s, f, pts): m = s.lire(os.path.join(SON, "musique", f)); m = np.tile(m, s.n // len(m) + 1)[:s.n]; s.x += m * s.env(pts)
    def voix(s, M):
        l = []
        for p, t, mor, sid, vit, qui, texte in M.VOIX: y, r = V.meilleure(mor, sid, vit); y = np.interp(np.arange(0, len(y), r / R), np.arange(len(y)), y) if r != R else y; s.poser(y, s.debut[p] + t, .95, s.v); l.append({"de": round(s.debut[p] + t, 2), "a": round(s.debut[p] + t + len(y) / R + .5, 2), "qui": qui, "texte": texte})
        return l
    def finir(s):
        # Le décor sonore s'efface un peu sous les répliques ; la voix, elle, n'est pas transformée
        e = G.filtre(abs(s.v), None, 4.); e = np.clip(e / (e.max() + 1e-9) * 1.6, 0, 1); x = s.x / max(1e-9, np.quantile(abs(s.x), .9995)) * .62 * (1 - .45 * e); y = np.tanh(x) + s.v * .8; return y / max(1., abs(y).max() / .95)


def ecrire_wav(f, y):
    with wave.open(f, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    nom = sys.argv[1]; M = importlib.import_module(nom); police(); muet = f"{SORTIE}/{nom}_muet.mkv"; image = "son" not in sys.argv[2:] or not os.path.exists(muet)
    if "muet" not in sys.argv[2:]: b = Bande(M); M.ambiance(b); st = b.voix(M); ecrire_wav(f"{SORTIE}/{nom}.wav", b.finir()); json.dump(st, open(f"{SORTIE}/{nom}.json", "w"), ensure_ascii=False, indent=1); print(st)
    if image:
        pr = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{M.L_}x{M.H_}", "-r", str(FPS), "-i", "-", "-vf", "scale=1280:544:flags=lanczos", "-c:v", "libx264", "-preset", "veryfast", "-crf", "12", "-pix_fmt", "yuv420p", muet], stdin=subprocess.PIPE); n = 0
        for p in M.ORDRE: n += plan(M, nom, p, lambda y: pr.stdin.write((y * 255 + .5).astype(np.uint8).tobytes()), n)
        pr.stdin.close(); pr.wait()
    if "muet" in sys.argv[2:]: sys.exit()
    e = lambda *a: subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", muet, "-i", f"{SORTIE}/{nom}.wav", *a], check=True)
    e("-c:v", "libx264", "-crf", "24", "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", f"{SORTIE}/{nom}.mp4"); e("-vf", "hqdn3d=2:1.5:4:4", "-c:v", "libtheora", "-q:v", "7", "-g", "48", "-c:a", "libvorbis", "-q:a", "5", "-shortest", f"{SORTIE}/{nom}.ogv")
    print({x: os.path.getsize(f"{SORTIE}/{nom}.{x}") // 1024 for x in ("mp4", "ogv")}, "Ko")
