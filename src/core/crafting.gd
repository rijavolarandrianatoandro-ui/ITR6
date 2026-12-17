class_name Crafting
extends RefCounted

## Recettes de craft et statistiques des armes du prototype.

enum Item { SPEAR, BOW, SHIELD }
enum Weapon { FISTS, SPEAR, BOW }

const ITEM_NAMES: Dictionary = {
	Item.SPEAR: "Lance en bois",
	Item.BOW: "Arc primitif",
	Item.SHIELD: "Bouclier d'écorce",
}

const ITEM_DESCRIPTIONS: Dictionary = {
	Item.SPEAR: "Mêlée rapide, allonge supérieure.",
	Item.BOW: "Tire des flèches (projectiles).",
	Item.SHIELD: "Bouclier visuel et +40 PV max.",
}

## Coût de base (avant réduction Ingénieur).
const RECIPES: Dictionary = {
	Item.SPEAR: {"wood": 20, "stone": 0},
	Item.BOW: {"wood": 30, "stone": 10},
	Item.SHIELD: {"wood": 15, "stone": 30},
}

## Statistiques d'arme. melee = true -> coup au corps-à-corps, sinon projectile.
const WEAPON_STATS: Dictionary = {
	Weapon.FISTS: {
		"melee": true, "damage": 0.0, "cooldown": 0.5, "range": 46.0,
		"projectile_speed": 0.0, "color": Color(0.9, 0.9, 0.9),
	},
	Weapon.SPEAR: {
		"melee": true, "damage": 14.0, "cooldown": 0.28, "range": 66.0,
		"projectile_speed": 0.0, "color": Color(0.65, 0.45, 0.2),
	},
	Weapon.BOW: {
		"melee": false, "damage": 24.0, "cooldown": 0.65, "range": 520.0,
		"projectile_speed": 620.0, "color": Color(0.9, 0.75, 0.35),
	},
}

const SHIELD_BONUS_HP: float = 40.0

static func item_name(item: int) -> String:
	return String(ITEM_NAMES.get(item, "?")) 

static func item_description(item: int) -> String:
	return String(ITEM_DESCRIPTIONS.get(item, ""))

static func weapon_stats(weapon: int) -> Dictionary:
	return WEAPON_STATS.get(weapon, WEAPON_STATS[Weapon.FISTS]) as Dictionary

## Coût d'une recette pour un clan donné (l'Ingénieur paie 30% moins cher).
static func cost(item: int, clan: int) -> Dictionary:
	var base: Dictionary = RECIPES.get(item, {"wood": 0, "stone": 0})
	var mult: float = ClanData.stat(clan, "craft_mult", 1.0)
	var wood: int = int(floor(float(base.get("wood", 0)) * mult))
	var stone: int = int(floor(float(base.get("stone", 0)) * mult))
	if int(base.get("wood", 0)) > 0:
		wood = maxi(wood, 1)
	if int(base.get("stone", 0)) > 0:
		stone = maxi(stone, 1)
	return {"wood": wood, "stone": stone}

static func cost_text(item: int, clan: int) -> String:
	var c: Dictionary = cost(item, clan)
	return "%d bois + %d pierre" % [int(c["wood"]), int(c["stone"])]

static func can_afford(item: int, clan: int, wood: int, stone: int) -> bool:
	var c: Dictionary = cost(item, clan)
	return wood >= int(c["wood"]) and stone >= int(c["stone"])

## Convertit une recette craftée en arme équipée (le bouclier n'est pas une arme).
static func weapon_for_item(item: int) -> int:
	match item:
		Item.SPEAR:
			return Weapon.SPEAR
		Item.BOW:
			return Weapon.BOW
		_:
			return Weapon.FISTS

static func weapon_name(weapon: int) -> String:
	match weapon:
		Weapon.SPEAR:
			return "Lance en bois"
		Weapon.BOW:
			return "Arc primitif"
		_:
			return "Poings"
