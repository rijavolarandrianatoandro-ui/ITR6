class_name CraftIcons
extends RefCounted

## Icônes géométriques de la barre de craft (aucun asset externe) : lance, arc, bouclier.
## Responsabilité unique : dessiner ces trois pictogrammes, centrés sur leur origine.

const WIDTH: float = 3.5


## Construit l'icône de l'objet demandé (Node2D centré).
static func build(item: int) -> Node2D:
	var icon: Node2D = Node2D.new()
	icon.name = "Icon"
	match item:
		Crafting.Item.SPEAR:
			_add_spear(icon)
		Crafting.Item.BOW:
			_add_bow(icon)
		_:
			_add_shield(icon)
	return icon


## Lance : hampe brune, pointe claire.
static func _add_spear(icon: Node2D) -> void:
	icon.add_child(_line(PackedVector2Array([Vector2(-15.0, 11.0), Vector2(11.0, -10.0)]),
		WIDTH, Color(0.6, 0.42, 0.2)))
	var tip: Polygon2D = Polygon2D.new()
	tip.polygon = PackedVector2Array([
		Vector2(18.0, -15.0), Vector2(8.0, -14.0), Vector2(11.0, -4.0)])
	tip.color = Color(0.95, 0.92, 0.82)
	icon.add_child(tip)


## Arc : corde, arc de cercle et flèche.
static func _add_bow(icon: Node2D) -> void:
	var arc: PackedVector2Array = PackedVector2Array()
	for i: int in 9:
		var t: float = -1.0 + float(i) * 0.25
		arc.append(Vector2(t * 11.0, 14.0 * sqrt(maxf(1.0 - t * t, 0.0)) - 3.0))
	icon.add_child(_line(arc, WIDTH, Color(0.9, 0.75, 0.35)))
	icon.add_child(_line(PackedVector2Array([Vector2(-11.0, -3.0), Vector2(11.0, -3.0)]),
		1.5, Color(0.92, 0.92, 0.95, 0.85)))
	icon.add_child(_line(PackedVector2Array([Vector2(-14.0, -3.0), Vector2(14.0, -3.0)]),
		1.5, Color(0.95, 0.9, 0.7, 0.55)))


## Bouclier : hexagone bordé avec un cœur clair.
static func _add_shield(icon: Node2D) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 6:
		var angle: float = TAU * float(i) / 6.0 - PI * 0.5
		points.append(Vector2(cos(angle), sin(angle)) * 13.0)
	var body: Polygon2D = Polygon2D.new()
	body.polygon = points
	body.color = Color(0.45, 0.6, 0.85)
	icon.add_child(body)
	var closed: PackedVector2Array = PackedVector2Array(points)
	closed.append(points[0])
	icon.add_child(_line(closed, 2.0, Color(0.85, 0.92, 1.0, 0.9)))
	var core: Polygon2D = Polygon2D.new()
	core.polygon = PackedVector2Array([
		Vector2(0.0, -7.0), Vector2(5.0, 0.0), Vector2(0.0, 7.0), Vector2(-5.0, 0.0)])
	core.color = Color(0.78, 0.9, 1.0, 0.9)
	icon.add_child(core)


static func _line(points: PackedVector2Array, width: float, color: Color) -> Line2D:
	var line: Line2D = Line2D.new()
	line.points = points
	line.width = width
	line.default_color = color
	line.antialiased = true
	return line
