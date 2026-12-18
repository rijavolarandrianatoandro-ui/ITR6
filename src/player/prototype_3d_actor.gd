class_name Prototype3DActor
extends CharacterBody3D

## Corps 3D commun au joueur et aux bots : déplacement, clans, vie et réplication locale.
## Les décisions de combat/craft sont déléguées à Prototype3DCombat.

signal changed()
signal eliminated(actor: Prototype3DActor)

const GRAVITY: float = 24.0

var world: Prototype3D = null
var combat: Prototype3DCombat = null
var is_bot: bool = false
var clan: int = ClanData.Clan.WARRIOR
var hp: float = 160.0
var hp_max: float = 160.0
var wood: int = 0
var stone: int = 0
var weapon: int = Crafting.Weapon.FISTS
var speed: float = 5.5
var attack_power: float = 26.0
var harvest_power: float = 22.0
var range_mult: float = 1.0
var craft_mult: float = 1.0
var alive: bool = true
var protected: float = 0.0
var aim: Vector3 = Vector3.FORWARD
var cooldown: float = 0.0
var ability_cooldown: float = 0.0
var ability_alt_cooldown: float = 0.0
var fury_left: float = 0.0
var dash_left: float = 0.0
var dash_direction: Vector3 = Vector3.ZERO
var _base_attack: float = 26.0
var _visual: Node3D = null
var _input_handler: Prototype3DActorInput = null


func configure(owner_world: Prototype3D, clan_id: int, bot: bool = false) -> void:
	world = owner_world
	_input_handler = Prototype3DActorInput.new(self)
	clan = clan_id
	is_bot = bot
	combat = Prototype3DCombat.new(self)
	var stats: Dictionary = ClanData.stats(clan)
	hp_max = float(stats["max_hp"])
	hp = hp_max
	speed = float(stats["speed"]) / 45.0
	attack_power = float(stats["melee"])
	_base_attack = attack_power
	harvest_power = float(stats["harvest"])
	range_mult = float(stats["range_mult"])
	craft_mult = float(stats["craft_mult"])
	protected = 10.0 if not bot else 0.0
	collision_layer = 1 if not bot else 2
	collision_mask = 1 | 2 | 4
	add_to_group("prototype_damageable")
	_visual = get_node_or_null("BodyVisual") as Node3D
	changed.emit()


func _physics_process(delta: float) -> void:
	if not alive:
		return
	combat.tick(delta)
	ability_cooldown = maxf(ability_cooldown - delta, 0.0)
	ability_alt_cooldown = maxf(ability_alt_cooldown - delta, 0.0)
	protected = maxf(protected - delta, 0.0)
	fury_left = maxf(fury_left - delta, 0.0)
	attack_power = _base_attack * (1.6 if fury_left > 0.0 else 1.0)
	var direction: Vector3 = get_move_direction()
	var multiplier: float = 1.2 if fury_left > 0.0 else 1.0
	if dash_left > 0.0:
		dash_left = maxf(dash_left - delta, 0.0)
		velocity.x = dash_direction.x * 24.0
		velocity.z = dash_direction.z * 24.0
	else:
		velocity.x = direction.x * speed * multiplier
		velocity.z = direction.z * speed * multiplier
	if _visual != null:
		_visual.scale = Vector3.ONE * (1.12 if fury_left > 0.0 else 1.0)
	velocity.y -= GRAVITY * delta
	move_and_slide()
	if direction.length_squared() > 0.01 and _visual != null:
		_visual.look_at(_visual.global_position + direction, Vector3.UP)
	process_actions()


func get_move_direction() -> Vector3:
	if is_bot or world == null:
		return Vector3.ZERO
	var stick: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var right: Vector3 = world.camera.global_basis.x
	var forward: Vector3 = -world.camera.global_basis.z
	var direction: Vector3 = right * stick.x - forward * stick.y
	direction.y = 0.0
	return direction.normalized()


func process_actions() -> void:
	if _input_handler != null:
		_input_handler.process_actions()


func attack() -> void: combat.attack()
func harvest() -> void: combat.harvest()
func craft(item: int) -> bool: return combat.craft(item)
func cast_ability(slot: int = 0) -> void: combat.call("cast_ability", slot)
func add_loot(wood_amount: int, stone_amount: int) -> void: combat.award_loot(wood_amount, stone_amount)
func start_dash(direction: Vector3, duration: float) -> void:
	dash_direction = direction.normalized()
	dash_left = duration


func take_damage(amount: float, from: Node = null) -> void:
	if not alive or protected > 0.0:
		return
	hp -= amount
	Sfx.play(Sfx.Sound.HIT_FLESH, -2.0)
	if world != null:
		world.effects.hit(self, amount)
	if hp <= 0.0:
		hp = 0.0
		alive = false
		velocity = Vector3.ZERO
		remove_from_group("prototype_damageable")
		eliminated.emit(self)
		if world != null:
			world.actor_eliminated(self, from)
	changed.emit()
