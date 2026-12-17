class_name DropPlane
extends Node2D

## Avion de largage : un simple triangle blanc qui traverse la carte en ligne droite.
## Le joueur embarque dedans au début de la partie et saute avec le bouton Action.

signal finished()

@export var speed: float = 430.0

var direction: Vector2 = Vector2.RIGHT
var boarded: Array[Node] = []
var active: bool = true

@onready var body_poly: Polygon2D = $Body
@onready var outline: Line2D = $Outline
@onready var wing_line: Line2D = $WingLine
@onready var board_label: Label = $BoardLabel


func _ready() -> void:
	body_poly.polygon = PackedVector2Array([
		Vector2(46.0, 0.0), Vector2(-26.0, -26.0), Vector2(-12.0, 0.0), Vector2(-26.0, 26.0),
	])
	body_poly.color = Color(1.0, 1.0, 1.0, 0.92)
	outline.points = body_poly.polygon
	outline.closed = true
	outline.default_color = Color(0.15, 0.18, 0.25, 0.9)
	wing_line.points = PackedVector2Array([Vector2(-2.0, -24.0), Vector2(-2.0, 24.0)])
	wing_line.default_color = Color(0.2, 0.35, 0.6, 0.9)
	board_label.text = "ACTION = SAUTER"


func start(from: Vector2, dir: Vector2) -> void:
	global_position = from
	direction = dir.normalized()
	rotation = direction.angle()


func board(who: Node) -> void:
	if not boarded.has(who):
		boarded.append(who)


func unboard(who: Node) -> void:
	boarded.erase(who)


func _physics_process(delta: float) -> void:
	if not active:
		return
	var step: Vector2 = direction * speed * delta
	global_position += step
	board_label.visible = not boarded.is_empty()
	for who: Node in boarded:
		if who is Node2D:
			(who as Node2D).global_position = global_position
	if global_position.x < -400.0 or global_position.y < -400.0 \
			or global_position.x > 6000.0 or global_position.y > 6000.0:
		active = false
		finished.emit()
		queue_free()
