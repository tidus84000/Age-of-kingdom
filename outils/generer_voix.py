#!/usr/bin/env python3
"""Répliques, dites par une voix de synthèse libre puis transformées.

pip install piper-tts numpy scipy ; modèle « vits-piper-fr_FR-upmc-medium » (projet sherpa-onnx) :
    python3 outils/generer_voix.py /chemin/vers/vits-piper-fr_FR-upmc-medium
"""
import os, sys
import numpy as np
from scipy.signal import resample
from piper import PiperVoice, SynthesisConfig
import generer_sons as G
D = os.path.join(G.D, "voix")
VILLAGEOIS = {
    "choisi": ["Oui chef ? Enfin... chef, c'est vite dit.", "J'étais en pause, moi !", "Présent ! Fatigué, mais présent.", "Vous avez sonné ?", "Si c'est pour la vaisselle, je dors."],
    "ordre": ["Bon, bon... j'y vais.", "Mes genoux vont porter plainte.", "C'est loin ? Ça a l'air loin.", "On me paie en baies, et ça se voit.", "Un pied devant l'autre, c'est tout un métier."],
    "nourriture": ["Une pour le dépôt, une pour moi.", "Miam ! Euh... je veux dire : oui chef."],
    "bois": ["Encore un arbre qui ne m'avait rien fait.", "Désolé, mon vieux. C'est lui qui commande."],
    "pierre": ["Des cailloux. Toujours des cailloux.", "Super. Le plus lourd, c'est pour qui ?"],
    "metal": ["Ça va encore rouiller sur ma tunique.", "Du métal ! Mon dos est ravi."],
    "or": ["Ça brille ! C'est à moi ? Non ? Dommage.", "J'en ai compté douze. Disons onze."],
    "energie": ["Ça sent bizarre. Je vais goûter.", "Qui a renversé tout ça ?"],
    "batir": ["Le plan ? Quel plan ?", "Un marteau, deux pouces, que du bonheur.", "Ça tiendra. Probablement."],
    "fini": ["Et voilà ! Surtout, ne vous appuyez pas dessus.", "Fini ! Il me reste trois morceaux, c'est normal ?", "Admirez ! De loin, c'est mieux."],
    "agace": ["Arrêtez de me tapoter, je ne suis pas un tambour !", "Encore une fois, et je fonde un syndicat.", "Vous n'avez pas un mammouth à embêter ?", "Je vais le dire au chef ! Ah... c'est vous.", "Si je ferme les yeux, il va peut-être partir."],
}
GUERRIERS = {
    "melee": (.90, ["Prêt à cogner !", "On y va quand ?"], ["Rentrez-leur dedans !", "Au contact !", "Pas de quartier !"]),
    "lance": (.96, ["En ligne !", "La pointe est affûtée."], ["Tenez bon, et avancez !", "Piquez droit devant !", "Pas un pas en arrière !"]),
    "tir": (1.06, ["Je vois tout, d'ici.", "Cible en vue."], ["À mon signal... Tirez !", "Dans le mille !", "Visez bien !"]),
    "monte": (.94, ["En selle !", "Ma monture s'impatiente."], ["Au galop !", "Chargez !", "Écrasez-les !"]),
    "blinde": (.86, ["Moteur chaud, mon capitaine.", "Blindage paré."], ["En avant, toute !", "On leur roule dessus !", "Feu à volonté !"]),
    "soin": (1.12, ["Qui a encore oublié son bouclier ?", "Montrez-moi où ça fait mal."], ["Respirez, tout va bien. Presque.", "Un pansement, et on y retourne.", "Je vous rejoins ! Ne mourez pas trop vite."]),
    "siege": (.82, ["Attention les oreilles.", "Ce mur m'agace."], ["Faites tomber les murs !", "Chargez, pointez... Feu !", "Ça va secouer !"]),
}

if __name__ == "__main__":
    seulement = sys.argv[2] if len(sys.argv) > 2 else ""
    m = sys.argv[1]; n = [f for f in os.listdir(m) if f.endswith(".onnx")][0]
    tts = PiperVoice.load(os.path.join(m, n))
    def dire(texte, voix, hauteur, debit=1.0):
        """hauteur < 1 : voix plus grave (on ralentit la lecture et on accélère la diction d'autant)"""
        a = list(tts.synthesize(texte, SynthesisConfig(speaker_id=voix, length_scale=hauteur / debit, noise_scale=.75, noise_w_scale=.9))); s = np.concatenate([c.audio_float_array for c in a]); s = resample(s, int(len(s) * G.R / a[0].sample_rate / hauteur))
        i = np.where(abs(s) > .02 * abs(s).max())[0]; return s[max(0, i[0] - 300):i[-1] + 2500]
    def gros(s, k): return np.tanh(s / abs(s).max() * k)
    for theme, lignes in ({} if seulement == "recits" else VILLAGEOIS).items():
        for i, l in enumerate(lignes):
            G.ecrire(f"h_{theme}_{i}", G.filtre(gros(dire(l, 1, .93, 1.02), 1.6), 110), .75, D)
            G.ecrire(f"f_{theme}_{i}", G.filtre(gros(dire(l, 0, 1.10, 1.02), 1.4), 140), .72, D)
    for ligne, (k, choisi, attaque) in ({} if seulement == "recits" else GUERRIERS).items():
        for i, l in enumerate(choisi): G.ecrire(f"{ligne}_choisi_{i}", G.salle(gros(dire(l, 1, k, 1.08), 2.6), .5, .15), .78, D)
        for i, l in enumerate(attaque): G.ecrire(f"{ligne}_attaque_{i}", G.salle(gros(dire(l, 1, k * 1.05, 1.18), 4.0), .9, .25), .85, D)
    # Clameur : toute la troupe crie en même temps
    rng = np.random.default_rng(5)
    for v, cri in enumerate(() if seulement == "recits" else ("À l'attaque !", "Pour la victoire !", "Haaaaaa !")):
        s = np.zeros(int(G.R * 3))
        for _ in range(14):
            c = gros(dire(cri, int(rng.integers(0, 2)), rng.uniform(.78, 1.12), rng.uniform(.85, 1.1)), 3.5) * rng.uniform(.4, 1); o = int(rng.uniform(0, .28) * G.R); c = c[:len(s) - o]; s[o:o + len(c)] += c
        G.ecrire(f"clameur_{v}", G.salle(s, 1.6, .4, 3000), .9, D)
    # Récits de la campagne, dits par la doyenne et le conteur à tour de rôle
    import json
    c = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "campagne.json")))
    for i, m in enumerate(c["missions"]):
        G.ecrire(f"recit_{m['cle']}", G.salle(G.filtre(dire(m["recit"], i % 2, .95 if i % 2 else .97, .96), 80), 1.2, .14), .8, D)
    # Leçons du didacticiel, dites par Ama ; les noms sont ceux du premier âge
    import re
    noms = {"hutte": "Hutte", "camp": "Camp de guerre", "lance": "lancier", "foyer": "foyer", "mur": "palissade", "porte": "porte"}
    source = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jeu", "didacticiel.gd")).read()
    for cle, texte in re.findall(r'\[\d, "(\w+)", "[^"]*", "([^"]*)"\]', source):
        for k, n in noms.items(): texte = texte.replace("{" + k + "}", n)
        texte = texte.replace("x1", "fois un").replace("+ et −", "plus et moins")
        G.ecrire(f"lecon_{cle}", G.filtre(dire(texte, 0, .98, 1.02), 90), .8, D)
    print(len(os.listdir(D)), "répliques")
