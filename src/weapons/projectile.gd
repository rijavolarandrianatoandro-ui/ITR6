class_name Projectile
extends Area2D

## Projectile générique : flèche du joueur, du bot ou tir d'arme primitive.
## Formes : Polygon2D (pointe) + Line2D (traînée).

signal hit(target: Node)

var direction: Vector2 = Vector2.RIGHT
var speed: float = 620.0
var damage: float = 20.0
var max_range: float = 520.0
var from_bot: bool = false
var shooter: Node = null
var traveled: float = 0.0
var color: Color = Color(0.95, 0.85, 0.35)

@onready var tip: Polygon2D = $Tip
@onready var trail: Line2D = $Trail
@onready var shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group(Layers.GROUP_PROJECTILE)
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	collision_layer = Layers.PROJECTILE
	# Un tir de bot ne touche que les joueurs, un tir de joueur touche bots + ressources.
	collision_mask = (Layers.PLAYER if from_bot else (Layers.BOT | Layers.RESOURCE)) | Layers.WALL
	_apply_look()


## Configuration complète à l'instanciation.
func setup(origin: Vector2, dir: Vector2, p_damage: float, p_speed: float,
		p_range: float, p_from_bot: bool, p_shooter: Node) -> void:
	# Le projectile est ajouté à un parent à l'origine (0,0) : position == coordonnée monde.
	position = origin
	direction = dir.normalized()
	damage = p_damage
	speed = p_speed
	max_range = p_range
	from_bot = p_from_bot
	shooter = p_shooter
	rotation = direction.angle()


func _apply_look() -> void:
	rotation = direction.angle()
	tip.polygon = PackedVector2Array([
		Vector2(10.0, 0.0), Vector2(-4.0, -4.0), Vector2(-4.0, 4.0),
	])
	tip.color = color
	trail.points = PackedVector2Array([Vector2(-16.0, 0.0), Vector2(-2.0, 0.0)])
	trail.default_color = Color(color.r, color.g, color.b, 0.55)
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle


func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	position += direction * step
	traveled += step
	if traveled >= max_range:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body == shooter:
		return
	if body.has_method("take_damage"):
		body.call("take_damage", damage, shooter)
	hit.emit(body)
	queue_free()
