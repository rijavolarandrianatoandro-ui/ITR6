class_name Bot
extends Player

## Bot IA : se déplace, récolte les ressources et attaque le joueur à vue.
## Hérite de Player (mêmes statistiques, mêmes formes géométriques) et remplace
## seulement les entrées clavier/souris par une IA simple ; le choix des cibles
## est délégué à BotTargeting.

const ATTACK_RANGE: float = 50.0
const HARVEST_RANGE: float = 56.0
const STOP_DISTANCE: float = 44.0
const DECISION_INTERVAL: float = 0.45
const CORPSE_DELAY: float = 0.7

var targeting: BotTargeting = null
var wander_dir: Vector2 = Vector2.RIGHT
var wander_timer: float = 0.0
var decision_timer: float = 0.0
var speed_scale: float = 1.0
var bot_ability: BotAbility = BotAbility.new()

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	super._init()
	targeting = BotTargeting.new()


## Prépare le bot : arme, vitesse légèrement variable et position de départ.
func configure(index: int, weapon_id: int, spawn_position: Vector2,
		bot_speed_scale: float = 1.0) -> void:
	player_label = "Bot %d" % index
	inventory.weapon = weapon_id
	speed_scale = bot_speed_scale
	position = spawn_position
	_rng.seed = index * 7919 + 13
	wander_dir = Vector2.from_angle(_rng.randf_range(0.0, TAU))
	aim_dir = wander_dir
	if is_node_ready():
		visuals.refresh_weapon()
		visuals.set_facing(wander_dir)


func _ready() -> void:
	super._ready()
	speed *= speed_scale
	visuals.refresh_weapon()
	died.connect(_on_died)


func _on_died() -> void:
	PlayerWorld.pulse(self, global_position, Color(0.9, 0.3, 0.3), 40.0)
	await get_tree().create_timer(CORPSE_DELAY).timeout
	queue_free()


# --- IA : remplace les entrées du joueur -----------------------------------

func control_dir() -> Vector2:
	var escape: Vector2 = _zone_escape()
	if escape != Vector2.ZERO:
		return escape
	_decide_targets()
	if targeting.has_player():
		var to_player: Vector2 = targeting.target_player.global_position - global_position
		return Vector2.ZERO if to_player.length() < STOP_DISTANCE else to_player.normalized()
	if targeting.has_resource():
		var to_resource: Vector2 = targeting.target_resource.global_position - global_position
		if to_resource.length() < STOP_DISTANCE:
			return Vector2.ZERO
		return to_resource.normalized()
	return _wander()


## Hors de la zone : le bot abandonne sa cible et fonce vers le centre.
func _zone_escape() -> Vector2:
	var zone: WorldZone = (world.get("zone") as WorldZone) if world != null else null
	if zone == null or zone.is_inside(global_position):
		return Vector2.ZERO
	aim_dir = (zone.center - global_position).normalized()
	visuals.set_facing(aim_dir)
	return aim_dir


func control_actions(delta: float) -> void:
	if targeting.has_player():
		_fight(targeting.target_player)
		bot_ability.consider(self, delta, targeting.target_player.global_position)
	elif targeting.has_resource():
		_harvest(targeting.target_resource)


func _wander() -> Vector2:
	wander_timer -= get_physics_process_delta_time()
	if wander_timer <= 0.0:
		wander_timer = _rng.randf_range(1.2, 2.6)
		wander_dir = Vector2.from_angle(_rng.randf_range(0.0, TAU))
	aim_dir = wander_dir
	visuals.set_facing(wander_dir)
	return wander_dir


## Attaque à vue : corps-à-corps au contact, tir dès qu'on est à portée d'arc.
func _fight(prey: Player) -> void:
	var to_prey: Vector2 = prey.global_position - global_position
	var distance: float = to_prey.length()
	if distance > 0.01:
		aim_dir = to_prey.normalized()
		visuals.set_facing(aim_dir)
	var reach: float = float(Crafting.weapon_stats(inventory.weapon)["range"])
	if _uses_melee() and distance < ATTACK_RANGE:
		attack()
	elif not _uses_melee() and distance < reach * 0.65:
		attack()


func _harvest(resource: InteractableResource) -> void:
	if global_position.distance_to(resource.global_position) < HARVEST_RANGE:
		aim_dir = (resource.global_position - global_position).normalized()
		visuals.set_facing(aim_dir)
		do_action()


func _uses_melee() -> bool:
	return bool(Crafting.weapon_stats(inventory.weapon)["melee"])


func _decide_targets() -> void:
	decision_timer -= get_physics_process_delta_time()
	if decision_timer > 0.0:
		return
	decision_timer = DECISION_INTERVAL
	targeting.refresh(self)
