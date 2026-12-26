class_name Prototype3DIntro
extends RefCounted

## Séquence d'ouverture du jeu 3D : l'avion traverse la carte, le héros saute
## (le saut est proposé puis forcé au-dessus du village), tombe en parachute et
## atterrit. La caméra d'ensemble suit l'avion puis la chute.

signal jump_offered()
signal landed(at: Vector3)

const PLANE_HEIGHT: float = 20.0
const PLANE_SPEED: float = 16.0
const ENTRY_MARGIN: float = 14.0
const OFFER_PROGRESS: float = 0.3
const AUTO_JUMP_PROGRESS: float = 0.58
const FLIGHT_DISTANCE: float = 58.0
const FALL_DISTANCE: float = 34.0

var world: Prototype3D = null
var hero: Prototype3DActor = null
var plane: Prototype3DPlane = null
var drop: Prototype3DDrop = null

## Vrai dès que le saut est proposé au joueur (l'invitation s'affiche).
var can_jump: bool = false
var finished: bool = false

var _start: Vector3 = Vector3.ZERO
var _length: float = 1.0
var _was_falling: bool = false


func setup(owner_world: Prototype3D, actor: Prototype3DActor) -> void:
	world = owner_world
	hero = actor
	drop = Prototype3DDrop.new(actor)
	actor.drop = drop


## Fait entrer l'avion par un coin et le fait viser le centre du village.
func start() -> void:
	var landing: Vector3 = _landing_point()
	var route_extent: float = 22.0
	_start = Vector3(landing.x - route_extent, PLANE_HEIGHT, landing.z - route_extent)
	var target: Vector3 = Vector3(landing.x + route_extent, PLANE_HEIGHT, landing.z + route_extent)
	var direction: Vector3 = (target - _start).normalized()
	_length = _start.distance_to(target)
	plane = Prototype3DPlane.new()
	plane.speed = PLANE_SPEED
	world.add_child(plane)
	var travel: float = maxf(world.builder.half_extent(), 35.0) + ENTRY_MARGIN + 6.0
	plane.setup(_start, direction, travel)
	drop.board(plane)
	hero.global_position = plane.global_position


func tick(_delta: float) -> void:
	if finished:
		return
	if hero.state == Prototype3DActor.State.IN_PLANE and _plane_valid():
		var travelled: float = _start.distance_to(plane.global_position)
		if not can_jump and travelled >= _length * OFFER_PROGRESS:
			can_jump = true
			jump_offered.emit()
		if travelled >= _length * AUTO_JUMP_PROGRESS:
			jump()
	elif hero.state == Prototype3DActor.State.FALLING:
		_was_falling = true
	if _was_falling and hero.state == Prototype3DActor.State.ALIVE:
		finished = true
		landed.emit(hero.global_position)


## Saut du héros (bouton « A », appui sur la carte ou largage automatique).
func jump() -> void:
	if hero.state == Prototype3DActor.State.IN_PLANE:
		drop.jump()


## Termine la séquence tout de suite (raccourci de test et de débogage) :
## le héros est posé au centre du village, prêt à être joué.
func skip() -> void:
	if finished:
		return
	if _plane_valid():
		plane.unboard(hero)
		drop.plane = null
	if hero.state != Prototype3DActor.State.ALIVE:
		hero.state = Prototype3DActor.State.ALIVE
		hero.protected = 6.0
	var landing: Vector3 = _landing_point()
	hero.global_position = Vector3(landing.x, landing.y + 0.2, landing.z)
	hero.velocity = Vector3.ZERO
	if hero._visual != null:
		hero._visual.scale = hero._visual_base_scale
	_was_falling = false
	finished = true
	landed.emit(hero.global_position)


func _landing_point() -> Vector3:
	# Prefer a generated spawn on land; fallback to map center on land.
	if world != null and world.map_generator != null and not world.map_generator.spawn_points.is_empty():
		for i: int in world.map_generator.spawn_points.size():
			var p: Vector3 = world.map_generator.spawn_points[i]
			p.y = world.builder.sample_height(p)
			if world.map_generator.is_water_at(p.x, p.z):
				continue
			if _is_clear_for_landing(p):
				return p
		var p0: Vector3 = world.map_generator.spawn_points[0]
		p0.y = world.builder.sample_height(p0)
		if not world.map_generator.is_water_at(p0.x, p0.z):
			return p0
	var center: Vector3 = Vector3(6.0, 0.0, 6.0)
	if world != null and world.map_generator != null and world.map_generator.is_madagascar():
		center = Vector3(-120.0, 0.0, -120.0)
		center = world.map_generator._find_land_near(center, 800.0)
	else:
		# Nudge default landing away from fixed map-water features if needed.
		center = _find_clear_landing_near(center)
	center.y = world.builder.sample_height(center) if world != null else 0.0
	return center


func _is_clear_for_landing(point: Vector3) -> bool:
	if world == null:
		return true
	for child: Node in world.get_children():
		var node: Node3D = child as Node3D
		if node == null or node == hero or node.name == "Ground":
			continue
		if not (node is StaticBody3D or node is CharacterBody3D):
			continue
		if node.global_position.distance_to(point) < 4.5:
			return false
	return true


func _find_clear_landing_near(point: Vector3) -> Vector3:
	var candidate: Vector3 = point
	for _try: int in 20:
		candidate.y = world.builder.sample_height(candidate) if world != null else 0.0
		var clear: bool = _is_clear_for_landing(candidate)
		var on_land: bool = world == null or world.map_generator == null or world.map_generator.is_land_at(candidate.x, candidate.z)
		if clear and on_land:
			return candidate
		candidate += Vector3(4.0, 0.0, 3.0)
	return point


func camera_focus() -> Vector3:
	if hero.state == Prototype3DActor.State.IN_PLANE and _plane_valid():
		return plane.global_position
	return hero.global_position


func camera_distance() -> float:
	if hero.state == Prototype3DActor.State.IN_PLANE:
		return FLIGHT_DISTANCE
	return FALL_DISTANCE


func _plane_valid() -> bool:
	return plane != null and is_instance_valid(plane)
