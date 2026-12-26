class_name Prototype3DRoundButton
extends Button

## Bouton rond translucide du HUD tactile, dans l'esprit de la référence :
## cercle sombre à liseré clair, gros symbole au centre, badge numéroté dans le
## coin et état verrouillé (cadenas + niveau requis). Aucune image : tout est
## dessiné avec des StyleBox et des Labels.

const BORDER: int = 2

var diameter: float = 78.0

var _badge: Label = null
var _glyph: String = ""
var _base: Color = Color(0.1, 0.12, 0.18, 0.72)


func configure(glyph: String, badge: String, tint: Color, diameter_px: float) -> void:
	_glyph = glyph
	_base = tint
	diameter = diameter_px
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(diameter_px, diameter_px)
	size = Vector2(diameter_px, diameter_px)
	text = glyph
	clip_text = true
	add_theme_font_size_override("font_size", int(diameter_px * 0.4))
	add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, _style(state))
	if not badge.is_empty():
		_badge = Label.new()
		_badge.text = badge
		_badge.add_theme_font_size_override("font_size", 12)
		_badge.add_theme_color_override("font_color", Color(1, 0.95, 0.8, 0.95))
		_badge.position = Vector2(diameter_px * 0.06, -6.0)
		_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_badge)


func set_badge(badge_text: String) -> void:
	if _badge != null:
		_badge.text = badge_text


## Verrouille le bouton et/ou remplace son texte (condition ou temps de recharge).
func set_locked(locked: bool, reason: String = "") -> void:
	modulate = Color(0.55, 0.58, 0.66, 1.0) if locked else Color.WHITE
	text = reason if not reason.is_empty() else _glyph
	# Le texte d'état (« Niv.4 », « 12 s ») est plus long que le symbole : on le
	# réduit pour qu'il tienne dans le cercle.
	add_theme_font_size_override("font_size",
		int(diameter * (0.26 if not reason.is_empty() else 0.4)))


func _style(state: String) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	var radius: int = int(diameter * 0.5)
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.border_width_left = BORDER
	box.border_width_right = BORDER
	box.border_width_top = BORDER
	box.border_width_bottom = BORDER
	box.border_color = Color(1, 1, 1, 0.5)
	box.bg_color = _base
	if state == "pressed":
		box.bg_color = Color(_base.r + 0.25, _base.g + 0.25, _base.b + 0.25, minf(_base.a + 0.2, 1.0))
	elif state == "hover":
		box.bg_color = Color(_base.r + 0.12, _base.g + 0.12, _base.b + 0.12, _base.a)
	elif state == "disabled":
		box.bg_color = Color(0.1, 0.11, 0.14, 0.5)
	return box
