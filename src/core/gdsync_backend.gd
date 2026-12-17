class_name GdsyncBackend
extends RefCounted

## Backend GD-Sync (addon local, sans compte) : hôte et client par nom de lobby.
## Responsabilité unique : piloter l'addon GD-Sync et traduire ses signaux en
## signaux du hub réseau.

var _hub: NetHub = null
var _pending_host: bool = false


func setup(hub: NetHub) -> void:
	_hub = hub


func host(lobby: String) -> bool:
	return _start(lobby, true)


func join(lobby: String) -> bool:
	return _start(lobby, false)


func _start(lobby: String, as_host: bool) -> bool:
	var gd: Node = _hub.gdsync_node()
	if gd == null:
		_hub.fail("Addon GD-Sync introuvable (/root/GDSync).")
		return false
	GameState.lobby_name = lobby
	_hub.backend = GameState.Backend.GDSYNC
	_hub.is_host = as_host
	_pending_host = as_host
	_listen(gd)
	_hub.status("Démarrage de GD-Sync (local)...")
	gd.start_local_multiplayer()
	return true


## Écoute les signaux de l'addon une seule fois.
func _listen(gd: Node) -> void:
	if gd.connected.is_connected(_on_connected):
		return
	gd.connected.connect(_on_connected)
	gd.connection_failed.connect(_on_connection_failed)
	gd.lobby_created.connect(_on_lobby_created)
	gd.lobby_joined.connect(_on_lobby_joined)
	gd.lobby_join_failed.connect(_on_lobby_join_failed)
	gd.client_joined.connect(_on_client_joined)
	gd.client_left.connect(_on_client_left)


func stop() -> void:
	var gd: Node = _hub.gdsync_node()
	if gd != null and gd.is_active():
		gd.stop_multiplayer()


func _on_connected() -> void:
	var gd: Node = _hub.gdsync_node()
	if gd == null:
		return
	if _pending_host:
		_hub.status("Création du lobby \"%s\"..." % GameState.lobby_name)
		gd.lobby_create(GameState.lobby_name)
	else:
		_hub.status("Recherche du lobby \"%s\"..." % GameState.lobby_name)
		gd.lobby_join(GameState.lobby_name)


func _on_connection_failed(_error: int) -> void:
	_hub.fail("GD-Sync : échec du démarrage (port occupé ?).")


func _on_lobby_created(lobby_name: String) -> void:
	_hub.active = true
	_hub.is_host = true
	_hub.peers.set_clan(_hub.local_id(), GameState.clan)
	_hub.status("Lobby \"%s\" créé." % lobby_name)
	_hub.emit_hosting_started()


func _on_lobby_joined(lobby_name: String) -> void:
	_hub.active = true
	var gd: Node = _hub.gdsync_node()
	if gd != null:
		gd.player_set_data("clan", GameState.clan)
	_hub.peers.set_clan(_hub.local_id(), GameState.clan)
	_hub.status("Lobby \"%s\" rejoint." % lobby_name)
	_hub.emit_join_succeeded()


func _on_lobby_join_failed(lobby_name: String, error: int) -> void:
	_hub.fail("Lobby \"%s\" introuvable (erreur %d)." % [lobby_name, error])


func _on_client_joined(client_id: int) -> void:
	if client_id == _hub.local_id():
		return
	var clan_id: int = GameState.clan
	var gd: Node = _hub.gdsync_node()
	if gd != null:
		clan_id = int(gd.player_get_data(client_id, "clan", GameState.clan))
	_hub.peers.set_clan(client_id, clan_id)
	if _hub.is_host:
		_hub.emit_peer_registered(client_id, clan_id)


func _on_client_left(client_id: int) -> void:
	_hub.peers.erase(client_id)
	_hub.emit_peer_unregistered(client_id)
