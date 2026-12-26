class_name Climat
extends RefCounted
## Heure et météo. Tout se déduit du numéro du tour et de la graine de la carte, en nombres entiers :
## rien à synchroniser en réseau, rien à tirer au sort en cours de partie.

const JOUR := 4800  # tours, soit huit minutes
const DEBUT := 500  # on commence au matin
const SOIR := 3000
const NUIT := 3400
const AUBE := 4500
const BLOC := 900  # une météo dure au moins 90 secondes
const BEAU := 0
const NUAGEUX := 1
const PLUIE := 2
const ORAGE := 3
const BROUILLARD := 4
const NEIGE := 5
const NOMS := ["Beau temps", "Nuageux", "Pluie", "Orage", "Brouillard", "Neige"]
const EFFETS := ["", "", "les champs donnent 20 % de plus", "on voit moins loin, les bateaux ralentissent", "on voit nettement moins loin", "on marche moins vite, les champs donnent moins"]

static func heure(tour: int) -> int:
	return (tour + DEBUT) % JOUR

static func obscurite(tour: int) -> int:
	## 0 en plein jour, 100 en pleine nuit.
	var h := heure(tour)
	if h < SOIR:
		return 0
	if h < NUIT:
		return (h - SOIR) * 100 / (NUIT - SOIR)
	return 100 if h < AUBE else (JOUR - h) * 100 / (JOUR - AUBE)

static func hiver(graine: int) -> bool:
	return graine / 3 % 4 == 0

static func temps(tour: int, graine: int) -> int:
	var b := tour / BLOC
	if b < 2:
		return BEAU
	var x := (graine * 7919 + b * 104729 + 12345) & 0x7fffffff
	for i in 3:
		x = (x * 1103515245 + 12345) & 0x7fffffff
	var d := (x >> 12) % 100
	if d < 44:
		return BEAU
	if d < 62:
		return NUAGEUX
	if d < 90:
		return NEIGE if hiver(graine) else (PLUIE if d < 80 else ORAGE)
	return BROUILLARD

static func vue(tour: int, graine: int) -> int:
	## Part de la vision qui reste, en pour cent.
	return (75 if obscurite(tour) >= 50 else 100) * [100, 100, 100, 80, 65, 100][temps(tour, graine)] / 100
