class_name PlayerCombat
extends RefCounted

## Attaques (mêlée et distance) et récolte d'un personnage.
## Responsabilité unique : transformer une intention (tirer / agir) en coups.

const MELEE_HALF_ARC: float = 1.15
## Contre : le corps à corps fait très mal à bout portant, et perd de sa force
## avec la distance. Un joueur à l'arc doit donc garder ses distances.
const MELEE_POINT_BLANK: float = 1.55
const HARVEST_COOLDOWN: float = 0.35
const ACTION_RADIUS: float = 78.0

var attack_cooldown: float = 0.0
var harvest_cooldown: float = 0.0

var _player: Player = null


func _init(player: Player) -> void:
	_player = player


## Décompte des temps de recharge.
func tick(delta: float) -> void:
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	harvest_cooldown = maxf(harvest_cooldown - delta, 0.0)


func attack() -> void:
	if _player.state != Player.State.ALIVE or attack_cooldown > 0.0:
		return
	var stats: Dictionary = Crafting.weapon_stats(_player.inventory.weapon)
	attack_cooldown = float(stats["cooldown"])
	if bool(stats["melee"]):
		_melee(stats)
	else:
		_ranged(stats)


func _melee(stats: Dictionary) -> void:
	var reach: float = float(stats["range"]) * _player.range_mult + Player.BODY_RADIUS
	var damage: float = (_player.melee_damage * 0.6 + float(stats["damage"])) \
		* _player.ability.melee_multiplier()
	var touched: bool = false
	var hit_flesh: bool = false
	for target: Node in _player.get_tree().get_nodes_in_group(Layers.GROUP_DAMAGEABLE):
		if not _is_hostile(target):
			continue
		var node2d: Node2D = target as Node2D
		if node2d == null:
			continue
		var to_target: Vector2 = node2d.global_position - _player.global_position
		var distance: float = to_target.length()
		if distance > reach or distance < 0.01:
			continue
		if absf(_player.aim_dir.angle_to(to_target)) > MELEE_HALF_ARC:
			continue
		var point_blank: float = lerpf(MELEE_POINT_BLANK, 1.0, clampf(distance / reach, 0.0, 1.0))
		target.call("take_damage", damage * point_blank, _player)
		hit_flesh = hit_flesh or target is Player
		touched = true
	var color: Color = _player.visuals.accent_color() if touched else Color(0.8, 0.8, 0.8, 0.5)
	PlayerWorld.pulse(_player, _player.global_position + _player.aim_dir * reach * 0.5, color, reach * 0.5)
	if touched:
		PlayerWorld.shake(_player, 1.0)
	_player.visuals.recoil(0.6)
	if hit_flesh and not _player.is_bot:
		Sfx.play(Sfx.Sound.HIT_FLESH)


## Un joueur blesse les bots et les ressources, un bot blesse les joueurs.
func _is_hostile(target: Node) -> bool:
	if target == _player:
		return false
	if target is Player:
		return (target as Player).is_bot != _player.is_bot
	return target is InteractableResource


func _ranged(stats: Dictionary) -> void:
	var damage: float = float(stats["damage"]) + _player.melee_damage * 0.35
	var origin: Vector2 = _player.global_position + _player.aim_dir * (Player.BODY_RADIUS + 6.0)
	PlayerWorld.projectile(_player, origin, _player.aim_dir, damage,
		float(stats["projectile_speed"]), float(stats["range"]) * _player.range_mult)
	PlayerWorld.shake(_player, 0.55)
	_player.visuals.recoil(1.0)
	# La corde ne claque que pour le joueur local : six bots ne font pas un concert.
	if not _player.is_bot:
		Sfx.play(Sfx.Sound.SHOOT_ARROW)


## Bouton ACTION : sauter en parachute, ou récolter la ressource à portée.
func do_action() -> void:
	match _player.state:
		Player.State.IN_PLANE:
			_player.jump()
		Player.State.ALIVE:
			harvest_nearby()


## Récolte la ressource à portée. Renvoie vrai si une action a été consommée.
func harvest_nearby() -> bool:
	var resource: InteractableResource = nearby_resource()
	if resource == null:
		return false
	if harvest_cooldown > 0.0:
		return true
	harvest_cooldown = HARVEST_COOLDOWN
	resource.take_damage(_player.harvest_power, _player)
	return true


## Ressource destructible la plus proche (utilisée par le HUD pour l'aide contextuelle).
func nearby_resource() -> InteractableResource:
	if _player.world == null or not _player.world.has_method("find_nearest_resource"):
		return null
	return _player.world.call("find_nearest_resource", _player.global_position, ACTION_RADIUS) \
		as InteractableResource


## Bouton ANNULER : interrompt le déplacement en cours.
func cancel() -> void:
	if _player.state == Player.State.FALLING or _player.state == Player.State.ALIVE:
		_player.velocity = Vector2.ZERO
	_player.notify_canceled()
