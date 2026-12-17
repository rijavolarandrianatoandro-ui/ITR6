class_name PlayerWorld
extends RefCounted

## Passerelles entre un personnage et la scène World (effets, tirs, terrain).
## Responsabilité unique : appeler le monde si il est présent (null en test).


## Ralentissement du biome sous le personnage (1.0 = terrain normal).
static func speed_factor(actor: Player) -> float:
	if actor.world != null and actor.world.has_method("speed_multiplier_at"):
		return float(actor.world.call("speed_multiplier_at", actor.global_position))
	return 1.0


## Cercle d'impact qui s'agrandit (atterrissage, coup porté, mort d'un bot).
static func pulse(actor: Player, world_position: Vector2, color: Color, radius: float) -> void:
	if actor.world != null and actor.world.has_method("spawn_pulse"):
		actor.world.call("spawn_pulse", world_position, color, radius)


## Texte flottant au-dessus du personnage (butin, dégâts).
static func popup(actor: Player, text: String, color: Color) -> void:
	if actor.world != null and actor.world.has_method("spawn_floating_text"):
		actor.world.call("spawn_floating_text", actor.global_position + Vector2(0.0, -30.0), text, color)


## Demande la création d'un projectile (joueur ou bot).
static func projectile(actor: Player, origin: Vector2, direction: Vector2, damage: float,
		proj_speed: float, proj_range: float) -> void:
	if actor.world != null and actor.world.has_method("request_projectile"):
		actor.world.call("request_projectile", origin, direction, damage, proj_speed,
			proj_range, actor.is_bot, actor)
