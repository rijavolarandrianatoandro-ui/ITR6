class_name WorldZone
extends RefCounted

## Zone de jeu qui se resserre : un anneau rouge dessiné au sol, des dégâts périodiques
## pour ceux qui restent dehors et un compte à rebours affiché par le HUD.
## Responsabilité unique : calculer la zone, la dessiner et punir les retardataires.

const START_RADIUS: float = 3200.0
const MIN_RADIUS: float = 420.0
const GRACE_TIME: float = 60.0
const SHRINK_DURATION: float = 210.0
const DAMAGE_PER_TICK: float = 8.0
const TICK_INTERVAL: float = 1.0
const RING_SEGMENTS: int = 96
const RING_WIDTH: float = 6.0
const RING_COLOR: Color = Color(1.0, 0.28, 0.3, 0.85)

signal changed(radius: float, time_left: float)

var center: Vector2 = Vector2.ZERO
var radius: float = START_RADIUS

var _world: World = null
var _ring: Line2D = null
var _elapsed: float = 0.0
var _damage_timer: float = 0.0


## Centre tiré du seed de partie : tous les pairs calculent la même zone.
func setup(world: World) -> void:
	_world = world
	var size: Vector2 = world.map.map_size_px()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = GameState.match_seed + 606060
	var margin: float = size.x * 0.28
	center = Vector2(rng.randf_range(margin, size.x - margin),
		rng.randf_range(margin, size.y - margin))
	radius = START_RADIUS
	_ring = _build_ring()
	if _ring != null:
		_world.map.add_child(_ring)
	_update_ring()


## Anneau au sol : sous les entités, au-dessus du terrain.
func _build_ring() -> Line2D:
	if _world == null or _world.map == null:
		return null
	var ring: Line2D = Line2D.new()
	ring.name = "ZoneRing"
	ring.closed = true
	ring.width = RING_WIDTH
	ring.antialiased = true
	ring.default_color = RING_COLOR
	ring.z_index = -2
	return ring


## Les points portent le rayon (mettre le Line2D à l'échelle épaissirait le trait).
func _update_ring() -> void:
	if _ring == null:
		return
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in RING_SEGMENTS:
		var angle: float = TAU * float(i) / float(RING_SEGMENTS)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	_ring.points = points
	_ring.global_position = center


## Appelé chaque image par WorldControls : rétrécit, blesse, prévient le HUD.
func tick(delta: float) -> void:
	_elapsed += delta
	var progress: float = clampf((_elapsed - GRACE_TIME) / SHRINK_DURATION, 0.0, 1.0)
	var target: float = lerpf(START_RADIUS, MIN_RADIUS, progress)
	if absf(target - radius) > 0.5:
		radius = target
		_update_ring()
	_damage(delta)
	changed.emit(radius, time_left())


## Temps de rétrécissement restant (0 = zone réduite au minimum).
func time_left() -> float:
	return maxf(GRACE_TIME + SHRINK_DURATION - _elapsed, 0.0)


func is_inside(world_position: Vector2) -> bool:
	return world_position.distance_to(center) <= radius


## Dégâts hors zone : tous les personnages vivants (joueurs comme bots).
func _damage(delta: float) -> void:
	_damage_timer -= delta
	if _damage_timer > 0.0:
		return
	_damage_timer = TICK_INTERVAL
	if _world == null:
		return
	for node: Node in _world.get_tree().get_nodes_in_group(Layers.GROUP_DAMAGEABLE):
		var player: Player = node as Player
		if player == null or player.state != Player.State.ALIVE:
			continue
		if is_inside(player.global_position):
			continue
		player.take_damage(DAMAGE_PER_TICK, null)
