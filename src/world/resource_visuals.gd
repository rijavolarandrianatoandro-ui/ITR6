class_name ResourceVisuals
extends RefCounted

## Habillage graphique d'une ressource : polygones (corps, tronc/éclat, contour),
## barre de vie et flash rouge quand elle est frappée.
## Responsabilité unique : aucune logique de dégâts ni de butin ici.

const HEALTH_BAR_WIDTH: float = 30.0
const HEALTH_BAR_HEIGHT: float = 4.0
const FLASH_SPEED: float = 4.0

var _actor: InteractableResource = null
var _body: Polygon2D = null
var _detail: Polygon2D = null
var _outline: Line2D = null
var _shape: CollisionShape2D = null
var _health_bar: Node2D = null
var _soft_shadow: Sprite2D = null
var _health_fill: ColorRect = null
var _name_label: Label = null
var _flash: float = 0.0


## Récupère les nœuds de la scène (appelé dans _ready de la ressource).
func setup(actor: InteractableResource) -> void:
	_actor = actor
	_body = actor.get_node_or_null("Body") as Polygon2D
	_detail = actor.get_node_or_null("Detail") as Polygon2D
	_outline = actor.get_node_or_null("Outline") as Line2D
	_shape = actor.get_node_or_null("CollisionShape2D") as CollisionShape2D
	_health_bar = actor.get_node_or_null("HealthBar") as Node2D
	_name_label = actor.get_node_or_null("NameLabel") as Label
	Oblique.upright(_health_bar)
	Oblique.upright(_name_label)
	if _health_bar != null:
		_health_fill = _health_bar.get_node_or_null("Fill") as ColorRect


## Applique la forme et les couleurs du type (arbre ou rocher).
func apply_kind(kind: int) -> void:
	if _actor == null:
		return
	var data: Dictionary = _actor.data()
	var half: float = float(data["size"]) * 0.5
	var square: PackedVector2Array = PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half),
		Vector2(half, half), Vector2(-half, half),
	])
	if _body != null:
		_body.polygon = square
		_body.color = data["color"]
		Oblique.upright(_body)
	if _soft_shadow == null and _actor != null:
		_soft_shadow = SoftShadow.attach(_actor, half + 4.0)
	if _outline != null:
		_outline.points = square
		_outline.closed = true
		_outline.default_color = Color(0.0, 0.0, 0.0, 0.45)
		Oblique.upright(_outline)
	if _detail != null:
		_detail.visible = true
		_detail.polygon = _detail_shape(kind, half)
		_detail.color = data["detail"]
		Oblique.upright(_detail)
	if _shape != null:
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(half * 2.0, half * 2.0)
		_shape.shape = rect
	if _name_label != null:
		_name_label.text = _actor.display_name()
		_name_label.visible = false
	if _health_bar != null:
		_health_bar.visible = false
	update_health_bar()


## Tronc brun pour l'arbre, éclat clair pour le rocher.
func _detail_shape(kind: int, half: float) -> PackedVector2Array:
	if kind == InteractableResource.Kind.TREE:
		return PackedVector2Array([
			Vector2(-4.0, half - 2.0), Vector2(4.0, half - 2.0),
			Vector2(4.0, half + 6.0), Vector2(-4.0, half + 6.0),
		])
	return PackedVector2Array([
		Vector2(-6.0, -2.0), Vector2(2.0, -8.0), Vector2(8.0, 0.0), Vector2(0.0, 7.0),
	])


func update_health_bar() -> void:
	if _actor == null or _health_fill == null:
		return
	var ratio: float = clampf(_actor.health / maxf(_actor.max_hp, 1.0), 0.0, 1.0)
	_health_fill.size = Vector2(HEALTH_BAR_WIDTH * ratio, HEALTH_BAR_HEIGHT)
	_health_fill.color = Color(1.0, 0.45, 0.25).lerp(Color(1.0, 0.85, 0.3), ratio)


## Déclenche le flash du coup reçu.
func hit() -> void:
	_flash = 1.0


## À appeler depuis _process : fait retomber le flash.
func process_flash(delta: float) -> void:
	if _actor == null or _flash <= 0.0:
		return
	_flash = maxf(_flash - delta * FLASH_SPEED, 0.0)
	_actor.modulate = Color(1.0 + _flash * 0.9, 1.0 + _flash * 0.9, 1.0 + _flash * 0.9)
