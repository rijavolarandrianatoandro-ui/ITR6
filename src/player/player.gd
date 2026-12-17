class_name Player
extends CharacterBody2D

## Héros du prototype : coordonne des composants à responsabilité unique (statistiques,
## santé, inventaire, rendu, combat, largage, réseau) et expose l'API publique du jeu.

signal health_changed(hp: float, hp_max: float, shield: float)
signal inventory_changed(wood: int, stone: int)
signal stats_changed()
signal state_changed(new_state: int)
signal weapon_changed(new_weapon: int)
signal died()
signal canceled()

enum State { IN_PLANE, FALLING, ALIVE, DEAD }

const BODY_RADIUS: float = 15.0

@export var peer_id: int = 1
@export var clan: int = ClanData.Clan.WARRIOR
@export var is_bot: bool = false
@export var player_label: String = "Héros"

# --- composants -------------------------------------------------------------
var health: PlayerHealth
var inventory: PlayerInventory
var visuals: PlayerVisuals
var combat: PlayerCombat
var drop: PlayerDrop
var net: PlayerNetwork
var input: PlayerInput
var ability: PlayerAbility

# --- état et statistiques issues du clan ------------------------------------
var state: int = State.ALIVE
var aim_dir: Vector2 = Vector2.RIGHT
var world: Node = null
var speed: float = 200.0
var melee_damage: float = 20.0
var harvest_power: float = 12.0
var range_mult: float = 1.0
var craft_mult: float = 1.0
var kills: int = 0

## État compact répliqué : ENet (synchroniseur) et GD-Sync passent par cette propriété.
var net_state: Dictionary = {}:
	set(value):
		net_state = value
		net.apply_state(value)


func _init() -> void:
	health = PlayerHealth.new(self)
	inventory = PlayerInventory.new(self)
	visuals = PlayerVisuals.new(self)
	combat = PlayerCombat.new(self)
	drop = PlayerDrop.new(self)
	net = PlayerNetwork.new(self)
	input = PlayerInput.new(self)
	ability = PlayerAbility.new(self)


func _ready() -> void:
	add_to_group(Layers.GROUP_DAMAGEABLE)
	add_to_group(Layers.GROUP_BOT if is_bot else Layers.GROUP_PLAYER)
	if is_bot:
		collision_layer = Layers.BOT
		collision_mask = Layers.PLAYER | Layers.RESOURCE | Layers.BOT | Layers.WALL
	else:
		collision_layer = Layers.PLAYER
		collision_mask = Layers.RESOURCE | Layers.WALL
	visuals.setup()
	apply_clan(clan)
	net.setup_replication()
	hud_refresh()

## Applique le bloc de statistiques du clan choisi au menu.
func apply_clan(clan_id: int) -> void:
	PlayerStats.apply(self, clan_id)
	ability.reset()


## Réémet l'état complet vers l'interface (création, craft, mort).
func hud_refresh() -> void:
	health_changed.emit(health.hp, health.max_hp, health.shield)
	inventory_changed.emit(inventory.wood, inventory.stone)
	stats_changed.emit()
	weapon_changed.emit(inventory.weapon)


func _physics_process(delta: float) -> void:
	visuals.tick(delta)
	combat.tick(delta)
	ability.tick(delta)
	health.tick(delta)
	if not net.is_local_authority():
		return
	net.pump(delta)
	match state:
		State.IN_PLANE:
			drop.update_in_plane()
			control_actions(delta)
		State.FALLING:
			drop.update_falling(delta)
			control_actions(delta)
		State.ALIVE:
			_update_alive(delta)


## Déplacement puis actions (visée, tir maintenu, récolte maintenue).
func _update_alive(delta: float) -> void:
	var dir: Vector2 = control_dir()
	velocity = ability.movement_velocity(dir, speed, PlayerWorld.speed_factor(self))
	move_and_slide()
	control_actions(delta)


## Direction demandée par le joueur — surchargée par Bot (IA).
func control_dir() -> Vector2:
	return input.move_dir()


## Boutons pressés cette image — surchargée par Bot (IA).
func control_actions(_delta: float) -> void:
	input.actions(control_dir())


# --- API publique (HUD, monde, bots, projectiles) ---------------------------

func attack() -> void: combat.attack()
func cast_ability(slot: int) -> bool: return ability.cast(slot)
func do_action() -> void: combat.do_action()
func cancel_action() -> void: combat.cancel()
func jump() -> void: drop.jump()
func craft(item: int) -> bool: return inventory.craft(item)
func add_loot(wood_amount: int, stone_amount: int) -> void: inventory.add_loot(wood_amount, stone_amount)
func take_damage(amount: float, from: Node = null) -> void: health.take_damage(amount, from)
func nearby_resource() -> InteractableResource: return combat.nearby_resource()
func is_local_authority() -> bool: return net.is_local_authority()
func setup_gdsync_replication() -> void: net.setup_gdsync()
func set_player_label(text: String) -> void: player_label = text
func set_aim_stick(direction: Vector2) -> void: input.set_aim_stick(direction)

# --- notifications écoutées par le HUD (évite d'émettre depuis les composants) --

func notify_state_changed() -> void: state_changed.emit(state)
func notify_died() -> void: died.emit()
func notify_canceled() -> void: canceled.emit()
