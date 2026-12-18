class_name Deployable
extends Node2D

## Objet posé par un joueur : tourelle qui vise et tire toute seule, ou mur qui bloque
## le passage et les flèches. L'objet s'efface de lui-même au bout de sa durée de vie.
## Responsabilité unique : vivre, agir (tirer / bloquer) puis disparaître.

const TURRET_LIFETIME: float = 12.0
const WALL_LIFETIME: float = 10.0
const TURRET_RANGE: float = 300.0
const TURRET_INTERVAL: float = 0.8
const TURRET_DAMAGE: float = 12.0
const TURRET_PROJECTILE_SPEED: float = 520.0
const TURRET_RADIUS: float = 13.0
const WALL_LENGTH: float = 120.0
const WALL_THICKNESS: float = 22.0
const FADE_TIME: float = 2.0

const BODY_TURRET: Color = Color(0.36, 0.44, 0.62)
const BODY_WALL: Color = Color(0.5, 0.37, 0.22)
const OUTLINE: Color = Color(0.06, 0.06, 0.09, 0.85)

var kind: int = PlayerAbility.Kind.TURRET
var owner_player: Player = null

var _life: float = 0.0
var _fire_timer: float = 0.0
var _barrel: Line2D = null


func setup(p_kind: int, p_owner: Player, world_position: Vector2, facing: Vector2) -> void:
	kind = p_kind
	owner_player = p_owner
	global_position = world_position
	_life = TURRET_LIFETIME if kind == PlayerAbility.Kind.TURRET else WALL_LIFETIME
	_build()
	# Le mur se pose en travers du regard, pas dans l'axe.
	if kind == PlayerAbility.Kind.WALL:
		rotation = facing.angle() + PI * 0.5
	PlayerWorld.pulse(owner_player, world_position, _tint(), 26.0)


## Corps dessiné à la main : aucun asset, comme le reste du prototype.
func _build() -> void:
	var body: Polygon2D = Polygon2D.new()
	body.color = BODY_TURRET if kind == PlayerAbility.Kind.TURRET else BODY_WALL
	if kind == PlayerAbility.Kind.TURRET:
		body.polygon = _octagon(TURRET_RADIUS)
		add_child(body)
		Oblique.upright(body)
		add_child(_outline(body.polygon))
		_barrel = Line2D.new()
		_barrel.points = PackedVector2Array([Vector2(4.0, 0.0), Vector2(22.0, 0.0)])
		_barrel.width = 5.0
		_barrel.antialiased = true
		_barrel.default_color = Color(0.9, 0.95, 1.0)
		add_child(_barrel)
	else:
		body.polygon = PackedVector2Array([
			Vector2(-WALL_LENGTH * 0.5, -WALL_THICKNESS * 0.5),
			Vector2(WALL_LENGTH * 0.5, -WALL_THICKNESS * 0.5),
			Vector2(WALL_LENGTH * 0.5, WALL_THICKNESS * 0.5),
			Vector2(-WALL_LENGTH * 0.5, WALL_THICKNESS * 0.5)])
		add_child(body)
		add_child(_outline(body.polygon))
		var blocker: StaticBody2D = StaticBody2D.new()
		blocker.collision_layer = Layers.WALL
		blocker.collision_mask = 0
		var shape: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(WALL_LENGTH, WALL_THICKNESS)
		shape.shape = rect
		blocker.add_child(shape)
		add_child(blocker)


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		PlayerWorld.pulse(owner_player, global_position, _tint(), 34.0)
		queue_free()
		return
	if _life < FADE_TIME:
		modulate.a = 0.4 + 0.6 * (_life / FADE_TIME)
	if kind != PlayerAbility.Kind.TURRET:
		return
	_fire_timer -= delta
	var target: Player = _nearest_enemy()
	if target == null:
		return
	_barrel.rotation = (target.global_position - global_position).angle()
	if _fire_timer <= 0.0:
		_fire_timer = TURRET_INTERVAL
		_fire_at(target)


## Adversaire le plus proche du propriétaire de la tourelle.
func _nearest_enemy() -> Player:
	var best: Player = null
	var best_distance: float = TURRET_RANGE
	for node: Node in get_tree().get_nodes_in_group(Layers.GROUP_DAMAGEABLE):
		var other: Player = node as Player
		if other == null or other == owner_player or other.state != Player.State.ALIVE:
			continue
		if other.is_bot == owner_player.is_bot:
			continue
		var distance: float = other.global_position.distance_to(global_position)
		if distance < best_distance:
			best_distance = distance
			best = other
	return best


func _fire_at(target: Player) -> void:
	var direction: Vector2 = (target.global_position - global_position).normalized()
	PlayerWorld.projectile(owner_player, global_position + direction * TURRET_RADIUS, direction,
		TURRET_DAMAGE, TURRET_PROJECTILE_SPEED, TURRET_RANGE)


## Un mur encaisse les flèches sans se briser (il disparaît avec sa durée de vie).
func take_damage(_amount: float, _from: Node = null) -> void:
	pass


func _tint() -> Color:
	return BODY_TURRET if kind == PlayerAbility.Kind.TURRET else BODY_WALL


## Contour sombre : même style que les personnages et les ressources.
func _outline(points: PackedVector2Array) -> Line2D:
	var loop: PackedVector2Array = points
	loop.append(points[0])
	var line: Line2D = Line2D.new()
	line.points = loop
	line.width = 2.0
	line.antialiased = true
	line.default_color = OUTLINE
	if kind == PlayerAbility.Kind.TURRET:
		Oblique.upright(line)
	return line


func _octagon(radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 8:
		var angle: float = TAU * float(i) / 8.0
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points
