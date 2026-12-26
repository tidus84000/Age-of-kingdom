#!/usr/bin/env python3
"""Rendu d'un plan. python3 film.py acte1 A [début fin [pas]]  → $FILM/acte1/A_####.npy (couleurs et profondeur) et .png"""
import importlib, json, os, sys, time
import cv2, numpy as np
SORTIE = os.environ.get("FILM", "/tmp/films")


def ecran_de(sc):
    from bpy_extras.object_utils import world_to_camera_view as w
    def e(p): bpy.context.view_layer.update(); q = w(sc, sc.camera, Vector(p)); return q.x * sc.render.resolution_x, (1 - q.y) * sc.render.resolution_y
    return e


if __name__ == "__main__":
    nom, pl = sys.argv[1:3]; M = importlib.import_module(nom)
    from acteurs import *
    import finition as F
    os.makedirs(f"{SORTIE}/{nom}", exist_ok=True); t0 = time.time(); s = M.PLANS[pl](); e_ = ecran_de(s.sc); ips = M.IPS[pl]; n = int(M.DUREE[pl] * ips) + 1; I = range(n) if len(sys.argv) < 5 else range(int(sys.argv[3]), min(n, int(sys.argv[4])), int(sys.argv[5]) if len(sys.argv) > 5 else 1); print("décor", round(time.time() - t0), "s", flush=True)
    for i in I:
        f = f"{SORTIE}/{nom}/{pl}_{i:04d}"
        if os.path.exists(f + ".npy"): continue
        t0 = time.time(); t = i / ips; s.pose(t); image(f + ".exr"); x, z = F.lire(f + ".exr"); os.remove(f + ".exr"); x = x.clip(0, 6e4)
        lum = s.lumiere() if hasattr(s, "lumiere") else None; P = tuple(e_(lum)) if lum is not None else (-999., -999.); s.ecran = lambda _: P; json.dump([float(v) for v in P], open(f + ".json", "w"))
        np.save(f + ".npy", np.concatenate([x, z[..., None].clip(0, 6e4)], -1).astype(np.float16)); y = s.finir(x.copy(), z, t, i); cv2.imwrite(f + ".png", (y[..., ::-1] * 255).astype(np.uint8)); print(pl, i, "/", n, round(time.time() - t0, 1), flush=True)
