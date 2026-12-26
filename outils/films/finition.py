"""Étalonnage des images : brume, neige en profondeur, halo des flammes, grain, titres. OpenCV et numpy."""
import math, sys
import cv2, numpy as np, OpenEXR
from PIL import Image, ImageDraw, ImageFont


def lire(f):
    x = OpenEXR.File(f, separate_channels=True); ch = {k: v for p in x.parts for k, v in p.channels.items()}
    c = lambda fin: np.array(next(ch[k] for k in ch if k.endswith(fin)).pixels, np.float32); return np.stack([c("Combined." + q) for q in "RGB"], -1), np.minimum(c("Depth.Z") if any(k.endswith("Depth.Z") for k in ch) else c("Depth.V"), 1e4)


def film(x):
    """Courbe filmique douce."""
    x = np.maximum(x, 0); a, b, c, d, e = 2.51, .03, 2.43, .59, .14; y = np.clip(x * .75 * (a * x * .75 + b) / (x * .75 * (c * x * .75 + d) + e), 0, 1); return np.where(y <= .0031308, y * 12.92, 1.055 * y ** (1 / 2.4) - .055)


def halo(x, force=.12):
    h, w = x.shape[:2]; p = cv2.resize(np.maximum(x - .9, 0).clip(0, 12), (w // 4, h // 4), interpolation=cv2.INTER_AREA); return x + cv2.resize(cv2.GaussianBlur(p, (0, 0), 5) * .5 + cv2.GaussianBlur(p, (0, 0), 22) * .8, (w, h)) * force


def bruit(h, w, ech, graine, dx=0., dy=0.):
    """Bruit doux qui défile."""
    r = np.random.default_rng(graine); o = np.zeros((h, w), np.float32); X, Y = np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32))
    for k in range(4):
        g = np.pad(r.random((64, 64), np.float32), 3, mode="wrap"); e = ech / 2 ** k; o += cv2.remap(g, ((X + dx * (1 + .3 * k)) / e) % 64 + 3, ((Y + dy) / e * 1.8) % 64 + 3, cv2.INTER_CUBIC) / 2 ** k
    return o / 1.875


def brume(x, z, coul, dens, t, vent=60., nappe=.6, graine=3):
    h, w = z.shape; z = cv2.GaussianBlur(cv2.medianBlur(np.minimum(z, 3000).astype(np.float32), 5), (0, 0), 1.1); n = bruit(h, w, 210, graine, -t * vent, t * 6); k = 1 - np.exp(-z * dens * (1 + nappe * (n - .5) * 2.4)); return x * (1 - k[..., None]) + np.array(coul, np.float32) * k[..., None]


def neige(x, z, t, nb=1500, vent=(5., -1.6), lumiere=(.5, .6, .8), focale=1.25, graine=5, proche=1.2, loin=26., pose=1 / 36, taille=.011, feux=()):
    """Flocons en trois dimensions, cachés par le décor, filés par le vent, flous de près."""
    h, w = z.shape; r = np.random.default_rng(graine); V = np.array((14., 9., 1.)); P = r.random((nb, 3)); d = proche * (loin / proche) ** P[:, 2]; lx = d / focale * 1.25; ly = lx * h / w * 1.5
    ph = r.uniform(0, 6.28, nb); couche = np.zeros_like(x)
    def ou(q): X = (P[:, 0] * 2 * lx + vent[0] * q * (.8 + .4 * P[:, 1]) + .15 * np.sin(q * 2.1 + ph)) % (2 * lx) - lx; Y = (P[:, 1] * 2 * ly + vent[1] * q + .1 * np.sin(q * 1.7 + ph * 2)) % (2 * ly) - ly; return w / 2 + X / d * focale * w / 2, h / 2 - Y / d * focale * w / 2
    x0, y0 = ou(t); x1, y1 = ou(t + pose)
    for i in np.argsort(-d):
        a, b, e, f = x0[i], y0[i], x1[i], y1[i]
        if not (0 <= a < w and 0 <= b < h) or abs(e - a) > w / 3 or abs(f - b) > h / 3 or z[int(b), int(a)] < d[i]: continue
        ray = max(.45, taille / d[i] * focale * w / 2 * .5); flou = min(6., max(0, 2.2 / d[i] - .5) * 1.5); R = ray + flou; al = min(1., (ray / R) ** 1.5 * 1.5) * (.42 if ray <= .45 else .7) * .8; c = np.array(lumiere)
        for fx, fy, fc, fr in feux: c = c + np.array(fc) * math.exp(-((a - fx) ** 2 + (b - fy) ** 2) / fr ** 2)
        m = int(R + abs(e - a) / 2 + abs(f - b) / 2 + 3); cx, cy = (a + e) / 2, (b + f) / 2; X0, Y0 = max(0, int(cx - m)), max(0, int(cy - m)); X1, Y1 = min(w, int(cx + m) + 1), min(h, int(cy + m) + 1)
        if X1 <= X0 or Y1 <= Y0: continue
        gx, gy = np.meshgrid(np.arange(X0, X1) - a, np.arange(Y0, Y1) - b); vx, vy = e - a, f - b; L = vx * vx + vy * vy + 1e-6; u = np.clip((gx * vx + gy * vy) / L, 0, 1); D = np.hypot(gx - u * vx, gy - u * vy); k = (np.clip((R - D) / max(1., R * .9) + (.5 if R < 1.2 else 0.), 0, 1) ** 1.3 * al * 1.15 / (1 + math.sqrt(L) / (2 * R) * .55))[..., None]; couche[Y0:Y1, X0:X1] = couche[Y0:Y1, X0:X1] * (1 - k) + 0; x[Y0:Y1, X0:X1] = x[Y0:Y1, X0:X1] * (1 - k) + c * k
    return x


def etincelles(x, z, t, ou, nb=40, graine=2, haut=200, force=6.):
    r = np.random.default_rng(graine); h, w = z.shape
    for i in range(nb):
        v = 1.4 + r.random() * 1.6; k = (t / v + r.random()) % 1; a, b, c = r.random(3); X = ou[0] + (a - .5) * 60 + math.sin(t * 2.2 + i) * 14 * k + (b - .35) * 110 * k; Y = ou[1] - k * haut * (.6 + .7 * c)
        if 1 < X < w - 2 and 1 < Y < h - 2: cv2.circle(x, (int(X * 8), int(Y * 8)), int(8 * (.6 + .7 * c)), tuple(float(q) * force * (1 - k) for q in (1., .42, .1)), -1, cv2.LINE_AA, 3)
    return x


def finir(x, i, ombre=(.96, 1., 1.08), clair=(1.05, 1., .93), sat=1.05, vignette=.45, grain=.022):
    y = film(halo(x)); g = y.mean(-1, keepdims=True); y = g + (y - g) * sat; y = y * (np.array(ombre) * (1 - g) + np.array(clair) * g); h, w = y.shape[:2]; X, Y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h)); y *= (1 - vignette * np.clip((X ** 2 * .75 + Y ** 2 * .55) - .15, 0, 1))[..., None]
    n = cv2.GaussianBlur(np.random.default_rng(1000 + i).standard_normal((h, w)).astype(np.float32), (0, 0), .7) * 1.6; return np.clip(y + (n * grain * (1.15 - g[..., 0]))[..., None], 0, 1)


def titre(y, texte, sous, a, police):
    h, w = y.shape[:2]; im = Image.new("L", (w, h)); d = ImageDraw.Draw(im); f1, f2 = ImageFont.truetype(police, 62), ImageFont.truetype(police, 19)
    def espace(t, f, cy, e):
        l = sum(d.textlength(c, font=f) + e for c in t) - e; X = w / 2 - l / 2
        for c in t: d.text((X, cy), c, 255, font=f, anchor="lm"); X += d.textlength(c, font=f) + e
    espace(sous, f2, h * .37, 7); espace(texte, f1, h * .50, 5); m = np.asarray(im, np.float32)[..., None] / 255 * a; o = cv2.GaussianBlur(m[..., 0], (0, 0), 9)[..., None]; return (y * (1 - .55 * o)) * (1 - m) + np.array((.98, .93, .84)) * m


def poser_ciel(x, z, c, loin=2000):
    """Remplace le vide par l'image de ciel c, bords adoucis."""
    a = np.clip(cv2.GaussianBlur((cv2.medianBlur(np.minimum(z, 3000).astype(np.float32), 5) > loin).astype(np.float32), (0, 0), 1.), 0, 1)[..., None]; return (c * a + np.minimum(x, 40) * (1 - a)).astype(np.float32)


def pluie(x, z, t, nb=900, lum=(.4, .5, .65), graine=6, penche=.12, vit=9.):
    h, w = z.shape; r = np.random.default_rng(graine); P = r.random((nb, 3)); d = 1.2 * 14 ** P[:, 2]; c = np.zeros((h, w), np.float32)
    for i in range(nb):
        L = h * .30 / d[i] + 4; b = ((P[i, 1] * 1.4 + t * vit / d[i]) % 1.4 - .2) * h; a = (P[i, 0] * 1.2 - .1) * w + (b / h) * penche * w * .3
        if 0 <= a < w and 0 <= b < h and z[int(b), int(a)] > d[i]: q = np.zeros((1,)); cv2.line(c, (int(a * 8), int(b * 8)), (int((a + L * penche) * 8), int((b + L) * 8)), float(.05 + .16 / d[i]), 1 if d[i] > 2 else 2, cv2.LINE_AA, 3)
    return x + cv2.GaussianBlur(c, (0, 0), .75)[..., None] * np.array(lum, np.float32)


def etoiles(h, w, graine=1, nb=900, force=1.5):
    r = np.random.default_rng(graine); c = np.zeros((h, w, 3), np.float32)
    for _ in range(nb): c[r.integers(0, h), r.integers(0, w)] = np.array((.9, .95, 1.1)) * r.random() ** 4 * force * 3
    return cv2.GaussianBlur(c, (0, 0), .7) * 1.6


def rayons(x, P, force=.35, n=24):
    """Rais de lumière partant de P."""
    h, w = x.shape[:2]; m = cv2.resize(np.maximum(x - .8, 0).clip(0, 5), (w // 2, h // 2)); o = m.copy(); c = (P[0] / 2, P[1] / 2)
    for i in range(1, n): o += cv2.warpAffine(m, cv2.getRotationMatrix2D(c, 0, 1 + .045 * i), (w // 2, h // 2)) * (1 - i / n)
    return x + cv2.resize(cv2.GaussianBlur(o, (0, 0), 1.5), (w, h)) * force / n * 2
