class_name ClanData
extends RefCounted

## Définition des 3 clans de héros du prototype.
## Chaque clan modifie la couleur ET les statistiques de base du joueur.

enum Clan { WARRIOR, SCOUT, ENGINEER }

const NAMES: Dictionary = {
	Clan.WARRIOR: "Guerrier",
	Clan.SCOUT: "Éclaireur",
	Clan.ENGINEER: "Ingénieur",
}

const DESCRIPTIONS: Dictionary = {
	Clan.WARRIOR: "Gros PV et dégâts de mêlée élevés.\nEncaisse et frappe fort.",
	Clan.SCOUT: "Rapide, grande portée de tir.\nIdéal pour harceler.",
	Clan.ENGINEER: "Récolte très vite et craft moins cher.\nLe meilleur bricoleur.",
}

## Couleur principale du corps du héros.
const BODY_COLORS: Dictionary = {
	Clan.WARRIOR: Color(0.85, 0.25, 0.2),
	Clan.SCOUT: Color(0.25, 0.75, 0.35),
	Clan.ENGINEER: Color(0.3, 0.55, 0.95),
}

## Couleur secondaire (visière / arme).
const ACCENT_COLORS: Dictionary = {
	Clan.WARRIOR: Color(1.0, 0.85, 0.35),
	Clan.SCOUT: Color(0.95, 0.95, 0.45),
	Clan.ENGINEER: Color(0.85, 0.9, 1.0),
}

## Vision : le facteur appliqué au zoom de la caméra (plus petit = voit plus large).
const VISION_FACTOR: Dictionary = {
	Clan.WARRIOR: 1.0,
	Clan.SCOUT: 0.82,
	Clan.ENGINEER: 1.0,
}

## Statistiques de base par clan.
## max_hp       : points de vie de départ
## speed        : vitesse de déplacement (px/s)
## melee        : dégâts de mêlée de base
## harvest      : puissance de récolte par coup
## range_mult   : multiplicateur de portée (armes à distance)
## craft_mult   : multiplicateur du coût des crafts (0.7 = -30%)
## max_energy   : énergie maximale (actions/attaques magiques, distincte des PV)
## energy_regen : énergie regagnée par seconde après le délai de recharge
const STATS: Dictionary = {
	Clan.WARRIOR: {
		"max_hp": 160.0,
		"speed": 190.0,
		"melee": 26.0,
		"harvest": 22.0,
		"range_mult": 1.0,
		"craft_mult": 1.0,
		"max_energy": 100.0,
		"energy_regen": 22.0,
	},
	Clan.SCOUT: {
		"max_hp": 110.0,
		"speed": 260.0,
		"melee": 16.0,
		"harvest": 26.0,
		"range_mult": 1.45,
		"craft_mult": 1.0,
		"max_energy": 80.0,
		"energy_regen": 26.0,
	},
	Clan.ENGINEER: {
		"max_hp": 130.0,
		"speed": 205.0,
		"melee": 18.0,
		"harvest": 34.0,
		"range_mult": 1.15,
		"craft_mult": 0.7,
		"max_energy": 120.0,
		"energy_regen": 20.0,
	},
}

static func all_clans() -> Array[int]:
	return [Clan.WARRIOR, Clan.SCOUT, Clan.ENGINEER]

static func display_name(clan: int) -> String:
	return String(NAMES.get(clan, "Inconnu"))

static func description(clan: int) -> String:
	return String(DESCRIPTIONS.get(clan, ""))

static func body_color(clan: int) -> Color:
	return BODY_COLORS.get(clan, Color.WHITE)

static func accent_color(clan: int) -> Color:
	return ACCENT_COLORS.get(clan, Color.WHITE)

static func stats(clan: int) -> Dictionary:
	return (STATS.get(clan, STATS[Clan.WARRIOR]) as Dictionary).duplicate()

static func stat(clan: int, key: String, fallback: float = 0.0) -> float:
	var data: Dictionary = STATS.get(clan, STATS[Clan.WARRIOR])
	return float(data.get(key, fallback))

## Polygone distinct par clan (carré / triangle / hexagone) pour identifier le héros au premier coup d'oeil.
static func shape_points(clan: int, radius: float) -> PackedVector2Array:
	match clan:
		Clan.SCOUT:
			return PackedVector2Array([
				Vector2(0.0, -radius),
				Vector2(radius * 0.85, radius * 0.8),
				Vector2(-radius * 0.85, radius * 0.8),
			])
		Clan.ENGINEER:
			var hex: PackedVector2Array = PackedVector2Array()
			for i: int in range(6):
				var angle: float = TAU * float(i) / 6.0 - PI * 0.5
				hex.append(Vector2(cos(angle), sin(angle)) * radius)
			return hex
		_:
			return PackedVector2Array([
				Vector2(-radius, -radius),
				Vector2(radius, -radius),
				Vector2(radius, radius),
				Vector2(-radius, radius),
			])

## Résumé lisible des statistiques, utilisé dans le menu et le HUD.
static func summary(clan: int) -> String:
	var s: Dictionary = stats(clan)
	return "PV %d  |  Vitesse %d  |  Mêlée %d  |  Récolte %d  |  Portée x%.2f%s" % [
		int(s["max_hp"]), int(s["speed"]), int(s["melee"]), int(s["harvest"]),
		float(s["range_mult"]),
		"  |  Craft -30%" if float(s["craft_mult"]) < 1.0 else "",
	]
