class_name PlayerStats
extends RefCounted

## Application du bloc de statistiques du clan choisi au menu.
## Responsabilité unique : traduire un clan en valeurs sur le personnage.


## Écrit vitesse, mêlée, récolte, portée et coût de craft sur le personnage.
static func apply(actor: Player, clan_id: int) -> void:
	actor.clan = clan_id
	var block: Dictionary = ClanData.stats(clan_id)
	actor.speed = float(block["speed"])
	actor.melee_damage = float(block["melee"])
	actor.harvest_power = float(block["harvest"])
	actor.range_mult = float(block["range_mult"])
	actor.craft_mult = float(block["craft_mult"])
	actor.health.apply_stats(float(block["max_hp"]))
	if actor.is_inside_tree():
		actor.visuals.refresh_body()
		actor.hud_refresh()
