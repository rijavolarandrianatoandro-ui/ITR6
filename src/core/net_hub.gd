class_name NetHub
extends RefCounted

## État réseau partagé : table des pairs, backend courant et signaux publics.
## Responsabilité unique : porter ces données et les exposer aux transports
## (EnetBackend, GdsyncBackend) ; l'autoload NetworkManager relaie ses signaux.

signal hosting_started()
signal join_succeeded()
signal join_failed(reason: String)
signal peer_registered(peer_id: int, clan: int)
signal peer_unregistered(peer_id: int)
signal status_changed(text: String)

var peers: PeerRegistry = PeerRegistry.new()
var backend: int = GameState.Backend.NONE
var is_host: bool = false
var active: bool = false

## Nœud de l'autoload NetworkManager (pour ses RPC) et chercheur de /root/GDSync.
var rpc_node: Node = null
var gdsync_resolver: Callable = Callable()


func status(text: String) -> void:
	status_changed.emit(text)


func fail(reason: String) -> void:
	join_failed.emit(reason)


## Émissions utilisées par les transports (le hub reste la seule source de signaux).
func emit_hosting_started() -> void:
	hosting_started.emit()


func emit_join_succeeded() -> void:
	join_succeeded.emit()


func emit_peer_registered(peer_id: int, clan_id: int) -> void:
	peer_registered.emit(peer_id, clan_id)


func emit_peer_unregistered(peer_id: int) -> void:
	peer_unregistered.emit(peer_id)


func gdsync_node() -> Node:
	if not gdsync_resolver.is_valid():
		return null
	return gdsync_resolver.call() as Node


## Identifiant local : pair ENet, identifiant GD-Sync, ou 1 hors réseau.
func local_id() -> int:
	match backend:
		GameState.Backend.ENET:
			return _enet_id()
		GameState.Backend.GDSYNC:
			var gd: Node = gdsync_node()
			if gd != null and gd.is_active():
				return int(gd.get_client_id())
			return 0
	return 1


func _enet_id() -> int:
	if rpc_node == null:
		return 1
	return rpc_node.multiplayer.get_unique_id()


## Demande au serveur d'enregistrer notre clan (RPC porté par l'autoload).
func send_clan(clan_id: int) -> void:
	if rpc_node != null:
		rpc_node.rpc_id(1, "register_clan", clan_id)
