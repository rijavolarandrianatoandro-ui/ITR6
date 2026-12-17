class_name Layers
extends RefCounted

## Couches de collision et noms de groupes partagés par tout le prototype.
##
## bits : 1 = joueurs, 2 = ressources destructibles, 4 = bots, 8 = projectiles,
## 16 = murs posés par l'Ingénieur.

const PLAYER: int = 1
const RESOURCE: int = 2
const BOT: int = 4
const PROJECTILE: int = 8
const WALL: int = 16

const GROUP_DAMAGEABLE: StringName = &"damageable"
const GROUP_PLAYER: StringName = &"player"
const GROUP_BOT: StringName = &"bot"
const GROUP_RESOURCE: StringName = &"resource"
const GROUP_PROJECTILE: StringName = &"projectile"

## Biomes de la carte (voir WorldMap).
enum Biome { WATER, SAND, GRASS, ROCK }

const BIOME_NAMES: Dictionary = {
	Biome.WATER: "Eau",
	Biome.SAND: "Sable",
	Biome.GRASS: "Herbe",
	Biome.ROCK: "Roche",
}

## Couleurs de chaque biome (style grille / Polytopia).
const BIOME_COLORS: Dictionary = {
	Biome.WATER: Color(0.16, 0.36, 0.62),
	Biome.SAND: Color(0.85, 0.78, 0.5),
	Biome.GRASS: Color(0.32, 0.58, 0.28),
	Biome.ROCK: Color(0.42, 0.42, 0.46),
}

## Multiplicateur de vitesse du joueur selon le biome (l'eau ralentit).
const BIOME_SPEED: Dictionary = {
	Biome.WATER: 0.45,
	Biome.SAND: 0.95,
	Biome.GRASS: 1.0,
	Biome.ROCK: 0.7,
}

static func biome_color(biome: int) -> Color:
	return BIOME_COLORS.get(biome, Color.MAGENTA)

static func biome_speed(biome: int) -> float:
	return float(BIOME_SPEED.get(biome, 1.0))

static func biome_name(biome: int) -> String:
	return String(BIOME_NAMES.get(biome, "?"))
