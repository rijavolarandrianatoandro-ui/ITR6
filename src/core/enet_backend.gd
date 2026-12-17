class_name EnetBackend
extends RefCounted

## Backend ENet (LAN ou Internet) : hôte et client par IP, réplication native de
## Godot (MultiplayerSpawner + MultiplayerSynchronizer).
## Responsabilité unique : ouvrir le pair ENet et suivre les signaux du MultiplayerAPI.

const MAX_PLAYERS: int = 8

var _hub: NetHub = null


func setup(hub: NetHub) -> void:
	_hub = hub


func host(port: int) -> bool:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: int = peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		_hub.fail("Impossible d'ouvrir le port %d (erreur %d)." % [port, err])
		return false
	install(peer)
	_hub.backend = GameState.Backend.ENET
	_hub.is_host = true
	_hub.active = true
	_hub.peers.set_clan(1, GameState.clan)
	_hub.status("Serveur ENet en écoute sur le port %d." % port)
	_hub.emit_hosting_started()
	return true


func join(address: String, port: int) -> bool:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: int = peer.create_client(address, port)
	if err != OK:
		_hub.fail("Connexion impossible à %s:%d (erreur %d)." % [address, port, err])
		return false
	install(peer)
	_hub.backend = GameState.Backend.ENET
	_hub.is_host = false
	_hub.active = true
	_hub.status("Connexion à %s:%d..." % [address, port])
	return true


## Branche le pair sur le MultiplayerAPI et n'écoute ses signaux qu'une fois.
func install(peer: MultiplayerPeer) -> void:
	if _hub.rpc_node == null:
		return
	var api: MultiplayerAPI = _hub.rpc_node.multiplayer
	api.multiplayer_peer = peer
	if api.peer_connected.is_connected(_on_peer_connected):
		return
	api.peer_connected.connect(_on_peer_connected)
	api.peer_disconnected.connect(_on_peer_disconnected)
	api.connected_to_server.connect(_on_connected_to_server)
	api.connection_failed.connect(_on_connection_failed)
	api.server_disconnected.connect(_on_server_disconnected)


func _on_peer_connected(peer_id: int) -> void:
	if _hub.rpc_node == null or not _hub.rpc_node.multiplayer.is_server():
		return
	# Le clan arrive juste après par register_clan(), envoyé par le client.
	_hub.peers.set_clan(peer_id, ClanData.Clan.WARRIOR)
	_hub.status("Un joueur se connecte (id %d)." % peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	_hub.peers.erase(peer_id)
	_hub.emit_peer_unregistered(peer_id)


func _on_connected_to_server() -> void:
	_hub.peers.set_clan(_hub.local_id(), GameState.clan)
	_hub.status("Connecté au serveur, attente de la carte...")
	_hub.send_clan(GameState.clan)


func _on_connection_failed() -> void:
	_hub.active = false
	_hub.fail("Connexion refusée : aucun serveur à cette adresse.")


func _on_server_disconnected() -> void:
	_hub.active = false
	_hub.peers.clear()
	_hub.status("L'hôte s'est déconnecté.")
