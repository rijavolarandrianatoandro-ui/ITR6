class_name Prototype3DPlayUi
extends Control

## Commandes tactiles du mode « Jouer » : le joystick virtuel en bas à gauche et
## les quatre boutons ronds en bas à droite, dans l'esprit de la référence
## (cercles translucides, lettre ou numéro au centre) :
##   A : action contextuelle et confirmation
##   1 : attaque (mêlée ou tir, selon l'arme)
##   2 : capacité de l'avatar
##   S : super pouvoir, verrouillé tant que le niveau requis n'est pas atteint
## Le joystick pilote directement les actions « move_* » du projet : le clavier
## reste donc utilisable sur PC.

signal action_pressed()
signal attack_pressed()
signal special_pressed()
signal fist_pressed()
signal super_pressed()
signal jump_pressed()
signal jump_released()
signal return_to_god_pressed()

const JOYSTICK_RADIUS: float = 86.0
## Le doigt n'est pas précis : la zone qui saisit le joystick est bien plus large
## que le cercle dessiné (le centre reste le même, donc le dessin ne bouge pas).
const JOYSTICK_CAPTURE: float = 2.9
const JOYSTICK_MARGIN: float = 26.0
const A_SIZE: float = 76.0
const BUTTON_SIZE: float = 68.0
const SUPER_SIZE: float = 74.0
const CLUSTER_MARGIN: float = 24.0
const BUTTON_GAP: float = 14.0

var joystick: VirtualJoystickDX = null
var action_button: Prototype3DRoundButton = null
var attack_button: Prototype3DRoundButton = null
var fist_button: Prototype3DRoundButton = null
var special_button: Prototype3DRoundButton = null

var jump_button: Prototype3DRoundButton = null
var god_button: Prototype3DRoundButton = null

var _region: Rect2 = Rect2()


func setup() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_joystick()
	action_button = _make_button("A", Color(0.12, 0.34, 0.4, 0.78), A_SIZE)
	attack_button = _make_button("1", Color(0.42, 0.18, 0.16, 0.78), BUTTON_SIZE)
	fist_button = _make_button("👊", Color(0.55, 0.28, 0.1, 0.82), BUTTON_SIZE)
	special_button = _make_button("2", Color(0.34, 0.2, 0.44, 0.78), BUTTON_SIZE)
	jump_button = _make_button("JUMP", Color(0.14, 0.34, 0.24, 0.84), BUTTON_SIZE)
	god_button = _make_button("X", Color(0.28, 0.25, 0.18, 0.84), BUTTON_SIZE)
	action_button.pressed.connect(func() -> void: action_pressed.emit())
	attack_button.pressed.connect(func() -> void: attack_pressed.emit())
	fist_button.pressed.connect(func() -> void: fist_pressed.emit())
	special_button.pressed.connect(func() -> void: special_pressed.emit())
	jump_button.button_down.connect(func() -> void: jump_pressed.emit())
	jump_button.button_up.connect(func() -> void: jump_released.emit())
	god_button.pressed.connect(func() -> void: return_to_god_pressed.emit())
	get_viewport().size_changed.connect(place)
	place()


## Le joystick occupe le quart bas-gauche : n'importe quel appui y pilote le héros.
func _build_joystick() -> void:
	joystick = VirtualJoystickDX.new()
	joystick.joystick_radius = JOYSTICK_RADIUS
	joystick.thumb_radius = JOYSTICK_RADIUS * 0.38
	joystick.auto_hide_on_physical_input = false
	joystick.auto_show_on_touch = false
	joystick.debug_show_region = false
	joystick.debug_deadzone = false
	# On n'utilise pas la « zone active » de l'addon (elle se borne à la taille de
	# référence du projet et ne suit pas les écrans larges) : l'appui doit
	# commencer sur le joystick, puis le doigt peut s'éloigner librement.
	joystick.use_active_region = false
	joystick.action_left = &"move_left"
	joystick.action_right = &"move_right"
	joystick.action_up = &"move_up"
	joystick.action_down = &"move_down"
	joystick.custom_minimum_size = Vector2.ONE * (JOYSTICK_RADIUS * JOYSTICK_CAPTURE)
	joystick.size = joystick.custom_minimum_size
	add_child(joystick)


func _make_button(glyph: String, tint: Color, button_size: float) -> Prototype3DRoundButton:
	var button: Prototype3DRoundButton = Prototype3DRoundButton.new()
	add_child(button)
	button.configure(glyph, "", tint, button_size)
	return button


## Replace le joystick et le groupe de boutons selon la taille de l'écran.
func place() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	joystick.size = Vector2.ONE * (JOYSTICK_RADIUS * JOYSTICK_CAPTURE)
	var base: Vector2 = Vector2(JOYSTICK_MARGIN + JOYSTICK_RADIUS,
		screen.y - JOYSTICK_MARGIN - JOYSTICK_RADIUS)
	joystick.position = base - joystick.size * 0.5
	# Quart bas-gauche réservé au joystick : il ne fait pas tourner la caméra.
	_region = Rect2(0.0, screen.y * 0.45, screen.x * 0.5, screen.y * 0.55)

	var anchor: Vector2 = Vector2(screen.x - CLUSTER_MARGIN - A_SIZE * 0.5,
		screen.y - CLUSTER_MARGIN - A_SIZE * 0.5)
	action_button.position = anchor - Vector2.ONE * A_SIZE * 0.5
	# Organisation en croix autour de A, avec un intervalle visible entre les cercles.
	attack_button.position = anchor + Vector2(-A_SIZE * 0.5 - BUTTON_GAP - BUTTON_SIZE,
		-BUTTON_SIZE * 0.5)
	special_button.position = anchor + Vector2(-BUTTON_SIZE * 0.5,
		-A_SIZE * 0.5 - BUTTON_GAP - BUTTON_SIZE)
	# Bouton poing : au-dessus du saut (plus haut), aligné sur la rangée du super, sans chevauchement.
	fist_button.position = anchor + Vector2(
		-A_SIZE * 0.5 - BUTTON_GAP - BUTTON_SIZE - BUTTON_GAP - BUTTON_SIZE,
		-A_SIZE * 0.5 - BUTTON_GAP - SUPER_SIZE)
	# Le saut rejoint le cluster d'action, à gauche du bouton 1 (visible, sans chevauchement).
	jump_button.position = anchor + Vector2(
		-A_SIZE * 0.5 - BUTTON_GAP - BUTTON_SIZE - BUTTON_GAP - BUTTON_SIZE,
		-BUTTON_SIZE * 0.5)
	god_button.position = Vector2(screen.x - CLUSTER_MARGIN - BUTTON_SIZE, CLUSTER_MARGIN + 52.0)


## Zone qui ne doit pas servir à faire tourner la caméra (joystick et boutons).
func blocks_pointer(at: Vector2) -> bool:
	if not visible:
		return false
	if _region.has_point(at) or joystick.get_global_rect().has_point(at):
		return true
	for button: Prototype3DRoundButton in [action_button, attack_button, fist_button, special_button, jump_button, god_button]:
		if button != null and button.visible and button.get_global_rect().has_point(at):
			return true
	return false



## Met à jour l'état visuel des boutons d'action selon l'énergie disponible.
func set_energy_state(energy: float, cost_attack: float, cost_ability: float, cost_super: float, super_locked: bool) -> void:
	if attack_button != null:
		attack_button.modulate = Color(0.6, 0.6, 0.65, 1.0) if energy < cost_attack else Color.WHITE
	if fist_button != null:
		fist_button.modulate = Color(0.6, 0.6, 0.65, 1.0) if energy < cost_attack else Color.WHITE
	if special_button != null:
		special_button.modulate = Color(0.6, 0.6, 0.65, 1.0) if energy < cost_ability else Color.WHITE
