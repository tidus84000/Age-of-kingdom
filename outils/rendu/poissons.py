#!/usr/bin/env python3
"""Poissons nageant vers la droite. Lignes 0-2 : vus d'en haut, un peu de flanc ; 3-5 : de profil, pour les sauts. 8 images de nage."""
from base import *

L, H, NB = 48, 26, 8
# dos, flanc, ventre, rayures, largeur, hauteur, longueur en cases
E = [
    ("#2f6f78", "#9fb9bd", "#eef0ea", "#1d434a", .05, .06, .43),   # maquereau
    ("#59686a", "#b9bfb8", "#f3efe4", None, .056, .074, .46),        # bar
    ("#7b5a4c", "#c9a79a", "#efe2d8", None, .056, .072, .47),   # saumon
]


def poisson(k, phase, r):
    dos, flanc, ventre, raies, w, h, lo = E[k]
    md, mf, mv = mat(dos, .45, .15, 24, .1), mat(flanc, .38, .12, 30, .1), mat(ventre, .45, .06, 20, .05)
    mr = mat(raies, .35, .1, 20, .05) if raies else md
    fin = mat(dos, .5, .2, 30, .1)
    prof = [(0, .02), (.03, .3), (.09, .62), (.18, .9), (.3, 1), (.45, .95), (.6, .74), (.74, .46), (.86, .22), (.93, .15)]
    dev = lambda s: .16 * lo * (s ** 2) * math.sin(phase - 4.2 * s) + .012 * math.sin(phase)
    def pt(s, y, z): return V(lo * (.5 - s), y + dev(s), z)
    n, m = 24, 48; anneaux = []
    for i in range(m):
        s = .93 * i / (m - 1); q = next(j for j in range(len(prof) - 1) if prof[j + 1][0] >= s - 1e-9)
        (a, u), (b, v) = prof[q], prof[q + 1]; t = (s - a) / (b - a); t = t * t * (3 - 2 * t); e = u + (v - u) * t
        anneaux.append((s, [pt(s, w * e * math.sin(2 * math.pi * j / n), h * e * math.cos(2 * math.pi * j / n)) for j in range(n)]))
    # Du dos sombre au ventre clair, par bandes fondues
    def mel(a, b, q): return "#%02x%02x%02x" % tuple(round(int(a[c:c + 2], 16) * (1 - q) + int(b[c:c + 2], 16) * q) for c in (1, 3, 5))
    bandes = [(-2, mv), (-.62, mat(mel(flanc, ventre, .55), .4, .08, 30, .05)), (-.4, mf), (.1, mat(mel(dos, flanc, .62), .4, .1, 30, .05)), (.3, mat(mel(dos, flanc, .3), .4, .12, 30, .05)), (.5, md)]
    vs = [p for _s, an in anneaux for p in an]; fs, ms = [], []
    for i in range(m - 1):
        for j in range(n):
            z = math.cos(2 * math.pi * (j + .5) / n) + .12 * math.sin(i * 2.4)
            ma = [x for lim, x in bandes if z >= lim][-1]
            if raies and z > .25 and (i + j // 3) % 4 == 1 and .14 < anneaux[i][0] < .85: ma = mr
            c = i * n; fs.append((c + j, c + (j + 1) % n, c + n + (j + 1) % n, c + n + j)); ms.append(ma)
    o = objet(vs, fs, md, True, 0, r); tous = list(dict.fromkeys(ms)); o.data.materials.clear()
    for x in tous: o.data.materials.append(x)
    for p, x in zip(o.data.polygons, ms): p.material_index = tous.index(x)
    def nageoire(p):
        for d in (.002, -.002): objet([V(q.x, -q.y + d, q.z) for q in p], [tuple(range(len(p)))], fin, False, 0, r)
    nageoire([pt(.9, 0, .1 * h), pt(1.06, 0, 1.15 * h), pt(1.0, 0, 0), pt(1.06, 0, -1.1 * h), pt(.9, 0, -.1 * h)])
    nageoire([pt(.32, 0, .9 * h), pt(.42, 0, 1.5 * h), pt(.58, 0, .8 * h)]); nageoire([pt(.64, 0, .55 * h), pt(.7, 0, .95 * h), pt(.76, 0, .4 * h)])
    nageoire([pt(.62, 0, -.6 * h), pt(.72, 0, -1.1 * h), pt(.76, 0, -.4 * h)])
    bat = .25 * math.sin(phase * 1.0)
    for c in (-1, 1):
        objet([pt(.24, c * w * .85, -.2 * h), pt(.38, c * w * (2.1 + bat * c), -.45 * h), pt(.4, c * w * 1.3, -.4 * h)], [(0, 1, 2)], fin, False, 0, r)
        boule(lo * (.5 - .085), c * w * .56 + dev(.085), h * .2, h * .13, mat("#b8ad84", .3), parent=r); boule(lo * (.5 - .083), c * w * .62 + dev(.085), h * .22, h * .11, mat("#0c0c0c", .1), parent=r)


if __name__ == "__main__":
    im0 = np.zeros((H * S * 6, L * S * NB, 4), np.float32)
    for l in range(6):
        for k in range(NB):
            neuf(); sc = bpy.context.scene; sc.cycles.samples = 24
            r = vide(); r.rotation_euler = (math.radians(-24 if l < 3 else -84), 0, 0)
            poisson(l % 3, 2 * math.pi * k / NB, r)
            sc.render.resolution_x, sc.render.resolution_y = L * S, H * S
            sc.camera.data.ortho_scale = L / CASE_PX * 1.12; sc.camera.location = (0, 0, 20); sc.camera.rotation_euler = (0, 0, 0)
            im0[l * H * S:(l + 1) * H * S, k * L * S:(k + 1) * L * S] = rendre()[0]
    ecrire("poissons", im0); fiche("poissons", [L, H, L // 2, H // 2, NB, 6])
