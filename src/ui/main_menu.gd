class_name MainMenu
extends Control

## Menu principal : choix du mode (Solo vs Bots / Multijoueur ENet ou GD-Sync), des
## 3 clans (couleur + statistiques) et du nombre de bots.
## Le panneau multijoueur vit dans MenuMulti, l'aperçu du clan dans ClanPreview.

const WORLD_SCENE: String = "res://src/world/world.tscn"
const WORLD_3D_SCENE: String = "res://src/world/prototype_3d.tscn"

enum Mode { SOLO, MULTIPLAYER }

@onready var solo_button: Button = $SoloButton
@onready var multi_button: Button = $MultiButton
@onready var multi_panel: Control = $MultiPanel
@onready var clan_buttons: Array[Button] = [$ClanButton0, $ClanButton1, $ClanButton2]
@onready var bots_slider: HSlider = $BotsSlider
@onready var bots_value: Label = $BotsValue
@onready var start_button: Button = $StartButton
@onready var start_3d_button: Button = $Start3DButton
@onready var hint_text: Label = $HintText

var mode: int = Mode.SOLO
var clan: int = ClanData.Clan.WARRIOR

var multi: MenuMulti = null
var preview: ClanPreview = null


func _ready() -> void:
	multi = MenuMulti.new()
	multi.setup(multi_panel)
	preview = ClanPreview.new()
	preview.setup(self)
	solo_button.pressed.connect(select_mode.bind(Mode.SOLO))
	multi_button.pressed.connect(select_mode.bind(Mode.MULTIPLAYER))
	multi.hosting_requested.connect(_on_host_pressed)
	multi.joining_requested.connect(_on_join_pressed)
	start_button.pressed.connect(_on_start_pressed)
	start_3d_button.pressed.connect(_on_start_3d_pressed)
	bots_slider.value_changed.connect(_on_bots_changed)
	for index: int in clan_buttons.size():
		clan_buttons[index].pressed.connect(select_clan.bind(index))
	NetworkManager.hosting_started.connect(_on_hosting_started)
	NetworkManager.join_succeeded.connect(_on_join_succeeded)
	NetworkManager.join_failed.connect(_on_join_failed)
	NetworkManager.status_changed.connect(_on_status_changed)
	multi.select_backend(MenuMulti.BACKEND_ENET)
	select_mode(Mode.SOLO)
	select_clan(clan)
	_on_bots_changed(bots_slider.value)


# --- sélections --------------------------------------------------------------

func select_mode(new_mode: int) -> void:
	mode = new_mode
	multi.show_panel(mode == Mode.MULTIPLAYER)
	start_button.disabled = mode == Mode.MULTIPLAYER
	start_3d_button.disabled = mode == Mode.MULTIPLAYER
	_paint(solo_button, mode == Mode.SOLO)
	_paint(multi_button, mode == Mode.MULTIPLAYER)
	start_button.text = "JOUER"
	hint_text.text = ""


func select_clan(new_clan: int) -> void:
	clan = new_clan
	preview.select(new_clan)


func _paint(button: Button, active: bool) -> void:
	button.modulate = Color(1, 1, 1, 1) if active else Color(0.62, 0.62, 0.68)


func _on_bots_changed(value: float) -> void:
	bots_value.text = "%d" % int(value)


# --- lancement ---------------------------------------------------------------

func _on_start_pressed() -> void:
	if mode != Mode.SOLO:
		return
	GameState.start_solo(clan, int(bots_slider.value))
	_go_to_world()


## Lance la variante 3D solo sans toucher au monde 2D ou au multijoueur actuel.
func _on_start_3d_pressed() -> void:
	if mode != Mode.SOLO:
		return
	GameState.start_solo(clan, int(bots_slider.value))
	get_tree().change_scene_to_file(WORLD_3D_SCENE)


func _on_host_pressed() -> void:
	select_mode(Mode.MULTIPLAYER)
	multi.start_hosting(clan)


func _on_join_pressed() -> void:
	select_mode(Mode.MULTIPLAYER)
	multi.start_joining(clan)


func _on_hosting_started() -> void:
	multi.set_status("Hôte démarré, chargement de la carte...")
	_go_to_world()


func _on_join_succeeded() -> void:
	multi.set_status("Connecté, chargement de la carte...")
	_go_to_world()


func _on_join_failed(reason: String) -> void:
	multi.set_status(reason)
	NetworkManager.close()


func _on_status_changed(text: String) -> void:
	multi.set_status(text)


func _go_to_world() -> void:
	get_tree().change_scene_to_file(WORLD_SCENE)
