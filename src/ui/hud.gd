class_name GameHud
extends CanvasLayer

## HUD tactile : joystick analogique virtuel (addon Virtual Joystick DX) en bas à
## gauche, boutons TIRER / ACTION / ANNULER / CRAFT, panneau de statistiques
## (HudStats), messages contextuels (HudPrompts), craft et écran de mort.

@onready var joystick: VirtualJoystickDX = $Joystick
@onready var attack_button: Button = $AttackButton
@onready var action_button: Button = $ActionButton
@onready var cancel_button: Button = $CancelButton
@onready var craft_button: Button = $CraftButton
@onready var zoom_in_button: Button = $ZoomIn
@onready var zoom_out_button: Button = $ZoomOut
@onready var death_overlay: Control = $DeathOverlay
@onready var death_title: Label = $DeathOverlay/Title
@onready var death_score: Label = $DeathOverlay/Score
@onready var retry_button: Button = $DeathOverlay/Retry
@onready var menu_button: Button = $DeathOverlay/Menu
@onready var craft_menu: CraftMenu = $CraftMenu

var player: Player = null
var world: Node = null

var stats: HudStats = null
var prompts: HudPrompts = null


func _ready() -> void:
	stats = HudStats.new()
	stats.setup(self)
	prompts = HudPrompts.new()
	prompts.setup(self)
	attack_button.pressed.connect(_on_attack_pressed)
	action_button.pressed.connect(_on_action_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)
	craft_button.pressed.connect(_on_craft_pressed)
	zoom_in_button.pressed.connect(_on_zoom_in)
	zoom_out_button.pressed.connect(_on_zoom_out)
	retry_button.pressed.connect(_on_retry)
	menu_button.pressed.connect(_on_menu)
	craft_menu.craft_requested.connect(_on_craft_done)
	death_overlay.visible = false
	_setup_joystick_region()
	get_viewport().size_changed.connect(_setup_joystick_region)


## Le joystick s'active dans le quadrant inférieur gauche de l'écran.
func _setup_joystick_region() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	joystick.use_active_region = true
	joystick.region_x = 0.0
	joystick.region_y = size.y * 0.5
	joystick.region_w = size.x * 0.5
	joystick.region_h = size.y * 0.5


# --- liaison avec le monde et le joueur --------------------------------------

func bind_world(linked_world: Node) -> void:
	world = linked_world


func bind_player(linked_player: Player) -> void:
	player = linked_player
	craft_menu.bind_player(player)
	stats.bind(player)
	prompts.bind(player)
	death_overlay.visible = false


func set_status(text: String) -> void:
	prompts.set_status(text)


func set_phase(new_phase: int) -> void:
	prompts.phase_changed(new_phase)


func show_death(dead_player: Player) -> void:
	death_overlay.visible = true
	death_title.text = "VOUS ÊTES MORT"
	death_score.text = "Ressources récoltées : %d bois / %d pierre      Éliminations : %d" % [
		dead_player.inventory.wood, dead_player.inventory.stone, dead_player.kills]
	craft_menu.close()


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	prompts.paint(player)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("craft_button"):
		craft_menu.toggle()
	elif event.is_action_pressed("cancel_button") and craft_menu.visible:
		craft_menu.close()


# --- boutons -----------------------------------------------------------------

func _on_attack_pressed() -> void:
	if player != null:
		player.attack()


func _on_action_pressed() -> void:
	if player == null:
		return
	if craft_menu.visible:
		craft_menu.close()
		return
	player.do_action()


func _on_cancel_pressed() -> void:
	if craft_menu.visible:
		craft_menu.close()
		return
	if player != null:
		player.cancel_action()
		prompts.hint("Action annulée.")


func _on_craft_pressed() -> void:
	craft_menu.toggle()


func _on_craft_done(_item: int) -> void:
	stats.refresh_from_player()


func _on_zoom_in() -> void: _zoom(1.15)
func _on_zoom_out() -> void: _zoom(1.0 / 1.15)


func _zoom(factor: float) -> void:
	if world != null:
		world.call("zoom_by", factor)


func _on_retry() -> void: _ask_world("restart_match")
func _on_menu() -> void: _ask_world("back_to_menu")


func _ask_world(method: String) -> void:
	if world != null:
		world.call(method)
