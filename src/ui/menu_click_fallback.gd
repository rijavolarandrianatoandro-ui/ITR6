class_name MenuClickFallback
extends RefCounted

## Filet de sécurité des clics de menu : sur certaines configurations (fenêtre de
## jeu réintégrée dans l'éditeur, jeu sans focus), le bouton ne reçoit jamais
## l'appui et rien ne se passe. On refait donc le travail du clic nous-mêmes, avant
## l'interface : appui puis relâchement sur le même contrôle — et on consomme
## l'évènement, si bien que l'interface, quand elle fonctionne, n'agit jamais en
## double.
##
## Responsabilité unique : transformer un appui en « appuyé » sur un bouton du
## menu (et déplacer un curseur, faute d'interface).

const PRESS_TINT: Color = Color(1.25, 1.25, 1.25)

var root: Control = null

var _pressed: Control = null
var _saved_tint: Color = Color.WHITE
var _dragging: Range = null


func setup(owner: Control) -> void:
	root = owner


## Traite un évènement d'entrée ; renvoie vrai s'il a été pris en charge.
func handle(event: InputEvent) -> bool:
	var at: Vector2 = Vector2.INF
	var pressed: bool = false
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.button_index != MOUSE_BUTTON_LEFT:
			return false
		at = click.position
		pressed = click.pressed
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		at = touch.position
		pressed = touch.pressed
	elif event is InputEventMouseMotion:
		return _drag((event as InputEventMouseMotion).position)
	elif event is InputEventScreenDrag:
		return _drag((event as InputEventScreenDrag).position)
	else:
		return false
	return _press(at) if pressed else _release(at)


func _press(at: Vector2) -> bool:
	_dragging = _range_at(at)
	if _dragging != null:
		_set_range(_dragging, at)
		return true
	_pressed = _button_at(at)
	if _pressed == null:
		return false
	_saved_tint = _pressed.modulate
	_pressed.modulate = PRESS_TINT
	return true


func _release(at: Vector2) -> bool:
	if _dragging != null:
		_dragging = null
		return true
	if _pressed == null:
		return false
	var target: Control = _button_at(at)
	var clicked: Control = _pressed
	_pressed = null
	clicked.modulate = _saved_tint
	if target == clicked:
		(clicked as Button).pressed.emit()
	return true


func _drag(at: Vector2) -> bool:
	if _dragging == null:
		return false
	_set_range(_dragging, at)
	return true


## Bouton visible sous une position : le plus haut de l'arbre gagne.
func _button_at(at: Vector2) -> Button:
	var found: Button = null
	for node: Node in root.find_children("*", "Button", true, false):
		var candidate: Button = node as Button
		if _reaches(candidate, at):
			found = candidate
	return found


func _range_at(at: Vector2) -> Range:
	for node: Node in root.find_children("*", "Range", true, false):
		var candidate: Range = node as Range
		if _reaches(candidate, at):
			return candidate
	for node: Node in root.find_children("*", "OptionButton", true, false):
		var option: OptionButton = node as OptionButton
		if _reaches(option, at):
			var current: int = option.get_selected_id()
			var ids: Array[int] = []
			for index: int in option.item_count:
				ids.append(option.get_item_id(index))
			var next_index: int = ids.find(current) + 1
			if next_index >= ids.size():
				next_index = 0
			option.select(next_index)
			option.item_selected.emit(next_index)
			return null
	return null


func _reaches(control: Control, at: Vector2) -> bool:
	return control != null and control.visible \
		and control.mouse_filter != Control.MOUSE_FILTER_IGNORE \
		and control.get_global_rect().has_point(at)


## Place un curseur (nombre de bots) d'après l'abscisse du clic ou du glissement.
func _set_range(slider: Range, at: Vector2) -> void:
	var rect: Rect2 = slider.get_global_rect()
	var ratio: float = clampf((at.x - rect.position.x) / maxf(rect.size.x, 1.0), 0.0, 1.0)
	slider.value = slider.min_value + ratio * (slider.max_value - slider.min_value)
