extends Node
## Autoload "NetworkManager" : couche réseau du prototype.
##  - ENET   : ENetMultiplayerPeer (hôte / rejoindre par IP) et réplication native
##             de Godot (MultiplayerSpawner + MultiplayerSynchronizer).
##  - GDSYNC : addon GD-Sync en mode local (hôte / rejoindre par nom de lobby).
## Cette façade garde l'API publique et les RPC ; l'état partagé vit dans NetHub,
## les transports dans EnetBackend / GdsyncBackend et les pairs dans PeerRegistry.

signal hosting_started()
signal join_succeeded()
signal join_failed(reason: String)
signal peer_registered(peer_id: int, clan: int)
signal peer_unregistered(peer_id: int)
signal status_changed(text: String)

var hub: NetHub = null
var enet: EnetBackend = null
var gdsync: GdsyncBackend = null

var backend: int:
	get:
		return hub.backend

var is_host: bool:
	get:
		return hub.is_host

var active: bool:
	get:
		return hub.active


func _init() -> void:
	hub = NetHub.new()
	hub.rpc_node = self
	hub.gdsync_resolver = Callable(self, "_find_gdsync")
	hub.status_changed.connect(_on_hub_status)
	hub.join_failed.connect(_on_hub_fail)
	hub.hosting_started.connect(_on_hub_hosting)
	hub.join_succeeded.connect(_on_hub_joined)
	hub.peer_registered.connect(_on_hub_peer)
	hub.peer_unregistered.connect(_on_hub_peer_left)
	enet = EnetBackend.new()
	enet.setup(hub)
	gdsync = GdsyncBackend.new()
	gdsync.setup(hub)


# --- entrées publiques -------------------------------------------------------

func host_enet(port: int) -> bool: return enet.host(port)
func join_enet(address: String, port: int) -> bool: return enet.join(address, port)
func host_gdsync(lobby: String) -> bool: return gdsync.host(lobby)
func join_gdsync(lobby: String) -> bool: return gdsync.join(lobby)
func gdsync_node() -> Node: return hub.gdsync_node()
func local_id() -> int: return hub.local_id()
func clan_for(peer_id: int) -> int: return hub.peers.clan_of(peer_id)
func known_peers() -> Array[int]: return hub.peers.ids()


func _find_gdsync() -> Node:
	return get_node_or_null("/root/GDSync")


# --- RPC ENet ----------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func register_clan(clan_id: int) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	hub.peers.set_clan(sender, clan_id)
	set_peer_clan.rpc(sender, clan_id)
	set_match_seed.rpc_id(sender, GameState.match_seed)
	peer_registered.emit(sender, clan_id)


@rpc("authority", "call_remote", "reliable")
func set_peer_clan(peer_id: int, clan_id: int) -> void:
	hub.peers.set_clan(peer_id, clan_id)
	if peer_id != local_id():
		peer_registered.emit(peer_id, clan_id)


@rpc("authority", "call_remote", "reliable")
func set_match_seed(seed_value: int) -> void:
	GameState.match_seed = seed_value
	join_succeeded.emit()


# --- fermeture ---------------------------------------------------------------

## Fin de partie / retour au menu : coupe proprement le réseau.
func close() -> void:
	if hub.backend == GameState.Backend.ENET and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	elif hub.backend == GameState.Backend.GDSYNC:
		gdsync.stop()
	hub.peers.clear()
	hub.active = false
	hub.is_host = false
	hub.backend = GameState.Backend.NONE
	GameState.backend = GameState.Backend.NONE


# --- relais des signaux du hub ----------------------------------------------

func _on_hub_status(text: String) -> void: status_changed.emit(text)
func _on_hub_fail(reason: String) -> void: join_failed.emit(reason)
func _on_hub_hosting() -> void: hosting_started.emit()
func _on_hub_joined() -> void: join_succeeded.emit()
func _on_hub_peer(peer_id: int, clan: int) -> void: peer_registered.emit(peer_id, clan)
func _on_hub_peer_left(peer_id: int) -> void: peer_unregistered.emit(peer_id)
