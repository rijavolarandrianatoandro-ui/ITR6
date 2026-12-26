class_name Prototype3DGodCamera
extends RefCounted

## « Vue d'ensemble » du jeu 3D : plongée inclinée façon Clash of Clans.
## Le doigt (ou la souris) fait glisser la carte, le pincement ou la molette zoome,
## et le cadrage reste borné aux limites de la carte. Elle suit aussi l'avion
## et la chute pendant l'introduction.

const PITCH: float = 0.82
const MIN_DISTANCE: float = 16.0
const MAX_DISTANCE: float = 200.0
const START_DISTANCE: float = 44.0
const MOBILE_FOV: float = 58.0
const FOLLOW_SPEED: float = 7.0
const SENSITIVITY: float = 1.0

var camera: Camera3D = null
var distance: float = START_DISTANCE
var yaw: float = PI * 0.25

var _focus: Vector3 = Vector3.ZERO
var _target: Vector3 = Vector3.ZERO
var _distance_target: float = START_DISTANCE
var _limit: float = 40.0
var _shake_time: float = 0.0
var _shake_strength: float = 0.0


func setup(owner_camera: Camera3D, map_half_extent: float) -> void:
	camera = owner_camera
	if GameState.is_bot_vs_bot():
		camera.fov = MOBILE_FOV
	_limit = maxf(map_half_extent, 150.0)
	distance = START_DISTANCE
	_distance_target = START_DISTANCE
	_focus = Vector3.ZERO
	_target = Vector3.ZERO
	activate()


## Prend la main sur la caméra de la scène (projection, cadrage immédiat).
func activate() -> void:
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 62.0
	camera.near = 0.05
	camera.far = 2000.0
	camera.current = true
	distance = _distance_target
	_place()


## Cadre la caméra sur un point du sol (amorti pendant la mise à jour).
func focus(point: Vector3) -> void:
	_target = _clamped(point)


func snap(point: Vector3) -> void:
	focus(point)
	_focus = _target
	_place()


func set_distance(value: float) -> void:
	_distance_target = clampf(value, MIN_DISTANCE, MAX_DISTANCE)


## Cadre un point tout de suite, à une distance donnée (fin de l'introduction) :
## sans cela la caméra resterait à l'altitude du largage et le héros serait
## invisible — donc intouchable — dans la vue d'ensemble.
func frame(point: Vector3, value: float) -> void:
	set_distance(value)
	distance = _distance_target
	snap(point)


func zoom(factor: float) -> void:
	set_distance(_distance_target * factor)


func get_focus_position() -> Vector3:
	return _target


## Secousse courte appliquée sur les coups d'impact (vue d'ensemble).
func add_shake(strength: float) -> void:
	_shake_time = 0.16
	_shake_strength = maxf(_shake_strength, strength)


## Glissement : la carte suit le doigt, à l'échelle du zoom courant.
func pan(screen_delta: Vector2) -> void:
	var size: Vector2 = camera.get_viewport().get_visible_rect().size
	var per_pixel: float = 2.0 * distance * tan(deg_to_rad(camera.fov * 0.5)) \
		/ maxf(size.y, 1.0)
	var right: Vector3 = camera.global_basis.x
	var forward: Vector3 = -camera.global_basis.z
	right.y = 0.0
	forward.y = 0.0
	var move: Vector3 = right * -screen_delta.x * per_pixel \
		+ forward.normalized() * screen_delta.y * per_pixel
	_target = _clamped(_target + move * SENSITIVITY)


func update(delta: float) -> void:
	_focus = _focus.lerp(_target, 1.0 - exp(-FOLLOW_SPEED * delta))
	distance = lerpf(distance, _distance_target, 1.0 - exp(-FOLLOW_SPEED * delta))
	_shake_time = maxf(_shake_time - delta, 0.0)
	if _shake_time <= 0.0:
		_shake_strength = 0.0
	_place()


func focus_point() -> Vector3:
	return _focus


## Point visé (le cadrage s'y rend en douceur) : utile aux tests et au HUD.
func target_point() -> Vector3:
	return _target


func _clamped(point: Vector3) -> Vector3:
	return Vector3(clampf(point.x, -_limit, _limit), 0.0, clampf(point.z, -_limit, _limit))


func _place() -> void:
	var orbit: Vector3 = Vector3(sin(yaw) * cos(PITCH), sin(PITCH), cos(yaw) * cos(PITCH))
	var place: Vector3 = _focus + orbit * distance
	if _shake_time > 0.0:
		place += Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5),
			randf_range(-1.0, 1.0)) * _shake_strength
	place.y = maxf(place.y, 2.0)
	camera.global_position = place
	camera.look_at(_focus, Vector3.UP)
