class_name HudCraftBar
extends RefCounted

## Barre de craft rapide : trois icônes toujours à l'écran qui s'allument dès que les
## ressources suffisent. Un appui fabrique l'objet tout de suite, sans ouvrir de
## panneau : le joueur peut continuer à courir pendant qu'il s'équipe.
## Responsabilité unique : cette barre (état des icônes, coût, craft direct).

const ITEMS: Array[int] = [Crafting.Item.SPEAR, Crafting.Item.BOW, Crafting.Item.SHIELD]
const SLOT: Vector2 = Vector2(60.0, 60.0)
const SEPARATION: int = 6
const MARGIN: float = 12.0
const TOP: float = 66.0
const DIM: Color = Color(0.5, 0.5, 0.58, 1.0)
const OWNED_BORDER: Color = Color(1.0, 0.88, 0.5, 0.95)
const READY_BORDER: Color = Color(0.6, 1.0, 0.7, 0.85)

var _hud: GameHud = null
var _row: HBoxContainer = null
var _buttons: Array[Button] = []
var _costs: Array[Label] = []
var _player: Player = null


func setup(hud: GameHud) -> void:
	_hud = hud
	_row = HBoxContainer.new()
	_row.name = "CraftBar"
	_row.add_theme_constant_override("separation", SEPARATION)
	hud.add_child(_row)
	for item: int in ITEMS:
		_row.add_child(_make_slot(item))
	place()
	hud.get_viewport().size_changed.connect(place)


## Barre alignée en haut à droite, sous les boutons de zoom.
func place() -> void:
	if _row == null or _hud == null:
		return
	_row.size = Vector2(float(ITEMS.size()) * (SLOT.x + float(SEPARATION)), SLOT.y)
	_row.position = Vector2(
		_hud.get_viewport().get_visible_rect().size.x - _row.size.x - MARGIN, TOP)


func bind_player(player: Player) -> void:
	_player = player
	player.inventory_changed.connect(_on_inventory_changed)
	player.weapon_changed.connect(_on_weapon_changed)
	refresh()


func refresh() -> void:
	for index: int in _buttons.size():
		var item: int = ITEMS[index]
		var affordable: bool = _player != null and _player.inventory.can_afford(item)
		_paint(index, item, affordable, CraftBarInfo.is_owned(_player, item))


## Allume l'icône quand c'est payable, l'éteint sinon, cerne l'équipement en cours.
func _paint(index: int, item: int, affordable: bool, owned: bool) -> void:
	var button: Button = _buttons[index]
	button.modulate = Color.WHITE if affordable else DIM
	var style: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
	if style != null:
		if owned:
			style.border_color = OWNED_BORDER
		elif affordable:
			style.border_color = READY_BORDER
		else:
			style.border_color = Color(0.0, 0.0, 0.0, 0.0)
	if _player != null:
		_costs[index].text = CraftBarInfo.cost_text(_player, item)
		_costs[index].modulate = Color(0.88, 0.92, 1.0) if affordable else Color(0.6, 0.6, 0.66)
	button.tooltip_text = "%s — %s (%s)" % [Crafting.item_name(item),
		Crafting.item_description(item), CraftBarInfo.cost_text(_player, item)]


## Un emplacement : cadre arrondi, icône géométrique, coût en bois (+ pierre).
func _make_slot(item: int) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = SLOT
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", _frame())
	button.add_theme_stylebox_override("hover", _frame())
	button.add_theme_stylebox_override("pressed", _frame())
	button.pressed.connect(_on_slot_pressed.bind(item))
	var icon: Node2D = CraftIcons.build(item)
	icon.position = SLOT * 0.5 - Vector2(0.0, 7.0)
	button.add_child(icon)
	var cost: Label = Label.new()
	cost.add_theme_font_size_override("font_size", 11)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost.position = Vector2(0.0, SLOT.y - 18.0)
	cost.size = Vector2(SLOT.x, 16.0)
	button.add_child(cost)
	_buttons.append(button)
	_costs.append(cost)
	return button


func _frame() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.1, 0.14, 0.8)
	style.set_corner_radius_all(14)
	style.set_border_width_all(2)
	style.border_color = Color(0.0, 0.0, 0.0, 0.0)
	return style


## Un appui fabrique immédiatement : flash vert si c'est fait, rouge sinon.
func _on_slot_pressed(item: int) -> void:
	if _player == null:
		return
	var done: bool = _player.craft(item)
	_flash(item, Color(0.6, 1.0, 0.65) if done else Color(1.0, 0.5, 0.45))
	refresh()


func _flash(item: int, color: Color) -> void:
	var index: int = ITEMS.find(item)
	if index < 0 or _hud == null:
		return
	var button: Button = _buttons[index]
	button.self_modulate = color
	var tween: Tween = _hud.create_tween()
	tween.tween_property(button, "self_modulate", Color.WHITE, 0.35)


func _on_inventory_changed(_wood: int, _stone: int) -> void:
	refresh()


func _on_weapon_changed(_weapon: int) -> void:
	refresh()
