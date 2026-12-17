class_name WorldFactory
extends RefCounted

## Fabrique des entités de la partie : instancie et configure chaque type de nœud
## (joueur, bot, avion, projectile, ressource) à partir d'un dictionnaire de données.
## Responsabilité unique : construire un nœud prêt à jouer, sans bookkeeping de scène.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const BOT_SCENE: PackedScene = preload("res://src/player/bot.tscn")
const RESOURCE_SCENE: PackedScene = preload("res://src/world/interactable_resource.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://src/weapons/projectile.tscn")
const PLANE_SCENE: PackedScene = preload("res://src/world/drop_plane.tscn")

var _world: World = null


func setup(world: World) -> void:
	_world = world


func player(data: Dictionary) -> Player:
	var node: Player = PLAYER_SCENE.instantiate() as Player
	prepare_player(node, int(data.get("peer", 1)),
		int(data.get("clan", ClanData.Clan.WARRIOR)), String(data.get("name", "Héros")))
	return node


## Initialisation commune à tous les modes (solo, ENet, GD-Sync).
func prepare_player(actor: Player, peer_id: int, clan_id: int, label: String) -> void:
	actor.peer_id = peer_id
	actor.apply_clan(clan_id)
	actor.set_player_label(label)
	actor.world = _world
	actor.died.connect(_world._on_player_died.bind(actor))
	if actor.is_node_ready():
		_world._on_player_ready(actor)
	else:
		actor.ready.connect(_world._on_player_ready.bind(actor), CONNECT_ONE_SHOT)
	_world.players[peer_id] = actor
	place_player(actor, peer_id)


## Dépose le joueur dans l'avion s'il est encore en vol, sur terre sinon.
func place_player(actor: Player, peer_id: int) -> void:
	var carrier: DropPlane = _world.plane
	if carrier != null and is_instance_valid(carrier) and carrier.active:
		actor.state = Player.State.IN_PLANE
		actor.drop.carried_plane = carrier
		carrier.board(actor)
		actor.position = carrier.position
	else:
		actor.state = Player.State.ALIVE
		actor.position = fallback_position(peer_id)


## Position de secours d'un joueur (déduite du seed et du numéro de pair).
func fallback_position(peer_id: int) -> Vector2:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = GameState.match_seed + peer_id * 977
	var positions: Array[Vector2] = _world.map.random_land_positions(1, rng, 0.0)
	if positions.size() > 0:
		return positions[0]
	return _world.map.map_size_px() * 0.5


func player_name(peer_id: int) -> String:
	if not GameState.is_multiplayer():
		return ClanData.display_name(GameState.clan)
	return "Joueur %d" % peer_id


func build_plane(data: Dictionary) -> DropPlane:
	var node: DropPlane = PLANE_SCENE.instantiate() as DropPlane
	node.start(data["pos"], data["dir"])
	node.finished.connect(_world._on_plane_finished.bind(node))
	_world.plane = node
	return node


func bot(data: Dictionary) -> Bot:
	var node: Bot = BOT_SCENE.instantiate() as Bot
	prepare_bot(node, data)
	return node


## Configure un bot déjà instancié (chemin GD-Sync, qui instancie lui-même) et
## l'enregistre dans la scène : la liste sert au compte des survivants.
func prepare_bot(node: Bot, data: Dictionary) -> void:
	node.world = _world
	node.configure(int(data.get("index", 1)), int(data.get("weapon", Crafting.Weapon.FISTS)),
		data.get("pos", Vector2.ZERO), float(data.get("speed_scale", 1.0)))
	if not _world.bots.has(node):
		_world.bots.append(node)


func projectile(data: Dictionary) -> Projectile:
	var node: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	var shooter: Node = null
	var peer_id: int = int(data.get("peer", -1))
	if peer_id >= 0 and _world.players.has(peer_id):
		shooter = _world.players[peer_id]
	node.setup(data["pos"], data["dir"], float(data["damage"]), float(data["speed"]),
		float(data["range"]), bool(data["bot"]), shooter)
	return node


func resource(data: Dictionary) -> InteractableResource:
	var node: InteractableResource = RESOURCE_SCENE.instantiate() as InteractableResource
	node.setup(int(data["res_kind"]), int(data["net_id"]))
	node.position = data["pos"]
	node.destroyed.connect(_world._on_resource_destroyed.bind(node.net_id))
	return node
