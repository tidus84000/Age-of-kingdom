# Age of Kingdom

Jeu de stratégie en temps réel pour mobile : on part de l'âge de pierre, et on ira jusqu'à la conquête spatiale. Hors ligne, sans achat intégré, sans minuteur d'attente.

**État : version d'essai 0.2.** Dix âges jouables, six civilisations, jusqu'à cinq ennemis sur une carte géante, bots sur cinq niveaux.

## Jouer

Télécharge `age-of-kingdom.apk` dans la [version d'essai](https://github.com/tidus84000/Age-of-kingdom/releases/tag/essai) et ouvre-le sur un téléphone Android 64 bits.

| Geste | Effet |
|---|---|
| Glisser, pincer | Déplacer la carte, zoomer |
| Toucher un compteur de ressource, en haut | Y envoyer un villageois, pris sur la ressource la plus fournie |
| Appui long sur ce compteur | Régler toutes les priorités |
| Toucher des guerriers l'un après l'autre | Les ajouter à la sélection (ou les retirer) |
| Toucher deux fois une unité | Choisir toutes celles du même type à l'écran |
| Bouton cadre, ou appui long puis glisser | Encadrer un groupe |
| Toucher le sol | Aller jusqu'au bout, puis reprendre son activité |
| Bouton du cor | Mettre les villageois à l'abri, puis les renvoyer au travail |
| Boutons 1, 2, 3 | Rappeler un groupe (appui long pour le mémoriser) |

**Gagner :** détruire tous les foyers adverses, ou construire la fusée à l'âge spatial et la protéger 90 secondes.

## Contribuer

Le jeu utilise [Godot 4.5](https://godotengine.org) et GDScript. Ouvre le dossier dans Godot, lance avec F5.

| Dossier | Contenu |
|---|---|
| `data/` | Civilisations, unités, bâtiments, âges. **Pas besoin de coder** pour les modifier. |
| `sim/` | Règles du jeu et bots, sans aucun affichage |
| `jeu/` | Affichage, gestes tactiles, interface |
| `outils/` | Scripts Python : modèles 3D rendus avec Blender (`outils/rendu/`), bruitages et répliques |
| `tests/` | Vérifications et mesures d'équilibrage |

### Ajouter une civilisation

Copie un bloc de `data/civilisations.json`. Les `effets` sont des pourcentages, au format `cible.propriété` :

- cibles : `unite`, `militaire`, `batiment`, ou un nom précis (`villageois`, `tour`...)
- propriétés : `pv`, `attaque`, `vitesse`, `temps`, `cout` (l'armure se règle dans `data/unites.json`)
- cas à part : `recolte`, `recolte.bois`, `construction`, `hutte.population` (nombre de places)

On s'appuie sur la géographie, l'histoire et les techniques, avec une touche de fiction. Pas de clichés sur les habitants.

### Règles de la simulation

Un mode en ligne est envisagé. Pour qu'il reste possible, dans `sim/` :

- uniquement des nombres entiers ;
- le hasard passe toujours par `rng` ;
- joueurs et bots n'agissent que par `commander()`.

### Tester

```
godot --headless --import
godot --headless -s tests/simuler.gd                # vérifications
godot --headless -s tests/simuler.gd -- duels 12    # équilibrage des civilisations
godot --headless -s tests/simuler.gd -- niveaux 24  # progression des bots
godot --headless -s tests/simuler.gd -- voir 1 104 3 3 3 3 3 3  # suivre une partie à six
godot -- captures                                   # essai tactile complet, avec images
```

### Refaire les images

```
pip install bpy openexr numpy pillow cairocffi
cd outils/rendu
python3 batiments.py ; python3 unites.py ; python3 unites.py outils ; python3 nature.py
python3 assembler.py
```

Compte une bonne heure en tout. Pour une seule image : `python3 batiments.py foyer 3`.

## Feuille de route

1. Les dix âges et la course à l'espace : **version actuelle**
2. Campagne solo
3. Carte du système solaire
4. Parties entre amis ou en ligne (à l'étude)

## Licence

Code, images et sons : [GNU GPL version 3](LICENSE) ou ultérieure. Tu peux utiliser, modifier et partager le jeu, à condition de garder la même licence et de publier tes sources.

Exceptions et crédits :

- Répliques : voix de synthèse Piper entraînées sur les corpus UPMC « Pierre » et « Jessica », sous licence [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.fr), puis transformées.
- Polices Cinzel et Nunito : licence SIL Open Font (voir `assets/polices/`).
- Moteur : [Godot](https://godotengine.org), licence MIT.

`outils/debug.keystore` est une clé de test publique : elle permet de mettre à jour la version d'essai sans la désinstaller. Une vraie publication utilisera une clé privée, jamais déposée ici.
