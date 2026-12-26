class_name Prototype3DCombat
extends RefCounted

## Règles de combat partagées par joueurs et bots de la démo 3D.
## Responsabilité unique : attaques mêlée/projectile, récolte, craft.

const HARVEST_RANGE: float = 2.5
const MELEE_RANGE: float = 2.6
const FIRE_DELAY: float = 0.55

var _actor: Prototype3DActor = null


func _init(actor: Prototype3DActor) -> void:
	_actor = actor


func tick(delta: float) -> void:
	_actor.cooldown = maxf(_actor.cooldown - delta, 0.0)


func attack() -> void:
	if not _actor.alive or _actor.cooldown > 0.0:
		return
	var stats: Dictionary = Crafting.weapon_stats(_actor.weapon)
	_actor.cooldown = float(stats["cooldown"])
	if bool(stats["melee"]):
		_melee(float(stats["range"]) * _actor.range_mult / 32.0 + 0.6,
			_actor.attack_power + float(stats["damage"]))
		Sfx.play(Sfx.Sound.HIT_FLESH, -6.0)
	else:
		var speed: float = float(stats["projectile_speed"]) / 80.0
		var reach: float = float(stats["range"]) * _actor.range_mult / 32.0
		_actor.world.fire_projectile(_actor, _actor.aim, float(stats["damage"]) + _actor.attack_power * 0.35,
			speed, reach)
		Sfx.play(Sfx.Sound.SHOOT_ARROW)


func _melee(reach: float, damage: float) -> void:
	for node in _actor.get_tree().get_nodes_in_group("prototype_damageable"):
		if node == _actor or not node is Node3D:
			continue
		var other: Node3D = node
		if other is Prototype3DActor:
			var target: Prototype3DActor = other
			if target != _actor and target.alive \
					and (not _actor.world.is_bot_vs_bot() or not _actor.world.bots_allied(_actor, target)) \
					and (_actor.world.is_bot_vs_bot() or target.is_bot != _actor.is_bot):
				var offset: Vector3 = target.global_position - _actor.global_position
				offset.y = 0.0
				if offset.length() <= reach and _actor.aim.dot(offset.normalized()) > 0.2:
					target.take_damage(damage * (PlayerAbility.FURY_MELEE
						if _actor.fury_left > 0.0 else 1.0), _actor)
		elif other is Prototype3DResource and _actor.is_bot \
				and _actor.world.is_bot_vs_bot() and (other as Prototype3DResource).hp > 0.0:
			(other as Prototype3DResource).take_damage(damage, _actor)


func harvest() -> void:
	if _actor.cooldown > 0.0 or _actor.world == null:
		return
	var resource: Prototype3DResource = _actor.world.nearest_resource(
		_actor.global_position, HARVEST_RANGE)
	if resource == null:
		return
	_actor.cooldown = 0.35
	resource.take_damage(_actor.harvest_power, _actor)
	if not _actor.is_bot:
		_actor.gain_xp(PlayerProgress.XP_HARVEST_HIT)


## Action contextuelle du bouton « A » : le héros fait ce que la situation permet,
## par ordre de priorité. Un seul point d'entrée à enrichir (ramassage, montage,
## confirmation de dialogue...) au fur et à mesure des besoins.
func do_action() -> bool:
	var resource: Prototype3DResource = _actor.world.nearest_resource(
		_actor.global_position, HARVEST_RANGE)
	if resource != null:
		harvest()
		return true
	return false


func craft(item: int) -> bool:
	var price: Dictionary = Crafting.cost(item, _actor.clan)
	var wood_cost: int = int(price["wood"])
	var stone_cost: int = int(price["stone"])
	if _actor.wood < wood_cost or _actor.stone < stone_cost or not _actor.alive:
		return false
	_actor.wood -= wood_cost
	_actor.stone -= stone_cost
	if item == Crafting.Item.SHIELD:
		_actor.hp_max += Crafting.SHIELD_BONUS_HP
		_actor.hp = minf(_actor.hp + Crafting.SHIELD_BONUS_HP, _actor.hp_max)
	else:
		_actor.weapon = Crafting.weapon_for_item(item)
	_actor.changed.emit()
	return true


func cast_ability(slot: int = 0) -> bool:
	var kind: int = PlayerAbility.main_for(_actor.clan) if slot == 0 \
		else PlayerAbility.alt_for(_actor.clan)
	if kind < 0 or not _actor.alive:
		return false
	# Pas de limite de temps côté joueur : seule l'énergie contraint l'usage.
	# Les bots gardent un cooldown interne pour éviter le spam.
	if _actor.is_bot:
		if slot == 0 and _actor.ability_cooldown > 0.0:
			return false
		if slot == 1 and _actor.ability_alt_cooldown > 0.0:
			return false
		var cooldown_time: float = float(PlayerAbility.COOLDOWNS[kind])
		if slot == 0:
			_actor.ability_cooldown = cooldown_time
		else:
			_actor.ability_alt_cooldown = cooldown_time
	match kind:
		PlayerAbility.Kind.FURY:
			_actor.fury_left = PlayerAbility.FURY_TIME
			_actor.world.effects.popup(_actor.global_position, "FUREUR", Color(1.0, 0.55, 0.25))
		PlayerAbility.Kind.DASH:
			_actor.start_dash(_actor.aim, PlayerAbility.DASH_TIME)
			_actor.world.effects.pulse(_actor.global_position, Color(0.7, 1.0, 0.6), 2.4)
		_:
			_actor.world.spawn_deployable(_actor, kind)
	Sfx.play(Sfx.Sound.HIT_FLESH, -4.0)
	_actor.world.add_camera_shake(0.35)
	_actor.changed.emit()
	return true


func award_loot(wood_amount: int, stone_amount: int) -> void:
	_actor.wood += wood_amount
	_actor.stone += stone_amount
	_actor.changed.emit()
