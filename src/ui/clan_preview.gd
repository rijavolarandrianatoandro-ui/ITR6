class_name ClanPreview
extends RefCounted

## Aperçu du clan choisi dans le menu : forme géométrique, contour, nom,
## statistiques et description, plus la surbrillance du bouton du clan.
## Responsabilité unique : ce retour visuel, aucun lancement de partie ici.

const PREVIEW_RADIUS: float = 46.0
const ACTIVE: Color = Color(1, 1, 1, 1)
const DIM: Color = Color(0.66, 0.66, 0.72)
const CLAN_COUNT: int = 3

var _buttons: Array[Button] = []
var _shape: Polygon2D = null
var _outline: Line2D = null
var _name_label: Label = null
var _stats_label: Label = null
var _info_label: Label = null


func setup(menu: Control) -> void:
	for index: int in CLAN_COUNT:
		var button: Button = menu.get_node_or_null("ClanButton%d" % index) as Button
		if button != null:
			_buttons.append(button)
	_shape = menu.get_node_or_null("PreviewBg/PreviewShape") as Polygon2D
	_outline = menu.get_node_or_null("PreviewBg/PreviewOutline") as Line2D
	_name_label = menu.get_node_or_null("PreviewBg/PreviewName") as Label
	_stats_label = menu.get_node_or_null("PreviewBg/PreviewStats") as Label
	_info_label = menu.get_node_or_null("ClanInfo") as Label


## Met en avant le clan choisi et redessine son aperçu.
func select(clan: int) -> void:
	for index: int in _buttons.size():
		var active: bool = index == clan
		var button: Button = _buttons[index]
		button.modulate = ACTIVE if active else DIM
		button.text = "%s %s" % ["●" if active else "○", ClanData.display_name(index)]
		var swatch: ColorRect = button.get_node_or_null("Swatch") as ColorRect
		if swatch != null:
			swatch.color = ClanData.body_color(index)
	var points: PackedVector2Array = ClanData.shape_points(clan, PREVIEW_RADIUS)
	if _shape != null:
		_shape.polygon = points
		_shape.color = ClanData.body_color(clan)
	if _outline != null:
		var closed: PackedVector2Array = PackedVector2Array(points)
		if closed.size() > 0:
			closed.append(closed[0])
		_outline.points = closed
		_outline.default_color = ClanData.accent_color(clan)
	if _name_label != null:
		_name_label.text = ClanData.display_name(clan)
	if _stats_label != null:
		_stats_label.text = ClanData.summary(clan)
	if _info_label != null:
		_info_label.text = ClanData.description(clan)
