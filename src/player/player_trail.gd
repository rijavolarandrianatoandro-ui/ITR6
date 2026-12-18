class_name PlayerTrail
extends RefCounted

## Traînée de mouvement : une ligne qui suit les dernières positions du personnage et
## s'efface vers l'arrière, colorée par le clan.
## Responsabilité unique : mémoriser les positions et dessiner la traînée.

const POINTS: int = 14
const SAMPLE_INTERVAL: float = 0.035
const WIDTH: float = 7.0
const MIN_SPEED: float = 30.0

var _actor: Player = null
var _line: Line2D = null
var _gradient: Gradient = null
var _timer: float = 0.0


func _init(actor: Player) -> void:
	_actor = actor


## Crée la ligne derrière le personnage (jamais devant : z_index négatif).
func setup(accent: Color) -> void:
	_line = Line2D.new()
	_line.name = "Trail"
	_line.width = WIDTH
	_line.antialiased = true
	_line.z_index = -1
	_line.z_as_relative = false
	_line.round_precision = 2
	_gradient = Gradient.new()
	_gradient.set_color(0, Color(accent.r, accent.g, accent.b, 0.0))
	_gradient.set_color(1, Color(accent.r, accent.g, accent.b, 0.55))
	_line.gradient = _gradient
	_line.default_color = accent
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in POINTS:
		points.append(_actor.global_position)
	_line.points = points
	_actor.add_child(_line)


## Mémorise une position de temps en temps ; à l'arrêt la traînée se résorbe.
func tick(delta: float) -> void:
	if _line == null or _line.points.is_empty():
		return
	if _actor.velocity.length() < MIN_SPEED:
		var collapse: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in _line.points:
			collapse.append(point.lerp(_actor.global_position, 0.14))
		_line.points = collapse
		return
	_timer += delta
	if _timer < SAMPLE_INTERVAL:
		return
	_timer = 0.0
	var points: PackedVector2Array = PackedVector2Array()
	points.append(_actor.global_position)
	var count: int = mini(POINTS, _line.points.size())
	for index: int in range(1, count):
		points.append(_line.points[index])
	while points.size() < POINTS:
		points.append(points[points.size() - 1])
	_line.points = points


## Efface la traînée (mort du personnage).
func clear() -> void:
	if _line == null:
		return
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in POINTS:
		points.append(_actor.global_position)
	_line.points = points


## Change la couleur de la traînée (changement de clan).
func recolor(accent: Color) -> void:
	if _line == null or _gradient == null:
		return
	_line.default_color = accent
	_gradient.set_color(0, Color(accent.r, accent.g, accent.b, 0.0))
	_gradient.set_color(1, Color(accent.r, accent.g, accent.b, 0.55))
