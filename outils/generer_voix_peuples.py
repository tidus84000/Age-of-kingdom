#!/usr/bin/env python3
"""Répliques des villageois et des soldats dans la langue de leur peuple (textes et traductions : data/voix.json).

Anglais, russe, hindi et japonais : Supertonic 3 ; chinois : Kokoro multi-langues v1.1 (Apache 2.0), tous deux par sherpa-onnx.
$VOIX : dossier des modèles ; $ECOUTE : Whisper, pour garder la prise la mieux comprise.
    python3 outils/generer_voix_peuples.py [chine,japon...] [ordre_0,agace_0]
"""
import difflib, json, os, re, sys, unicodedata
import numpy as np, sherpa_onnx as so
from scipy.signal import resample_poly
import generer_sons as G
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "films"))
import voix as V
D = os.path.join(G.D, "voix", "peuples"); os.makedirs(D, exist_ok=True)
K = os.path.join(os.environ.get("VOIX", "/tmp/voix"), "kokoro-multi-lang-v1_1", "")
M = os.environ.get("ECOUTE", "/tmp/asr/sherpa-onnx-whisper-small/")
TEXTES = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "voix.json")))
# voix : villageois, villageoise, soldat
QUI = {"etats_unis": (7, 3, 6), "russie": (9, 1, 8), "inde": (7, 3, 6), "japon": (9, 1, 8), "chine": (60, 5, 70)}
_z, _r = None, {}


def prise(civ, texte, voix, vitesse):
    global _z
    if civ == "chine":
        if _z is None: _z = so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(kokoro=so.OfflineTtsKokoroModelConfig(model=K + "model.onnx", voices=K + "voices.bin", tokens=K + "tokens.txt", data_dir=K + "espeak-ng-data", dict_dir=K + "dict", lexicon=K + "lexicon-us-en.txt," + K + "lexicon-zh.txt"), num_threads=2)))
        a = _z.generate(texte, sid=voix, speed=vitesse); s, r = np.array(a.samples, float), a.sample_rate
        i = np.where(abs(s) > .012 * abs(s).max())[0]; s = s[max(0, i[0] - 600):i[-1] + 2200]; return s / abs(s).max(), r
    if V._t is None: V.dire(["Bonjour."], 7, 1.0, 2)
    g = so.GenerationConfig(); g.sid = voix; g.num_steps = 24; g.speed = vitesse; g.extra = {"lang": TEXTES[civ]["langue"]}
    s = np.array(V._t.generate(texte, g).samples, float); i = np.where(abs(s) > .012 * abs(s).max())[0]; s = s[max(0, i[0] - 900):i[-1] + 2600]; n = 500; s[:n] *= np.linspace(0, 1, n); s[-n:] *= np.linspace(1, 0, n)
    return s / abs(s).max(), V._t.sample_rate


def ecouter(s, r, langue):
    if not os.path.isdir(M): return None
    if langue not in _r: _r[langue] = so.OfflineRecognizer.from_whisper(encoder=M + "small-encoder.int8.onnx", decoder=M + "small-decoder.int8.onnx", tokens=M + "small-tokens.txt", language=langue)
    x = np.interp(np.arange(0, len(s), r / 16000), np.arange(len(s)), s).astype(np.float32); x = np.concatenate([np.zeros(6400, np.float32), x, np.zeros(max(6400, 64000 - len(x)), np.float32)])
    q = _r[langue].create_stream(); q.accept_waveform(16000, x); _r[langue].decode_stream(q); return q.result.text


net = lambda t: "".join(c for c in t.lower() if unicodedata.category(c)[0] in "LMN")
if __name__ == "__main__":
    seuls = sys.argv[2].split(",") if len(sys.argv) > 2 else None  # exemple : ordre_0,agace_0
    for civ in (sys.argv[1].split(",") if len(sys.argv) > 1 else TEXTES):
        t = TEXTES[civ]
        for theme in ("choisi", "ordre", "travail", "fini", "agace", "pret", "attaque"):
            for i, (texte, _) in enumerate(t[theme]):
                if seuls and f"{theme}_{i}" not in seuls: continue
                for k, g in (((2, "s"),) if theme in ("pret", "attaque") else ((0, "h"), (1, "f"))):
                    x = t.get("feminin", {}).get(texte, texte) if g == "f" else texte; mieux = None
                    for _ in range(4):
                        s, r = prise(civ, x, QUI[civ][k], 1.1 if theme == "attaque" else 1.0); e = ecouter(s, r, t["langue"]); n = 1 if e is None else difflib.SequenceMatcher(None, net(x), net(e)).ratio()
                        if mieux is None or n > mieux[0]: mieux = (n, s, r, e)
                        if n > .95 or civ == "chine": break
                    print(civ, theme, i, g, round(mieux[0], 2), x, "|", mieux[3], round(len(mieux[1]) / mieux[2], 1), flush=True)
                    G.ecrire(f"{civ}_{g}_{theme}_{i}", G.filtre(resample_poly(mieux[1], G.R, mieux[2]), 70), .85 if g == "s" else .75, D)
