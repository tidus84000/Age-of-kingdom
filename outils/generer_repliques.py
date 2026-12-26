#!/usr/bin/env python3
"""Répliques des scènes de campagne (data/cinematiques.json) : une voix par personnage.

pip install piper-tts numpy scipy ; deux modèles du projet sherpa-onnx dans le même dossier :
vits-piper-fr_FR-upmc-medium (CC BY-SA 4.0), vits-piper-fr_FR-siwis-medium (CC BY 4.0)
    python3 outils/generer_repliques.py /chemin/du/dossier [clé de scène]
"""
import glob, json, os, re, sys
import numpy as np
from scipy.signal import resample
from piper import PiperVoice, SynthesisConfig
import generer_sons as G
D = os.path.join(G.D, "voix")
J, P, S = ("upmc", 0), ("upmc", 1), ("siwis", None)
# personnage : (voix, hauteur — moins de 1 pour plus grave —, débit, grain, effet)
ROLES = {
    "Ama": (J, .93, .90, 1.0, ""), "Commandante Ama": (J, 1.02, .92, 1.0, ""), "Toma, chasseur": (P, 1.0, 1.0, 1.1, ""), "Guetteur": (P, 1.18, 1.16, 1.8, ""),
    "Nalo, pêcheuse": (S, .97, .95, 1.0, ""), "Karo, marchande": (J, 1.1, .98, 1.0, ""), "Chef des bandits": (P, .87, .96, 2.2, ""), "Seigneur de la Cendre": (P, .9, .88, 1.2, "salle"),
    "Capitaine Aude": (S, .92, 1.04, 1.5, ""), "Soldat de la Cendre": (P, 1.1, .88, 1.0, ""), "Ancien soldat de la Cendre": (P, 1.1, .96, 1.0, ""), "Frère Anselme": (P, 1.03, .92, 1.0, "salle"),
    "Lena": (S, 1.08, 1.06, 1.0, ""), "Amiral de la Cendre": (P, .9, .94, 1.4, ""), "Contremaître de la Cendre": (P, .81, 1.06, 2.4, ""), "Ingénieure Sol": (J, 1.06, 1.04, 1.0, ""),
    "Officier de la Cendre": (P, .86, .9, 1.2, ""), "Lieutenante Iris": (S, 1.1, 1.14, 1.6, "radio"), "Général Brun": (P, .82, .92, 1.4, ""), "Professeure Ilin": (J, .99, 1.0, 1.0, ""),
    "Garde de la Cendre": (P, 1.06, .95, 1.0, ""), "Savant de la Cendre": (P, 1.14, .96, 1.1, "salle"), "La voix de la tour": (S, .92, .78, 1.0, "machine"), "Agent Vega": (P, .96, 1.02, 1.1, "radio"),
    "Maréchal de la Cendre": (P, .85, .86, 1.2, "salle"),
}


def effet(s, e):
    if e == "salle": return G.salle(s, 1.4, .2)
    if e == "radio":  # casque de communication : bande étroite et souffle
        x = G.filtre(np.tanh(s / abs(s).max() * 1.3), 260, 4600); n = np.random.default_rng(1).standard_normal(len(x)); return x + G.filtre(n, 900, 3200) * .012 * abs(x).max()
    if e == "machine":  # haut-parleurs lointains, modulés
        x = np.arange(len(s)) / G.R; y = s * (.8 + .2 * np.sign(np.sin(2 * np.pi * 62 * x))); return G.salle(G.filtre(y, 180, 4200), 1.8, .28)
    return s


if __name__ == "__main__":
    voix = {}
    def charger(n):
        if n not in voix: voix[n] = PiperVoice.load(glob.glob(os.path.join(sys.argv[1], f"*{n}*", "*.onnx"))[0])
        return voix[n]
    scenes = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "cinematiques.json")))
    for cle, plans in scenes.items():
        if len(sys.argv) > 2 and cle != sys.argv[2]: continue
        for k, p in enumerate(plans):
            if not p["texte"]: continue
            (nom, qui), haut, debit, grain, ef = ROLES[p["qui"]]
            texte = re.sub(r"[«»]", "", p["texte"]).replace("…", "...")
            morceaux = []
            for bout in [b for b in re.split(r"(?<=\.\.\.) ", texte) if re.search(r"\w", b)]:  # une hésitation est un vrai silence
                a = list(charger(nom).synthesize(bout.strip(), SynthesisConfig(speaker_id=qui, length_scale=haut / debit, noise_scale=.7, noise_w_scale=.85)))
                s = np.concatenate([c.audio_float_array for c in a]); s = resample(s, int(len(s) * G.R / a[0].sample_rate / haut)); i = np.where(abs(s) > .02 * abs(s).max())[0]
                morceaux += [s[max(0, i[0] - 300):i[-1] + 2500] / abs(s).max(), np.zeros(int(G.R * .5))]
            s = np.concatenate(morceaux[:-1]); s = G.filtre(np.tanh(s * grain) if grain > 1 else s, 90)
            G.ecrire(f"scene_{cle}_{k}", effet(s, ef), .82, D)
            print(f"{cle}_{k} {len(s) / G.R:.1f} s  {p['qui']}", flush=True)
