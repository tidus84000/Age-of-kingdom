# Age of Kingdom

Jeu de stratégie en temps réel pour mobile : on part de l'âge de pierre, et on ira jusqu'à la conquête spatiale. Hors ligne, sans achat intégré, sans minuteur d'attente.

**État : prototype jouable de l'âge de pierre.** Une carte générée à chaque partie, six civilisations, un adversaire artificiel sur cinq niveaux.

## Jouer

Télécharge `age-of-kingdom.apk` dans la [version d'essai](https://github.com/tidus84000/Age-of-kingdom/releases/tag/essai) et ouvre-le sur un téléphone Android 64 bits.

| Geste | Effet |
|---|---|
| Glisser | Déplacer la carte |
| Pincer | Zoomer |
| Toucher une unité ou un bâtiment | Sélectionner |
| Toucher deux fois une unité | Sélectionner toutes celles du même type à l'écran |
| Appui long puis glisser | Encadrer un groupe |
| Toucher le sol ou un ennemi, armée sélectionnée | Avancer en combattant, ou attaquer |

Les villageois travaillent seuls : touche une ressource en haut de l'écran pour régler leurs priorités.

## Contribuer

Le jeu utilise [Godot 4.5](https://godotengine.org) et GDScript. Ouvre le dossier dans Godot, lance avec F5.

| Dossier | Contenu |
|---|---|
| `data/` | Civilisations, unités, bâtiments, âges. **Pas besoin de coder** pour les modifier. |
| `sim/` | Règles du jeu et bots, sans aucun affichage |
| `jeu/` | Affichage, gestes tactiles, interface |
| `outils/` | Scripts Python qui dessinent les images et fabriquent les sons |
| `tests/` | Vérifications et mesures d'équilibrage |

### Ajouter une civilisation

Copie un bloc de `data/civilisations.json`. Les `effets` sont des pourcentages, au format `cible.propriété` :

- cibles : `unite`, `militaire`, `batiment`, ou un nom précis (`villageois`, `tour`...)
- propriétés : `pv`, `attaque`, `vitesse`, `temps`, `cout`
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
godot -- captures                                   # essai tactile complet, avec images
```

## Feuille de route

1. Âge de pierre et passage à l'âge du bronze : **prototype actuel**
2. Unités et bâtiments du bronze, du fer et du Moyen Âge
3. Campagne solo
4. De la Renaissance à l'âge numérique
5. Victoire par la course à l'espace, puis carte du système solaire
6. Parties entre amis ou en ligne (à l'étude)

## Crédits

Polices Lilita One et Nunito, sous licence SIL Open Font (voir `assets/polices/`). Images et sons générés par les scripts de `outils/`.

`outils/debug.keystore` est une clé de test publique : elle permet de mettre à jour la version d'essai sans la désinstaller. Une vraie publication utilisera une clé privée, jamais déposée ici.
