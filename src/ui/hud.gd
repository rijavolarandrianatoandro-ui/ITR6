class_name GameHud
extends CanvasLayer

## HUD tactile : joystick analogique virtuel (addon Virtual Joystick DX) en bas à
## gauche, boutons TIRER / ACTION / ANNULER / CRAFT, panneau de statistiques
## (HudStats), messages contextuels (HudPrompts), craft et écran de mort.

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
var sticks: HudSticks = null
var craft_bar: HudCraftBar = null
var zone_hud: HudZone = null
var buttons: HudButtons = null


func _ready() -> void:
	stats = HudStats.new()
	stats.setup(self)
	prompts = HudPrompts.new()
	prompts.setup(self)
	sticks = HudSticks.new()
	sticks.setup(self)
	craft_bar = HudCraftBar.new()
	craft_bar.setup(self)
	zone_hud = HudZone.new()
	zone_hud.setup(self)
	buttons = HudButtons.new()
	buttons.setup(self)
	retry_button.pressed.connect(_on_retry)
	menu_button.pressed.connect(_on_menu)
	death_overlay.visible = false


# --- liaison avec le monde et le joueur --------------------------------------

func bind_world(linked_world: Node) -> void:
	world = linked_world
	zone_hud.bind_world(linked_world as World)


func bind_player(linked_player: Player) -> void:
	player = linked_player
	craft_menu.bind_player(player)
	stats.bind(player)
	prompts.bind(player)
	sticks.bind_player(player)
	craft_bar.bind_player(player)
	zone_hud.bind_player(player)
	buttons.bind_player(player)
	death_overlay.visible = false


func set_status(text: String) -> void:
	prompts.set_status(text)


func set_phase(new_phase: int) -> void:
	prompts.phase_changed(new_phase)


func show_death(dead_player: Player) -> void:
	death_overlay.visible = true
	death_title.modulate = Color(1.0, 0.45, 0.4)
	death_title.text = "VOUS ÊTES MORT"
	death_score.text = "Ressources récoltées : %d bois / %d pierre      Éliminations : %d" % [
		dead_player.inventory.wood, dead_player.inventory.stone, dead_player.kills]
	craft_menu.close()


## Écran de fin de partie en cas de victoire (dernier survivant).
func show_victory(victor: Player) -> void:
	death_overlay.visible = true
	death_title.modulate = Color(0.55, 1.0, 0.6)
	death_title.text = "VICTOIRE !"
	death_score.text = "Dernier survivant — Éliminations : %d      Bois %d / Pierre %d" % [
		victor.kills, victor.inventory.wood, victor.inventory.stone]
	craft_menu.close()


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	prompts.paint(player)
	buttons.paint()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("craft_button"):
		craft_menu.toggle()
	elif event.is_action_pressed("cancel_button") and craft_menu.visible:
		craft_menu.close()


# --- boutons de fin de partie -----------------------------------------------

func _on_retry() -> void: _ask_world("restart_match")
func _on_menu() -> void: _ask_world("back_to_menu")


func _ask_world(method: String) -> void:
	if world != null:
		world.call(method)
