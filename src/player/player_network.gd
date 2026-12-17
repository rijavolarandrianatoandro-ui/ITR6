class_name PlayerNetwork
extends RefCounted

## Réplication d'un personnage en multijoueur.
## Responsabilité unique : autorité locale et envoi / réception de l'état compact.

const PUMP_INTERVAL: float = 0.05
const TRANSFORM_PROPERTIES: Array[String] = [":position", ":Visual:rotation"]
const STATE_PROPERTY: String = ":net_state"

var _player: Player = null
var _timer: float = 0.0
var _synchronizer: MultiplayerSynchronizer = null


func _init(player: Player) -> void:
	_player = player


## Seul le propriétaire du personnage (ou le joueur en solo) pilote ses entrées.
func is_local_authority() -> bool:
	if _player.is_bot or not GameState.is_multiplayer():
		return true
	match NetworkManager.backend:
		GameState.Backend.ENET:
			return _player.multiplayer.get_unique_id() == _player.peer_id
		GameState.Backend.GDSYNC:
			var gd: Node = NetworkManager.gdsync_node()
			return gd != null and bool(gd.is_active()) and bool(gd.is_gdsync_owner(_player))
	return false


## ENet : configuration de MultiplayerSpawner/Synchronizer. Les autres modes
## n'utilisent pas le synchroniseur Godot, on le libère pour éviter du bruit.
func setup_replication() -> void:
	_synchronizer = _player.get_node_or_null("Synchronizer") as MultiplayerSynchronizer
	if _synchronizer == null:
		return
	if NetworkManager.backend != GameState.Backend.ENET:
		_synchronizer.queue_free()
		_synchronizer = null
		return
	var config: SceneReplicationConfig = SceneReplicationConfig.new()
	for property_name: String in TRANSFORM_PROPERTIES:
		_add_property(config, property_name, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	_add_property(config, STATE_PROPERTY, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	_synchronizer.replication_config = config
	_synchronizer.root_path = NodePath("..")
	_synchronizer.replication_interval = PUMP_INTERVAL
	if not _player.is_bot:
		_player.set_multiplayer_authority(_player.peer_id)
		_synchronizer.set_multiplayer_authority(_player.peer_id)


func _add_property(config: SceneReplicationConfig, path_name: String,
		mode: SceneReplicationConfig.ReplicationMode) -> void:
	var path: NodePath = NodePath(path_name)
	config.add_property(path)
	config.property_set_spawn(path, true)
	config.property_set_replication_mode(path, mode)


## GD-Sync : la variable net_state est publiée et exposée à distance.
func setup_gdsync() -> void:
	var gd: Node = NetworkManager.gdsync_node()
	if gd == null or _player.is_bot:
		return
	gd.expose_var(_player, "net_state")
	pump(1.0)


## Publie l'état local à intervalle régulier (une image sur trois environ).
func pump(delta: float) -> void:
	if not is_local_authority():
		return
	_timer += delta
	if _timer < PUMP_INTERVAL:
		return
	_timer = 0.0
	var snapshot: Dictionary = {
		"p": _player.position,
		"r": _player.visuals.facing(),
		"st": _player.state,
		"hp": _player.health.hp,
		"w": _player.inventory.weapon,
	}
	_player.net_state = snapshot


## Applique l'état reçu d'un autre pair (position, orientation, PV, arme).
func apply_state(data: Dictionary) -> void:
	if is_local_authority() or data.is_empty():
		return
	if data.has("p"):
		_player.position = data["p"]
	if data.has("r"):
		_player.visuals.set_facing(Vector2.RIGHT.rotated(float(data["r"])))
		_player.aim_dir = Vector2.RIGHT.rotated(float(data["r"]))
	if data.has("st"):
		_player.state = int(data["st"])
		_player.notify_state_changed()
	if data.has("hp"):
		_player.health.hp = float(data["hp"])
		_player.health.refresh()
	if data.has("w"):
		_player.inventory.weapon = int(data["w"])
		_player.visuals.refresh_weapon()
