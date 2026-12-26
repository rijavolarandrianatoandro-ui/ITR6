class_name PlayerAbility
extends RefCounted

## Table des capacités d'avatar du jeu 3D : le bouton « attaque 1 » du HUD tactile
## déclenche la capacité principale de l'avatar choisi (fureur / ruée / tourelle),
## et « ability_alt » sa variante secondaire (le mur de l'Ingénieur).
## Responsabilité unique : décrire ce que fait une capacité et à quelle cadence.
## Un nouvel avatar n'ajoute qu'une ligne dans main_for() et dans COOLDOWNS.

enum Kind { FURY, DASH, TURRET, WALL }

## Temps de recharge par capacité (s).
const COOLDOWNS: Dictionary = {
	Kind.FURY: 20.0,
	Kind.DASH: 4.0,
	Kind.TURRET: 22.0,
	Kind.WALL: 8.0,
}

## Durées d'effet (s) : FUREUR et DASH sont des effets du héros, les autres la
## durée de vie de l'objet posé (gérée par Prototype3DDeployable).
const FURY_TIME: float = 6.0
const DASH_TIME: float = 0.2
const FURY_MELEE: float = 1.6
const FURY_SPEED: float = 1.2
const DASH_SPEED: float = 24.0


## Capacité principale de l'avatar : une par clan, pour que l'identité soit immédiate.
static func main_for(avatar: int) -> int:
	match avatar:
		ClanData.Clan.SCOUT:
			return Kind.DASH
		ClanData.Clan.ENGINEER:
			return Kind.TURRET
		_:
			return Kind.FURY


## Capacité secondaire de l'avatar (-1 = aucune).
static func alt_for(avatar: int) -> int:
	return Kind.WALL if avatar == ClanData.Clan.ENGINEER else -1


static func label(kind: int) -> String:
	match kind:
		Kind.FURY:
			return "FUREUR"
		Kind.DASH:
			return "RUÉE"
		Kind.TURRET:
			return "TOURELLE"
		Kind.WALL:
			return "MUR"
		_:
			return "—"


## Description courte affichée sous le bouton de capacité du HUD.
static func description(kind: int) -> String:
	match kind:
		Kind.FURY:
			return "Dégâts et vitesse accrus"
		Kind.DASH:
			return "Bond rapide en avant"
		Kind.TURRET:
			return "Pose une tourelle alliée"
		Kind.WALL:
			return "Pose un mur défensif"
		_:
			return ""
