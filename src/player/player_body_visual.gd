class_name PlayerBodyVisual
extends RefCounted

## Géométrie du corps d'un personnage : polygone du clan (triangle pour un bot), contour,
## viseur et anneau de bouclier, plus les états visuels (protection, mort).
## Responsabilité unique : construire et colorer ces quatre formes.

const RING_SEGMENTS: int = 16
const OUTLINE_COLOR: Color = Color(0.05, 0.05, 0.08, 0.85)
const PROTECT_COLOR: Color = Color(0.65, 0.95, 1.0, 0.95)
const DEAD_COLOR: Color = Color(0.4, 0.4, 0.45, 0.6)

var _body: Polygon2D = null
var _outline: Line2D = null
var _shield: Line2D = null
var _arrow: Polygon2D = null


## Récupère les noeuds : le corps dans le dessin, le viseur dans le repère de visée.
func setup(root: Node2D, rig: Node2D) -> void:
	if root == null:
		return
	_body = root.get_node_or_null("Body") as Polygon2D
	_outline = root.get_node_or_null("Outline") as Line2D
	_shield = root.get_node_or_null("ShieldRing") as Line2D
	if rig != null:
		_arrow = rig.get_node_or_null("AimArrow") as Polygon2D


## Redessine tout selon la forme du clan et les couleurs demandées.
func refresh(shape: int, radius: float, body_color: Color, accent: Color) -> void:
	if _body == null:
		return
	var points: PackedVector2Array = ClanData.shape_points(shape, radius)
	_body.polygon = points
	_body.color = body_color
	var closed: PackedVector2Array = PackedVector2Array(points)
	if points.size() > 0:
		closed.append(points[0])
	_outline.points = closed
	_outline.default_color = OUTLINE_COLOR
	if _arrow != null:
		_arrow.polygon = PackedVector2Array([
			Vector2(radius + 8.0, 0.0), Vector2(radius - 1.0, -5.0), Vector2(radius - 1.0, 5.0)])
		_arrow.color = accent
	if _shield == null:
		return
	var ring: PackedVector2Array = PackedVector2Array()
	for index: int in RING_SEGMENTS:
		var angle: float = TAU * float(index) / float(RING_SEGMENTS)
		ring.append(Vector2(cos(angle), sin(angle)) * (radius + 7.0))
	_shield.points = ring
	_shield.closed = true
	_shield.width = 3.0
	_shield.default_color = Color(0.5, 0.82, 1.0, 0.95)


## Halo de protection au largage : le contour s'épaissit et passe en cyan.
func set_protected(value: bool) -> void:
	if _outline == null:
		return
	_outline.default_color = PROTECT_COLOR if value else OUTLINE_COLOR
	_outline.width = 3.5 if value else 2.0


func set_shield_visible(value: bool) -> void:
	if _shield != null:
		_shield.visible = value


## Mort : corps grisé translucide, viseur et bouclier éteints.
func show_dead() -> void:
	if _body != null:
		_body.color = DEAD_COLOR
	if _arrow != null:
		_arrow.visible = false
	if _shield != null:
		_shield.visible = false
