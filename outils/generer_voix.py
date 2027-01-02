#!/usr/bin/env python3
"""Répliques et leçons, dites par les mêmes voix que les films (voir films/voix.py), sans effet qui les déforme.

pip install sherpa-onnx numpy scipy ; $VOIX : dossier du modèle Supertonic 3, $ECOUTE : Whisper, pour garder la meilleure prise.
    python3 outils/generer_voix.py [villageois|guerriers|lecons [clé...]]
"""
import os, re, sys
import numpy as np
from scipy.signal import resample_poly
import generer_sons as G
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "films"))
import voix as V
D = os.path.join(G.D, "voix")
VILLAGEOIS = {
    "choisi": ["Oui chef ? Enfin... chef, c'est vite dit.", "J'étais en pause, moi !", "Présent ! Fatigué, mais présent.", "Vous avez sonné ?", "Si c'est pour la vaisselle, je dors."],
    "ordre": ["Bon, bon... j'y vais.", "Aïe, mes genoux vont porter plainte.", "C'est loin ? Ça a l'air loin.", "On me paie en baies, et ça se voit.", "Un pied devant l'autre, c'est tout un métier."],
    "nourriture": ["Une pour le dépôt, une pour moi.", "Miam ! Euh... je veux dire : oui chef."],
    "bois": ["Encore un arbre qui ne m'avait rien fait.", "Désolé, mon vieux. C'est lui qui commande."],
    "pierre": ["Des cailloux. Toujours des cailloux.", "Super. Le plus lourd, c'est pour qui ?"],
    "metal": ["Ça va encore rouiller sur ma tunique.", "Encore du métal ? Mon dos est ravi."],
    "or": ["Ça brille ! C'est à moi ? Non ? Dommage.", "Il y en avait dix. Bon, disons neuf."],
    "energie": ["Ça sent bizarre. Je vais goûter.", "Qui a renversé tout ça ?"],
    "batir": ["Le plan ? Quel plan ?", "Un marteau, deux pouces, que du bonheur.", "Ça tiendra. Probablement."],
    "fini": ["Et voilà ! Surtout, ne vous appuyez pas dessus.", "Fini ! Il me reste trois morceaux, c'est normal ?", "Admirez ! De loin, c'est mieux."],
    "agace": ["Arrêtez de me tapoter, je ne suis pas un tambour !", "Encore une fois, et je fonde un syndicat.", "Vous n'avez pas un mammouth à embêter ?", "Je vais le dire au chef ! Ah... c'est vous.", "Si je ferme les yeux, il va peut-être partir."],
}
GUERRIERS = {
    "melee": (.90, ["Prêt à cogner !", "On y va quand ?"], ["Rentrez-leur dedans !", "Au contact !", "Pas de quartier !"]),
    "lance": (.96, ["En ligne !", "La pointe est affûtée."], ["Tenez bon, et avancez !", "Piquez droit devant !", "Pas un pas en arrière !"]),
    "tir": (1.06, ["Je vois tout, d'ici.", "Cible en vue."], ["À mon signal... Tirez !", "Dans le mille !", "Visez bien !"]),
    "monte": (.94, ["Allez, tout le monde en selle !", "Ma monture s'impatiente."], ["Au galop !", "Chargez !", "Écrasez-les !"]),
    "blinde": (.86, ["Moteur chaud, mon capitaine.", "Blindage paré."], ["En avant, toute !", "On leur roule dessus !", "Feu à volonté !"]),
    "soin": (1.12, ["Qui a encore oublié son bouclier ?", "Montrez-moi où ça fait mal."], ["Respirez, tout va bien. Presque.", "Un pansement, et on y retourne.", "Je vous rejoins ! Ne mourez pas trop vite."]),
    "siege": (.82, ["Attention les oreilles.", "Ce mur m'énerve."], ["Faites tomber les murs !", "Chargez, pointez... Feu !", "Ça va secouer !"]),
}

HOMMES, FEMMES, SOLDATS, AMA = (7, 9), (3, 1), (6, 8), 4


def dire(nom, texte, voix, vitesse, vol, essais=5):
    print(nom, end=" ", flush=True); s, r = V.meilleure([texte], voix, vitesse, essais); G.ecrire(nom, G.filtre(resample_poly(s, G.R, r), 70), vol, D)


if __name__ == "__main__":
    quoi = sys.argv[1:] or ["lecons", "villageois", "guerriers"]
    if "lecons" in quoi:
        # Leçons du didacticiel, dites par Ama ; les noms sont ceux du premier âge
        noms = {"hutte": "Hutte", "camp": "Camp de guerre", "lance": "lancier", "foyer": "foyer", "mur": "palissade", "porte": "porte", "tir": "Arbalétrier", "mine": "Puits de mine", "pont": "Pont d'acier", "piege": "Fosse cachée", "obstacle": "Barbelés"}
        source = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "jeu", "didacticiel.gd")).read()
        for ch, cle, texte in re.findall(r'\[(\d), "(\w+)", "[^"]*", "([^"]*)"\]', source):
            if [q for q in quoi if q != "lecons"] and cle not in quoi: continue
            if ch == "6": texte = texte.replace("{lance}", "Hallebardier")
            for k, n in noms.items(): texte = texte.replace("{" + k + "}", n)
            dire(f"lecon_{cle}", texte.replace("x1", "fois un").replace("x5", "fois cinq").replace("+1", "plus un").replace("+ et −", "plus et moins"), AMA, 1.0, .8, 4)
    if "villageois" in quoi:
        for theme, lignes in VILLAGEOIS.items():
            for i, l in enumerate(lignes):
                dire(f"h_{theme}_{i}", l, HOMMES[i % 2], 1.02, .75); dire(f"f_{theme}_{i}", l, FEMMES[i % 2], 1.02, .75)
    if "guerriers" in quoi:
        for n, (ligne, (k, choisi, attaque)) in enumerate(GUERRIERS.items()):
            v = 0 if ligne == "soin" else SOLDATS[n % 2]
            for i, l in enumerate(choisi): dire(f"{ligne}_choisi_{i}", l, v, 1.05, .8)
            for i, l in enumerate(attaque): dire(f"{ligne}_attaque_{i}", l, v, 1.12, .9)
