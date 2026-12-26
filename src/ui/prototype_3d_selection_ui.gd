class_name Prototype3DSelectionUi
extends Control

## Les deux boutons qui apparaissent quand on touche son personnage :
## « Controler » (il ira là où on touche la carte) et « Jouer » (joystick et
## boutons), plus une croix pour refermer. Ils suivent le personnage à l'écran.

signal chosen(mode: int)
signal dismissed()

const DIAMETER: float = 72.0
const GAP: float = 10.0
const OFFSET: Vector2 = Vector2(96.0, -36.0)
const MARGIN: float = 14.0

var _control: Prototype3DRoundButton = null
var _play: Prototype3DRoundButton = null
var _close: Prototype3DRoundButton = null


func setup() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_control = _make("Controler", "C", Color(0.16, 0.34, 0.5, 0.8))
	_play = _make("Jouer", "J", Color(0.18, 0.44, 0.3, 0.8))
	_close = _make("✕", "", Color(0.34, 0.16, 0.18, 0.8), DIAMETER * 0.62)
	_control.pressed.connect(_on_control)
	_play.pressed.connect(_on_play)
	_close.pressed.connect(func() -> void: dismissed.emit())


func _make(label: String, badge: String, tint: Color, diameter: float = DIAMETER) -> Prototype3DRoundButton:
	var button: Prototype3DRoundButton = Prototype3DRoundButton.new()
	add_child(button)
	button.configure(label, badge, tint, diameter)
	button.add_theme_font_size_override("font_size", int(diameter * (0.22 if diameter >= DIAMETER else 0.4)))
	button.visible = false
	return button


func show_at(screen: Vector2, viewport: Vector2) -> void:
	var column: float = OFFSET.x
	var row: float = OFFSET.y
	var wanted: Vector2 = screen + Vector2(column, row)
	if wanted.x + DIAMETER > viewport.x - MARGIN:
		wanted.x = screen.x - column - DIAMETER
	wanted.x = clampf(wanted.x, MARGIN, maxf(viewport.x - DIAMETER - MARGIN, MARGIN))
	wanted.y = clampf(wanted.y, MARGIN, maxf(viewport.y - DIAMETER - MARGIN, MARGIN))
	_control.position = wanted
	_play.position = wanted + Vector2(0.0, DIAMETER + GAP)
	_close.position = wanted + Vector2(-DIAMETER * 0.62 - GAP, 0.0)
	for button: Prototype3DRoundButton in [_control, _play, _close]:
		button.visible = true


func hide_buttons() -> void:
	for button: Prototype3DRoundButton in [_control, _play, _close]:
		button.visible = false


func is_shown() -> bool:
	return _control != null and _control.visible


## Zone occupée par les boutons visibles (pour ne pas tourner la caméra dessus).
func blocks_pointer(at: Vector2) -> bool:
	if not is_shown():
		return false
	for button: Prototype3DRoundButton in [_control, _play, _close]:
		if button != null and button.visible and button.get_global_rect().has_point(at):
			return true
	return false


func _on_control() -> void:
	chosen.emit(Prototype3DControl.Mode.TAP)


func _on_play() -> void:
	chosen.emit(Prototype3DControl.Mode.PLAY)
