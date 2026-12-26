class_name SuperAbility
extends RefCounted

## Super pouvoir du bouton 4 : plus puissant que la capacité de l'avatar, il
## demande le niveau requis (PlayerProgress.SUPER_LEVEL) et un long temps de
## recharge. Une variante spectaculaire par clan, sans nouvelle mécanique.

const COOLDOWN: float = 45.0
const SHOCK_RADIUS: float = 7.5
const SHOCK_DAMAGE: float = 46.0
const BURST_SHOTS: int = 8
const BURST_SPEED: float = 9.0
const BURST_REACH: float = 26.0
const BURST_DAMAGE: float = 30.0
const FORTRESS_TURRETS: int = 3


static func label(clan: int) -> String:
	match clan:
		ClanData.Clan.SCOUT:
			return "OURAGAN"
		ClanData.Clan.ENGINEER:
			return "FORTERESSE"
		_:
			return "NIV.4 • CHAPA + FIREBALL"


static func description(clan: int) -> String:
	match clan:
		ClanData.Clan.SCOUT:
			return "Salve circulaire de flèches"
		ClanData.Clan.ENGINEER:
			return "Tourelles et rempart d'un coup"
		_:
			return "Ondée de choc autour du héros"


## Déclenche l'effet du super pouvoir ; renvoie faux si l'état ne le permet pas.
static func cast(actor: Prototype3DActor) -> bool:
	if actor == null or actor.world == null or not actor.alive:
		return false
	if actor.animation_controller != null:
		actor.animation_controller.play_action(&"spin", 1.7)
	actor.cast_spinning_fireball()
	match actor.clan:
		ClanData.Clan.SCOUT:
			_burst(actor)
		ClanData.Clan.ENGINEER:
			_fortress(actor)
		ClanData.Clan.WARRIOR:
			_warrior_chapa(actor)
		_:
			_shockwave(actor)
	actor.world.add_camera_shake(0.9)
	actor.world.effects.popup(actor.global_position, label(actor.clan), Color(1.0, 0.85, 0.4))
	Sfx.play(Sfx.Sound.HIT_FLESH, 0.0)
	return true


## Guerrier : ondée de choc qui blesse tout ce qui l'entoure, puis fureur.
static func _shockwave(actor: Prototype3DActor) -> void:
	actor.world.effects.pulse(actor.global_position, Color(1.0, 0.55, 0.2), SHOCK_RADIUS)
	_damage_around(actor, SHOCK_RADIUS, SHOCK_DAMAGE)
	actor.fury_left = maxf(actor.fury_left, PlayerAbility.FURY_TIME)
	for index: int in 8:
		var spread: float = (float(index) - 3.5) * 0.055
		var direction: Vector3 = actor.aim.rotated(Vector3.UP, spread).normalized()
		actor.world.fire_projectile(actor, direction, BURST_DAMAGE, BURST_SPEED, BURST_REACH)


## Guerrier : Chapa Giratoria suivie de poings et boule de feu.
static func _warrior_chapa(actor: Prototype3DActor) -> void:
	actor.world.effects.pulse(actor.global_position, Color(1.0, 0.28, 0.06), SHOCK_RADIUS)
	actor.fury_left = maxf(actor.fury_left, PlayerAbility.FURY_TIME)
	for index: int in 3:
		var angle: float = TAU * float(index) / 3.0
		var direction: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		actor.world.fire_projectile(actor, direction, BURST_DAMAGE, BURST_SPEED, BURST_REACH)
	_damage_around(actor, SHOCK_RADIUS, SHOCK_DAMAGE)


## Éclaireur : salve de flèches dans toutes les directions.
static func _burst(actor: Prototype3DActor) -> void:
	actor.world.effects.pulse(actor.global_position, Color(0.6, 0.95, 1.0), 5.0)
	for index: int in BURST_SHOTS:
		var angle: float = TAU * float(index) / float(BURST_SHOTS)
		var direction: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		actor.world.fire_projectile(actor, direction, BURST_DAMAGE, BURST_SPEED, BURST_REACH)


## Ingénieur : trois tourelles en triangle et un rempart protecteur.
static func _fortress(actor: Prototype3DActor) -> void:
	actor.world.effects.pulse(actor.global_position, Color(0.7, 0.8, 1.0), 6.0)
	for index: int in FORTRESS_TURRETS:
		var angle: float = TAU * float(index) / float(FORTRESS_TURRETS)
		actor.aim = Vector3(cos(angle), 0.0, sin(angle))
		actor.world.spawn_deployable(actor, PlayerAbility.Kind.TURRET)
	actor.world.spawn_deployable(actor, PlayerAbility.Kind.WALL)


## Blesse tous les adversaires dans un rayon autour du héros.
static func _damage_around(actor: Prototype3DActor, radius: float, damage: float) -> void:
	for node: Node in actor.get_tree().get_nodes_in_group("prototype_damageable"):
		var target: Prototype3DActor = node as Prototype3DActor
		if target == null or target == actor or target.is_bot == actor.is_bot or not target.alive:
			continue
		var offset: Vector3 = target.global_position - actor.global_position
		offset.y = 0.0
		if offset.length() <= radius:
			target.take_damage(damage, actor)
