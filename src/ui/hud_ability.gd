class_name HudAbility
extends RefCounted

## Boutons de capacité en haut à droite (et MUR pour l'Ingénieur) : ils affichent le
## nom de la capacité, se grisent pendant le temps de recharge et annoncent les
## secondes restantes. Un appui déclenche la capacité tout de suite.
## Responsabilité unique : ces boutons, aucune règle de jeu.

const SIZE: Vector2 = Vector2(190.0, 42.0)
const WALL_SIZE: Vector2 = Vector2(125.0, 42.0)
const READY_BORDER: Color = Color(0.45, 1.0, 0.5, 0.95)
const COOL_BORDER: Color = Color(0.4, 0.42, 0.5, 0.5)
const DIM: Color = Color(0.62, 0.64, 0.7)

var _root: GameHud = null
var _buttons: Array[Button] = []
var _player: Player = null


func setup(hud: GameHud) -> void:
	_root = hud


func bind_player(player: Player) -> void:
	_player = player
	if player == null or player.ability == null:
		return
	_add(0, main_rect())
	if player.ability.secondary >= 0:
		_add(1, wall_rect())
	refresh()


func main_rect() -> Rect2:
	return Rect2(Vector2(-340.0, 16.0), SIZE)


func wall_rect() -> Rect2:
	return Rect2(Vector2(-340.0, 66.0), WALL_SIZE)


func _add(slot: int, rect: Rect2) -> void:
	var button: Button = Button.new()
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.offset_left = rect.position.x
	button.offset_right = rect.position.x + rect.size.x
	button.offset_top = rect.position.y
	button.offset_bottom = rect.position.y + rect.size.y
	button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_stylebox_override("normal", _frame())
	button.add_theme_stylebox_override("hover", _frame())
	button.add_theme_stylebox_override("pressed", _frame())
	button.pressed.connect(_on_pressed.bind(slot))
	_root.add_child(button)
	_buttons.append(button)


## Nom de la capacité, ou secondes restantes ; bordure verte dès que c'est prêt.
func refresh() -> void:
	if _player == null or _player.ability == null:
		return
	for slot: int in _buttons.size():
		var kind: int = _player.ability.kind_at(slot)
		var button: Button = _buttons[slot]
		var left: float = _player.ability.remaining(kind)
		button.text = PlayerAbility.label(kind)
		if left <= 0.0:
			button.modulate = Color.WHITE
			_border(button, READY_BORDER)
		else:
			button.text = "%s  %d s" % [PlayerAbility.label(kind), int(ceil(left))]
			button.modulate = DIM
			_border(button, COOL_BORDER)


func _border(button: Button, color: Color) -> void:
	var style: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
	if style != null:
		style.border_color = color


func _frame() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.12, 0.16, 0.72)
	style.border_color = COOL_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style


func _on_pressed(slot: int) -> void:
	if _player != null:
		_player.cast_ability(slot)
	refresh()
