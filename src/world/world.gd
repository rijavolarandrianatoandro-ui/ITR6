class_name World
extends Node2D

## Scène de partie : génère la carte immense, fait voler l'avion de largage,
## instancie les joueurs (local / réseau), les bots, les ressources et les tirs.
## Multijoueur ENet (serveur + MultiplayerSpawner) ou GD-Sync (instanciation locale
## et état compact). Cette façade ne garde que le câblage de scène et les RPC ;
## le travail est réparti dans WorldFactory, WorldSpawner, WorldNet, WorldEffects
## et WorldControls.

enum Phase { DROP, PLAY }

var phase: int = Phase.DROP
var resources: Dictionary = {}
var players: Dictionary = {}
var bots: Array[Bot] = []
var local_player: Player = null
var plane: DropPlane = null

var factory: WorldFactory = null
var spawn: WorldSpawner = null
var net: WorldNet = null
var fx: WorldEffects = null
var zone: WorldZone = null

@onready var map: WorldMap = $Map
@onready var resource_root: Node2D = $Map/Resources
@onready var entity_root: Node2D = $Entities
@onready var camera: Camera2D = $Camera2D
@onready var pcam: PhantomCamera2D = $PhantomCamera2D
@onready var spawner: MultiplayerSpawner = $EntitySpawner
@onready var hud: CanvasLayer = $HUD
@onready var controls: WorldControls = $Controls


func _ready() -> void:
	map.generate(GameState.match_seed)
	factory = WorldFactory.new()
	factory.setup(self)
	spawn = WorldSpawner.new()
	spawn.setup(self, factory)
	net = WorldNet.new()
	net.setup(self)
	fx = WorldEffects.new()
	fx.setup(self)
	controls.setup_camera()
	controls.setup_extras()
	spawn.build_resources()
	spawner.spawn_function = Callable(self, "_spawn_entity")
	hud.call("bind_world", self)
	if GameState.is_multiplayer():
		NetworkManager.peer_unregistered.connect(_on_peer_unregistered)
	net.begin_match()


# ------------------------------------------------------------------ callbacks internes

## Fabrique branchée sur le MultiplayerSpawner (serveur) et les spawns locaux.
func _spawn_entity(data: Variant) -> Node:
	return spawn.spawn_entity(data)


func _on_player_ready(player: Player) -> void:
	if player.peer_id != NetworkManager.local_id():
		return
	local_player = player
	hud.call("bind_player", player)
	pcam.follow_target = player
	controls.set_vision(player.clan)
	if GameState.backend == GameState.Backend.GDSYNC:
		player.setup_gdsync_replication()
	if player.state == Player.State.IN_PLANE:
		hud.call("set_status", "Appuyez sur ACTION pour sauter en parachute !")


func _on_player_died(player: Player) -> void:
	if player == local_player:
		hud.call("show_death", player)


func _on_plane_finished(node: DropPlane) -> void:
	spawn.release_from_plane(node)


func _on_resource_destroyed(_loot: Dictionary, _killer: Node, net_id: int) -> void:
	resources.erase(net_id)
	if GameState.backend == GameState.Backend.ENET:
		resource_destroyed_remote.rpc(net_id)


func _on_peer_unregistered(peer_id: int) -> void:
	net.forget_peer(peer_id)


# ------------------------------------------------------------------ RPC (entrées réseau)

@rpc("any_peer", "call_remote", "reliable")
func request_spawn() -> void:
	net.accept_spawn_request(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "reliable")
func resource_destroyed_remote(net_id: int) -> void:
	net.destroy_remote(net_id)


@rpc("any_peer", "call_remote", "unreliable")
func receive_projectile(data: Dictionary) -> void:
	net.accept_projectile(data)


# ------------------------------------------------------------------ API appelée par les entités

## Appelé par les joueurs et les bots (localement, sur le pair propriétaire).
func request_projectile(origin: Vector2, dir: Vector2, damage: float, speed: float,
		range_value: float, from_bot: bool, shooter: Node) -> void:
	net.request_projectile(origin, dir, damage, speed, range_value, from_bot, shooter)


func find_nearest_resource(world_position: Vector2, radius: float) -> InteractableResource:
	return spawn.find_nearest_resource(world_position, radius)


## Objet posé par une capacité (tourelle de l'Ingénieur, mur).
func spawn_deployable(kind: int, caster: Player, spot: Vector2, facing: Vector2) -> void:
	spawn.spawn_deployable(kind, caster, spot, facing)


func spawn_pulse(world_position: Vector2, color: Color, radius: float) -> void:
	fx.pulse(world_position, color, radius)


func spawn_floating_text(world_position: Vector2, text: String, color: Color) -> void:
	fx.popup(world_position, text, color)


func speed_multiplier_at(world_position: Vector2) -> float:
	return map.speed_multiplier_at(world_position)


# ------------------------------------------------------------------ API appelée par l'interface

func zoom_by(factor: float) -> void: controls.zoom_by(factor)
func shake(strength: float = 1.0) -> void: controls.shake(strength)
func restart_match() -> void: controls.restart_match()
func back_to_menu() -> void: controls.back_to_menu()
func player_count() -> int: return players.size()
func bot_count() -> int: return bots.size()
