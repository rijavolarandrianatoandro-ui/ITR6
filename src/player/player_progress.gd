class_name PlayerProgress
extends RefCounted

## Progression du héros : expérience, niveau, et déblocage du super pouvoir
## (bouton 4 du HUD tactile). L'expérience vient de la récolte et des éliminations.

const MAX_LEVEL: int = 12
const XP_PER_LEVEL: int = 60
const XP_GROWTH: int = 20
const XP_HARVEST_HIT: int = 2
const XP_RESOURCE_DOWN: int = 8
const XP_ELIMINATION: int = 30
## Niveau à atteindre pour débloquer le super pouvoir.
const SUPER_LEVEL: int = 4
## Bonus d'énergie max par niveau (ajouté à la base du clan).
const ENERGY_PER_LEVEL: int = 8

var level: int = 1
var xp: int = 0


## Expérience nécessaire pour passer au niveau suivant.
func xp_needed() -> int:
	return XP_PER_LEVEL + (level - 1) * XP_GROWTH


## Ajoute de l'expérience ; renvoie vrai si le héros vient de monter de niveau.
func add_xp(amount: int) -> bool:
	if level >= MAX_LEVEL or amount <= 0:
		return false
	xp += amount
	var levelled: bool = false
	while level < MAX_LEVEL and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		levelled = true
	return levelled


## Part de la jauge remplie vers le niveau suivant (0..1).
func ratio() -> float:
	return clampf(float(xp) / float(xp_needed()), 0.0, 1.0)


func super_unlocked() -> bool:
	return level >= SUPER_LEVEL


func summary() -> String:
	if level >= MAX_LEVEL:
		return "NIV. %d  MAX" % level
	return "NIV. %d  %d/%d XP" % [level, xp, xp_needed()]
