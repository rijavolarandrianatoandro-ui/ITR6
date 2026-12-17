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


## Demande la création d'un projectile (joueur, bot ou tourelle).
static func projectile(actor: Player, origin: Vector2, direction: Vector2, damage: float,
		proj_speed: float, proj_range: float) -> void:
	if actor.world != null and actor.world.has_method("request_projectile"):
		actor.world.call("request_projectile", origin, direction, damage, proj_speed,
			proj_range, actor.is_bot, actor)


## Pose un objet devant le personnage (tourelle ou mur de l'Ingénieur).
## Le mur tombe juste devant, la tourelle un peu plus loin : les deux restent lisibles.
static func deploy(actor: Player, kind: int, facing: Vector2) -> void:
	if actor.world == null or not actor.world.has_method("spawn_deployable"):
		return
	var reach: float = Player.BODY_RADIUS + 26.0
	if kind == PlayerAbility.Kind.WALL:
		reach = Player.BODY_RADIUS + 6.0
	actor.world.call("spawn_deployable", kind, actor,
		actor.global_position + facing.normalized() * reach, facing)


## Secousse d'écran : réservée au joueur local (un bot ne fait rien trembler).
static func shake(actor: Player, strength: float) -> void:
	if actor == null or actor.is_bot or not actor.is_local_authority():
		return
	if actor.world != null and actor.world.has_method("shake"):
		actor.world.call("shake", strength)
