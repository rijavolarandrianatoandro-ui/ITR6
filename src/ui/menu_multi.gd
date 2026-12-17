class_name MenuMulti
extends RefCounted

## Panneau multijoueur du menu : backend (ENet en IP directe ou GD-Sync en lobby
## local), champs de connexion, boutons héberger / rejoindre et messages d'état.
## Responsabilité unique : préparer GameState et NetworkManager, puis signaler au
## menu qu'une partie doit démarrer.

signal hosting_requested()
signal joining_requested()

const BACKEND_ENET: int = 0
const BACKEND_GDSYNC: int = 1
const ACTIVE: Color = Color(1, 1, 1, 1)
const DIM: Color = Color(0.62, 0.62, 0.68)

var backend: int = BACKEND_ENET

var _panel: Control = null
var _enet_button: Button = null
var _gdsync_button: Button = null
var _address_label: Label = null
var _address_edit: LineEdit = null
var _port_label: Label = null
var _port_edit: LineEdit = null
var _lobby_label: Label = null
var _lobby_edit: LineEdit = null
var _status: Label = null


func setup(panel: Control) -> void:
	_panel = panel
	_enet_button = panel.get_node_or_null("EnetButton") as Button
	_gdsync_button = panel.get_node_or_null("GdsyncButton") as Button
	_address_label = panel.get_node_or_null("AddressLabel") as Label
	_address_edit = panel.get_node_or_null("AddressEdit") as LineEdit
	_port_label = panel.get_node_or_null("PortLabel") as Label
	_port_edit = panel.get_node_or_null("PortEdit") as LineEdit
	_lobby_label = panel.get_node_or_null("LobbyLabel") as Label
	_lobby_edit = panel.get_node_or_null("LobbyEdit") as LineEdit
	_status = panel.get_node_or_null("NetStatus") as Label
	var host: Button = panel.get_node_or_null("HostButton") as Button
	var join: Button = panel.get_node_or_null("JoinButton") as Button
	if _enet_button != null:
		_enet_button.pressed.connect(select_backend.bind(BACKEND_ENET))
	if _gdsync_button != null:
		_gdsync_button.pressed.connect(select_backend.bind(BACKEND_GDSYNC))
	if host != null:
		host.pressed.connect(func() -> void: hosting_requested.emit())
	if join != null:
		join.pressed.connect(func() -> void: joining_requested.emit())


func show_panel(visible: bool) -> void:
	if _panel != null:
		_panel.visible = visible


func set_status(text: String) -> void:
	if _status != null:
		_status.text = text


## ENet (adresse et port) ou GD-Sync (nom de lobby) : seuls les champs utiles restent.
func select_backend(chosen: int) -> void:
	backend = chosen
	var enet: bool = chosen == BACKEND_ENET
	_paint(_enet_button, enet)
	_paint(_gdsync_button, not enet)
	_show(_address_label, enet)
	_show(_address_edit, enet)
	_show(_port_label, enet)
	_show(_port_edit, enet)
	_show(_lobby_label, not enet)
	_show(_lobby_edit, not enet)


## Démarre l'hôte avec le clan choisi : vrai si le backend a démarré.
func start_hosting(clan: int) -> bool:
	GameState.start_multiplayer(_game_backend(), clan, randi())
	GameState.net_port = port_text()
	GameState.lobby_name = lobby_text()
	set_status("Démarrage de l'hôte...")
	var ok: bool = false
	if backend == BACKEND_ENET:
		ok = NetworkManager.host_enet(GameState.net_port)
	else:
		ok = NetworkManager.host_gdsync(GameState.lobby_name)
	if not ok:
		set_status("Échec du démarrage de l'hôte.")
	return ok


## Rejoint un hôte existant : vrai si la connexion a démarré.
func start_joining(clan: int) -> bool:
	GameState.join_address = address_text()
	GameState.net_port = port_text()
	GameState.lobby_name = lobby_text()
	GameState.start_multiplayer(_game_backend(), clan, 0)
	set_status("Connexion...")
	var ok: bool = false
	if backend == BACKEND_ENET:
		ok = NetworkManager.join_enet(GameState.join_address, GameState.net_port)
	else:
		ok = NetworkManager.join_gdsync(GameState.lobby_name)
	if not ok:
		set_status("Connexion impossible.")
	return ok


func address_text() -> String:
	return _address_edit.text if _address_edit != null else GameState.join_address


func port_text() -> int:
	return _port_edit.text.to_int() if _port_edit != null else GameState.net_port


func lobby_text() -> String:
	return _lobby_edit.text if _lobby_edit != null else GameState.lobby_name


func _game_backend() -> int:
	return GameState.Backend.ENET if backend == BACKEND_ENET else GameState.Backend.GDSYNC


func _paint(button: Button, active: bool) -> void:
	if button != null:
		button.modulate = ACTIVE if active else DIM


func _show(node: CanvasItem, visible: bool) -> void:
	if node != null:
		node.visible = visible
