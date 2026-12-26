class_name RTSMapCatalog
extends RefCounted

## Catalogues et paramètres partagés des dix archétypes de carte RTS.

const COUNT: int = 11
const AUTO_MAP: int = -1
const MADAGASCAR_MAP: int = 10
const DEFINITIONS: Array[Dictionary] = [
	{"name": "Île viking", "wood": 1.8, "stone": 0.55, "food": 0.9, "fish": 0.2, "gold": 0.5, "water": 0.55, "trees": 1.35, "rocks": 0.65, "mist": 0.05, "terrain": 0},
	{"name": "Désert", "wood": 0.42, "stone": 1.65, "food": 0.7, "fish": 0.0, "gold": 0.85, "water": 0.08, "trees": 0.5, "rocks": 1.5, "mist": 0.0, "terrain": 1},
	{"name": "Îles jumelles", "wood": 0.95, "stone": 0.85, "food": 1.0, "fish": 1.35, "gold": 0.7, "water": 0.75, "trees": 0.9, "rocks": 0.8, "mist": 0.05, "terrain": 2},
	{"name": "Montagne", "wood": 0.55, "stone": 1.8, "food": 0.45, "fish": 0.1, "gold": 0.75, "water": 0.25, "trees": 0.6, "rocks": 1.7, "mist": 0.12, "terrain": 3},
	{"name": "Marais", "wood": 0.6, "stone": 0.65, "food": 1.1, "fish": 1.8, "gold": 0.45, "water": 0.72, "trees": 0.65, "rocks": 0.55, "mist": 0.35, "terrain": 4},
	{"name": "Forêt sombre", "wood": 2.5, "stone": 0.42, "food": 0.8, "fish": 0.2, "gold": 0.45, "water": 0.35, "trees": 2.0, "rocks": 0.5, "mist": 0.85, "terrain": 5},
	{"name": "Volcan", "wood": 0.5, "stone": 1.15, "food": 0.45, "fish": 0.0, "gold": 2.4, "water": 0.15, "trees": 0.55, "rocks": 1.15, "mist": 0.2, "terrain": 6},
	{"name": "Toundra de glace", "wood": 0.38, "stone": 1.35, "food": 0.65, "fish": 1.25, "gold": 0.55, "water": 0.45, "trees": 0.4, "rocks": 1.3, "mist": 0.18, "terrain": 7},
	{"name": "Île donjon", "wood": 0.8, "stone": 0.9, "food": 0.8, "fish": 0.4, "gold": 0.8, "water": 0.42, "trees": 0.75, "rocks": 0.9, "mist": 0.15, "terrain": 8},
	{"name": "Exploration", "wood": 1.0, "stone": 1.0, "food": 1.0, "fish": 1.0, "gold": 0.9, "water": 0.5, "trees": 0.95, "rocks": 0.95, "mist": 0.1, "terrain": 9},
	{"name": "Madagascar", "wood": 1.2, "stone": 0.9, "food": 1.1, "fish": 0.8, "gold": 0.7, "water": 0.45, "trees": 1.4, "rocks": 1.0, "mist": 0.08, "terrain": 10},
]


static func definition(map_id: int) -> Dictionary:
	return DEFINITIONS[clampi(map_id, 0, COUNT - 1)].duplicate(true)


static func map_name(map_id: int) -> String:
	return str(DEFINITIONS[clampi(map_id, 0, COUNT - 1)]["name"])


static func resolve_selection(selection: int, rng: RandomNumberGenerator) -> int:
	if selection == AUTO_MAP:
		return rng.randi_range(0, COUNT - 1)
	return clampi(selection, 0, COUNT - 1)
