# Everflame Kingdom

Jeu de stratégie en temps réel pour mobile : on part de l'âge de pierre, et on ira jusqu'à la conquête spatiale. Hors ligne, sans achat intégré, sans minuteur d'attente.

**État : version d'essai 0.33.** Quinze âges (les cinq derniers s'ouvrent en finissant la campagne), six civilisations avec chacune ses deux unités uniques, un didacticiel, une campagne de trente missions, huit mondes à conquérir dans le système solaire, et des parties à plusieurs sur le même Wi-Fi.

Les sauvegardes de la 0.3 ne se rechargent pas depuis la 0.4.

## Jouer

Télécharge `everflame-kingdom.apk` dans la [version d'essai](https://github.com/tidus84000/everflame-kingdom/releases/tag/essai) et ouvre-le sur un téléphone Android 64 bits.

| Geste | Effet |
|---|---|
| Glisser, pincer | Déplacer la carte, zoomer |
| Toucher un compteur de ressource, en haut | Y envoyer un villageois, pris sur la ressource la plus fournie |
| Appui long sur ce compteur | Régler toutes les priorités |
| Toucher des guerriers l'un après l'autre | Les ajouter à la sélection (ou les retirer) |
| Toucher deux fois une unité | Choisir toutes celles du même type à l'écran |
| Bouton cadre, ou appui long puis glisser | Encadrer un groupe |
| Toucher le sol | Aller jusqu'au bout, puis reprendre son activité |
| Construire > mur, puis tracer du doigt | Dresser un rempart ; une porte se pose dessus |
| Bouton du cor | Mettre les villageois à l'abri, puis les renvoyer au travail |
| Boutons 1, 2, 3 | Rappeler un groupe (appui long pour le mémoriser) |

**Gagner :** détruire tous les foyers adverses, ou construire la fusée à l'âge spatial et la protéger 90 secondes.

**Remparts et siège :** un mur arrête l'ennemi tant qu'il n'a pas ouvert de brèche. Les béliers et l'artillerie sont faits pour ça ; les hommes d'armes sont faits contre les béliers.

**Mer :** sur les cartes « Grand lac » et « Baies », un port posé contre la rive forme des bateaux de pêche, des navires de guerre et des bombardiers. Sur la carte « Îles », seul un transport mène chez l'adversaire : choisis des troupes puis « Embarquer », choisis le bateau puis « Débarquer » et touche la rive.

**Ciel :** l'aérodrome forme des montgolfières (éclaireurs), puis des chasseurs et des bombardiers. Seuls les tireurs, les tours, les navires et les chasseurs touchent un appareil en vol.

**Améliorations :** touche un bâtiment, les siennes s'affichent aussitôt, avec leur prix et leur durée. Plus le bonus est fort, plus la recherche est longue ; elle n'empêche pas de former des unités. L'université porte sur toute l'armée et sur les récoltes.

**Ce qui arrive à chaque âge :**

| Âge | Nouveautés |
|---|---|
| Pierre | Foyer, hutte, dépôt, champ, camp ; lanciers et frondeurs ; nourriture, bois, pierre |
| Bronze | Métal ; tour, palissade, porte, ponton ; guerriers à la hache, pêche et chalands |
| Fer | Atelier, marché ; cavaliers, béliers, galères |
| Médiéval | Or ; château, église ; trébuchets, prêtres, unité unique |
| Renaissance | Université ; chirurgiens, champion, galiotes |
| Industriel | Énergie ; champ de ballons ; montgolfières et dirigeables |
| Guerres mondiales | Chasseurs, chars |
| Atomique et numérique | Les unités se modernisent, dernières améliorations |
| Spatial | La fusée |

**Champions :** le château forme aussi une créature ou une machine de légende, différente pour chaque peuple. Elle coûte très cher et il n'en existe qu'une à la fois.

**Faune :** lapins, biches, cerfs, sangliers et bisons, oies et castors au bord de l'eau. Un villageois suffit pour les petites proies, et il les dépèce aussitôt. Sangliers, bisons et mammouths se défendent.

**Consignes :** choisis des troupes, puis « Consignes » : patrouiller, protéger un villageois ou un bâtiment, garder une zone, tenir la position.

**Formation :** touche deux fois un bâtiment pour choisir tous ceux du même type. Les unités demandées se répartissent entre eux, par 1, 5 ou 10.

**Église :** les prêtres soignent les tiens et convertissent les unités adverses.

**Système solaire et course galactique :** l'accueil n'en dit rien, une seule carte mystère attend. Le système solaire se révèle quand les trente missions de la campagne sont gagnées, la galaxie quand quatre mondes sont conquis. Dans le système solaire, chaque monde a sa règle et donne un avantage permanent pour les suivants.

**Course galactique :** chaque empire part d'un monde et doit évoluer plus vite que les autres pour porter ses flottes plus loin. Cinq âges se suivent : colonies orbitales, terraformation, fusion, vaisseaux-mondes, voyage interstellaire. Chacun apporte un vaisseau et un pouvoir (ravitailler, terraformer, bouclier, frappe orbitale, saut). On gagne en tenant 75 % des mondes ou en protégeant la Porte galactique. Face à un rival, on laisse la flotte se battre ou on descend commander au sol. Durée au choix : environ 5, 10 ou 20 minutes, sans compter les batailles au sol.

**Voyage entre les mondes :** ce qui distingue la galaxie du système solaire (`sim/voyage.gd`, textes dans `data/voyage.json`). La route se trace du doigt : des courants mobiles vont deux fois plus vite dans leur sens, les nébuleuses cachent, les astéroïdes ralentissent mais nourrissent, le trou noir lance la flotte et la broie. À bord, on étudie, on s'entraîne ou on répare. En chemin, huit rencontres demandent un choix. Des peuples anciens se gagnent par l'échange, une énigme ou un service, jamais par la force. Des soleils meurent, et l'on peut évacuer leurs mondes. Cinq pages perdues et un peuple ami permettent d'allumer le Phare : la troisième victoire, sans bataille. Essais : `godot --headless -s tests/galaxie.gd -- voyages`.

**Entre amis :** de 2 à 6 joueurs sur le même Wi-Fi ou le même partage de connexion, sans serveur ni compte. La pause vaut pour tous, et se met seule si quelqu'un change d'appli ou perd le Wi-Fi ; après deux minutes, l'hôte choisit d'attendre encore ou de mettre un bot. L'hôte sauvegarde la partie (`reseau.sav`, à part du solo) et la rouvre avec ses amis : chacun retrouve son camp, même en cours de route.

**Styles des ordinateurs :** équilibré, agressif, bâtisseur ou savant, au choix ou tirés au sort pour chaque rival (`STYLES` dans `sim/bot.gd`).

**Didacticiel :** 60 leçons en huit chapitres, avec un repère sur ce qu'il faut toucher (`jeu/didacticiel.gd`). Cinq pour les bases, puis trois pour les commandes avancées d'avant la fusée, chacun sur sa carte : mieux commander (âge médiéval), terrain et pièges (âge industriel), aller plus loin (âge numérique). Voix : `outils/generer_voix.py lecons [clé...]`.

**Passagers :** le transport (10, montures et engins compris) par la mer ; par les airs et seulement à pied, la montgolfière (3), l'hélicoptère (5) et l'avion de transport (10, parachutés). `_embarquer` dans `sim/simulation.gd`.

**Économie :** chaque époque a sa ressource clé (`vedette` dans `data/ressources.json`) : métal au bronze et au fer, or au médiéval et à la Renaissance, énergie ensuite. Elle domine le prix des guerriers et de l'évolution, et le compteur doré suit, lui, ce que le joueur dépense et met en attente (`utile`). Un guerrier coûte trois ressources au plus. Un enclos rapporte environ le tiers d'un villageois. Paniers, serpettes, couteaux de silex et fumoir (dépôt) accélèrent baies et viande.

**Brouillard et alerte :** `Simulation.connu` retient, joueur par joueur, les cases sorties du brouillard. Personne, bot compris, n'envoie de lui-même un villageois vers un gisement inconnu ; les bots envoient un éclaireur. Quand l'ennemi approche, les villageois du joueur réparent leurs défenses, s'abritent ou s'enfuient (`sim/alerte.gd`), puis reprennent leur travail.

**Nom et progression :** l'identifiant Android (`io.github.tidus84000.everflamekingdom`, depuis la 0.23) et la clé de signature ne doivent plus changer : c'est ce qui permet à une mise à jour de garder les parties et la campagne. Pour passer d'une version plus ancienne à la 0.23, sauvegarder sa progression dans un fichier depuis l'ancienne application (Réglages, « Ma progression »), installer la nouvelle, y restaurer le fichier, puis seulement désinstaller l'ancienne.

**Après la fusée :** la dernière mission de la campagne prépare un décollage (réservoirs, fusée, équipage, compte à rebours), suivi du film `outils/films/fin.py`. Elle ouvre partout cinq âges de plus : Colonies orbitales, Terraformation, Fusion, Vaisseaux-mondes et Voyage interstellaire. En partie libre, la fusée n'est alors plus la fin mais le passage vers ces âges, et c'est la Porte galactique qui fait gagner ; un réglage permet de garder la fusée comme victoire. Images : `outils/rendu/espace.py`.

**Récoltes :** `sim/economie.gd` réunit les façons d'obtenir pierre, métal, or et pétrole sans aller-retour. Mine (bronze, 5 villageois à l'abri, 4 au plus), derrick (industriel, 3 au plus) et plateforme en mer (guerres mondiales, 2 au plus, demande un port) se posent sur un gisement et le vident ; détruits, le reste demeure dans le sol. La fonderie (fer, 2 au plus) change bois et pierre en métal. Charrettes et navires marchands relient seuls les deux marchés ou ports les plus éloignés, alliés compris. S'y ajoutent les épaves des machines (dès l'âge industriel), les débris des engins de bois (à terre pour les villageois, en mer pour les bateaux de pêche), les trésors à ramasser, les gisements riches au centre, et les améliorations Droit de butin (marché), Brouettes et Wagonnets (dépôt), Prospection (université), et dans la mine elle-même Étais, Galeries profondes, Tri du minerai et Foreuse automatique. Images : `outils/rendu/economie.py`.

**Repères :** un écusson au-dessus de chaque bâtiment dit à quoi il sert (`outils/rendu/reperes.py`) : vert pour la vie du peuple, ambre pour les récoltes, rouge pour l'armée, gris-bleu pour la défense, violet pour l'espace ; l'anneau porte la couleur du joueur. Réglable (aucun, les miens, tous).

**Améliorations :** `noms` dans `data/technologies.json` change leur nom selon l'âge, et `{melee}`, `{tour}`… dans `texte` prennent le nom de l'unité (`pluriel`) ou du bâtiment (`pluriels`) de l'époque.

**Campagne :** trente missions racontent une seule histoire, de l'étoile tombée la nuit du premier feu à la fusée qui la ramène. Dans `data/campagne.json`, `recit` est la page du « Carnet du ciel » lue avant la mission, `heritage` ce qu'elle apporte à la fusée, `decor` ce qu'on voit sur la carte, `vip` la personne à protéger, `nuages` les brouillards radioactifs, et les objectifs `copier` et `extraire` s'ajoutent aux autres.

**Pionniers :** huit unités propres aux âges d'après la fusée (`sim/espace.gd`, dessins dans `outils/rendu/pionniers.py`). Le foreur passe sous les murs, le porte-bouclier arrête les tirs lointains, le marcheur des glaces gèle l'eau, l'araignée paralyse les machines, le sauteur bondit, le mirage crée des leurres, le tisseur attire l'ennemi ou le convertit, le passeur ouvre deux portes reliées. Neuf anciennes unités leur laissent la place (`retire` dans `data/unites.json`) : on garde celles que l'on a, mais on n'en forme plus. `stade` dit à quelle étape d'une colonie une unité s'ouvre.

**Rovers :** à partir des colonies orbitales. Ils ramassent seuls ce qui se creuse, emmènent trois guerriers à pied et passent l'eau peu profonde, plus claire, jusqu'à deux cases des rives (`gues` dans `sim/simulation.gd`).

**Matière noire :** le carburant des fusées, qui ne se gagne qu'après le décollage et ne se dépense que dans les menus (`jeu/conquete.gd`). Chaque monde du système solaire a son prix, rend 20, 30 ou 45 selon les étoiles, et cache un gisement gardé par des veilleurs neutres (`sim/matiere.gd`). Le carburant revient après une défaite, l'extraction non. Un monde déjà conquis se rejoue gratuitement : on n'est jamais bloqué. La course galactique demande quatre mondes conquis et 160 à 280 de matière noire, moitié moins quand les huit sont pris.

**Colonies :** sur les mondes du système solaire, chacun repart de cinq colons et d'un foyer. Les stades (`colonie` dans `data/ages.json`) rouvrent peu à peu ce que l'âge sait déjà bâtir.

**Impulsion IEM et silo :** le centre de données pirate un bâtiment ou lance une impulsion (`_impulsion`) sur un endroit de la carte : ce qui est électronique (`electronique`) est paralysé, les tourelles tombent en panne. Les deux pouvoirs partagent la même recharge ; le pare-feu adverse écourte la panne de 60 % (`duree_panne`). Le silo garde jusqu'à trois missiles chargés d'avance.

**Peuples :** chacun a sa règle propre et son départ (`sim/peuples.gd`), son style d'adversaire (`Bot.PEUPLES`), son architecture (`outils/rendu/peuples.py`, images `type_age_peuple`), ses thèmes et son cor (`outils/generer_musique.py peuples`), sa langue (`data/voix.json`, `outils/generer_voix_peuples.py`) et un dirigeant de fiction (`outils/rendu/chefs.py`, répliques dans `data/civilisations.json`). L'Europe garde les dessins, les musiques et les voix d'origine. Avant de toucher à une règle : `simuler.gd -- duels 10`, chaque peuple doit rester entre 40 et 60 % de victoires.

**Rover :** véhicule civil (`_rover`), formé à l'atelier dès les Colonies orbitales, ou dès le comptoir d'une colonie (`STADE_ROVER`). Il ramasse seul pierre, métal, or et énergie, en commençant par ce qui manque. Six au plus.

**Château :** chaque civilisation y forme deux unités uniques et un champion, et y étudie deux savoirs que les autres n'ont pas (champ `civ` dans `data/technologies.json`). Les talents se règlent dans `data/unites.json` : `aura` soigne, `releve` ressuscite une fois, `rebonds`, `zone`, `etourdit`, `furtif`.

**Progression :** `jeu/coffre.gd` range campagne, mondes, parties et réglages dans un fichier `.efk` vérifié, et les restaure.

**Pièges :** deux lignes à tracer au doigt (`sim/pieges.gd`), modernisées d'elles-mêmes à chaque époque. Le piège caché : fosse (fer), puis mine (guerres mondiales), que seuls une tour, un ballon ou un drone proches repèrent. L'obstacle : chevaux de frise (médiéval), barbelés (industriel), hérissons antichars (guerres mondiales). Son propre camp passe partout. Images : `outils/rendu/pieges.py`.

**Aviation :** faible contre les troupes au sol, elle a des munitions comptées et rentre se réarmer (`_rearmer`). Dès les guerres mondiales, fantassins, antichars et blindés tirent aussi vers le ciel.

**Ponts :** une ligne de travées d'une rive à l'autre, entre deux îles où l'on a posé le pied (`sim/ponts.gd`). Troncs (3 cases, à pied), bois (6), pierre (10), acier (16), suspendu (24), lumière (35). Les deux premiers arrêtent les navires, comme le pont-levis baissé (médiéval) que seul son constructeur manœuvre. Tout le monde traverse ; une travée abattue emporte ceux qui sont dessus. Images : `outils/rendu/ponts.py`. Les bots reconnaissent l'autre rive en bateau, bâtissent, et coupent les ponts adverses quand ils sont les plus faibles.

**Faune :** 25 espèces, choisies selon l'époque et les civilisations présentes (`sim/faune.gd`). Quand les âges passent, les anciennes s'en vont hors de vue et d'autres arrivent. Loups, ours et tigres chassent le gibier et, si « Faune : sauvage », les villageois isolés. L'enclos (bronze) donne de la viande sans villageois.

**Ciel :** huit minutes par journée ; la nuit, on voit un quart moins loin. Pluie, orage, brouillard ou neige selon la carte, avec de petits effets (`sim/climat.gd`, dessin dans `jeu/meteo.gd`). Réglable avant la partie ; absent du didacticiel et des autres planètes.

**Campagne :** trente missions en cinq actes, chacune avec une mécanique à apprendre (`apprend`), trois étoiles par mission (gagner, objectif bonus, temps). La difficulté (normale par défaut) et le peuple se choisissent et se retiennent mission par mission.

## Contribuer

Le jeu utilise [Godot 4.6](https://godotengine.org) et GDScript. Ouvre le dossier dans Godot, lance avec F5.

| Dossier | Contenu |
|---|---|
| `data/` | Civilisations, unités, bâtiments, âges, améliorations, mondes, missions de la campagne. **Pas besoin de coder** pour les modifier. |
| `sim/` | Règles du jeu et bots, sans aucun affichage |
| `jeu/` | Affichage, gestes tactiles, interface |
| `assets/films/`, `data/films.json` | Un film par acte de la campagne, et ses sous-titres. Fabriqués par `outils/films/` |
| `outils/` | Scripts Python : modèles 3D rendus avec Blender (`outils/rendu/`), bruitages, musiques et répliques |
| `tests/` | Vérifications et mesures d'équilibrage |

### Ajouter une civilisation

Copie un bloc de `data/civilisations.json`. Les `effets` sont des pourcentages, au format `cible.propriété` :

- cibles : `unite`, `militaire`, `batiment`, ou un nom précis (`villageois`, `tour`...)
- propriétés : `pv`, `attaque`, `vitesse`, `temps`, `cout` (l'armure se règle dans `data/unites.json`)
- cas à part : `recolte`, `recolte.bois`, `construction`, `hutte.population` (nombre de places)

On s'appuie sur la géographie, l'histoire et les techniques, avec une touche de fiction. Pas de clichés sur les habitants.

### Ajouter une mission

Tout est dans `data/campagne.json` : camps de départ, `objectifs` (`nombre`, `stock`, `tuer`, `survivre`, `detruire`, `vaincre`, `atteindre`, `allie`, `fusee`, `convertir`, `tech`, `tenir`), `vagues` d'assaut et `textes`. Le moteur est `sim/mission.gd`.

### Ajouter une amélioration ou un monde

`data/technologies.json` et `data/planetes.json` utilisent les mêmes `effets` que les civilisations.

### Règles de la simulation

En réseau, chaque téléphone calcule la partie de son côté à partir des mêmes ordres (`jeu/reseau.gd`). Le moindre écart de calcul désaccorde les joueurs. Donc, dans `sim/` :

- uniquement des nombres entiers ;
- le hasard passe toujours par `rng` ;
- joueurs et bots n'agissent que par `commander()`.

### Tester

```
godot --headless --import
godot --headless -s tests/simuler.gd                # vérifications
godot --headless -s tests/simuler.gd -- duels 12    # équilibrage des civilisations
godot --headless -s tests/simuler.gd -- niveaux 24  # progression des bots
godot --headless -s tests/simuler.gd -- styles 12   # équilibre des caractères (équilibré, agressif, bâtisseur, savant)
godot --headless -s tests/simuler.gd -- tardif      # missile, dôme, piratage, centrale, robots
godot --headless -s tests/simuler.gd -- campagne 4 1 # un bot joue les missions
godot --headless -s tests/simuler.gd -- voir 1 104 3 3 3 3 3 3  # suivre une partie à six
godot --headless -s tests/galaxie.gd -- 6            # course galactique : durées et niveaux
godot -- captures                                   # essai tactile complet, avec images
```

Pour la partie en réseau, deux jeux sur la même machine :

```
godot --headless -- reseau hote & godot --headless -- reseau invite
```

### Refaire les bruits de combat

Ils sont calculés à partir des vibrations du métal, du bois et de la pierre, sans aucun enregistrement :

```
python3 outils/generer_combat.py
```

### Refaire les images

```
pip install bpy openexr numpy pillow cairocffi
cd outils/rendu
python3 batiments.py ; python3 unites.py ; python3 unites.py outils ; python3 marine.py ; python3 nature.py
python3 nature.py mondes ; python3 ciel.py ; python3 elites.py ; python3 champions.py ; python3 faune.py ; python3 vaisseaux.py
python3 assembler.py
```

Compte trois bonnes heures en tout. Pour une seule image : `python3 batiments.py foyer 3`.

Les musiques se refont avec `python3 outils/generer_musique.py`.

## Feuille de route

1. Les dix âges et la course à l'espace : fait
2. Campagne solo, remparts, marine : fait
3. Système solaire, aviation, îles, améliorations, parties en Wi-Fi local : fait
4. Course galactique : **version actuelle**
5. Parties en ligne (à l'étude)

## Licence

Code, images et sons : [GNU GPL version 3](LICENSE) ou ultérieure. Tu peux utiliser, modifier et partager le jeu, à condition de garder la même licence et de publier tes sources.

Exceptions et crédits :

- Modèles, textures, musiques et bruitages : créés pour ce projet par les scripts de `outils/`, sans élément repris d'un autre jeu.
- Clameurs de bataille : voix de synthèse Piper entraînées sur les corpus UPMC « Pierre » et « Jessica », sous licence [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.fr), puis transformées.
- Films, répliques et leçons, en français, anglais, russe, hindi et japonais : voix Supertonic 3 (Supertone, licence OpenRAIL-M), par sherpa-onnx, sans transformation.
- Répliques en chinois : voix Kokoro multi-langues v1.1 (licence Apache 2.0), par sherpa-onnx.
- Films (`outils/films/`) : corps MakeHuman (CC0) générés avec MPFB, mouvements de la base CMU Motion Capture (mocap.cs.cmu.edu).
- Polices Cinzel et Nunito : licence SIL Open Font (voir `assets/polices/`).
- Moteur : [Godot](https://godotengine.org), licence MIT.

`outils/debug.keystore` est une clé de test publique : elle permet de mettre à jour la version d'essai sans la désinstaller. Une vraie publication utilisera une clé privée, jamais déposée ici.
