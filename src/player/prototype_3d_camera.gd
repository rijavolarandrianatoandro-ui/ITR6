class_name Prototype3DCamera
extends RefCounted

## Caméra troisième personne du prototype 3D (« à la Viking Village ») :
## orbite à la souris, suivi amorti du héros, zoom à la molette et secousses d'impact.
## Le héros se déplace par rapport à l'orientation de cette caméra (voir Prototype3DActor).

const FOCUS_HEIGHT: float = 1.45
const MIN_DISTANCE: float = 2.5
const MAX_DISTANCE: float = 13.0
const START_DISTANCE: float = 6.5
const MOUSE_SENSITIVITY: float = 0.0035
# Pitch borné : empêche de regarder trop haut (vue sous les pieds / sous la map).
const PITCH_MIN: float = 0.08
const PITCH_MAX: float = 1.05
const START_PITCH: float = 0.34
# Délai de suivi ~0.2s (lerp amorti) : la caméra suit avec un léger retard.
const FOLLOW_SPEED: float = 5.0
const SHAKE_TIME: float = 0.16
const MIN_HEIGHT: float = 0.5

var camera: Camera3D = null
var target: Prototype3DActor = null
var yaw: float = 0.0
var pitch: float = START_PITCH
var distance: float = START_DISTANCE

var _focus: Vector3 = Vector3.ZERO
var _shake_time: float = 0.0
var _shake_strength: float = 0.0


func setup(owner_camera: Camera3D, hero: Prototype3DActor) -> void:
	camera = owner_camera
	target = hero
	yaw = 0.0
	pitch = START_PITCH
	distance = START_DISTANCE
	_focus = _focus_point()


## Prend la main sur la caméra de la scène (projection et réglages).
func activate() -> void:
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 68.0
	camera.near = 0.05
	camera.far = 2000.0
	camera.current = true


## Recadre instantanément sur le héros (à l'entrée dans le mode « Jouer »).
func snap() -> void:
	_focus = _focus_point()
	_place()


## Rotation de l'orbite à la souris (relative = InputEventMouseMotion.relative).
func look_around(relative: Vector2) -> void:
	yaw -= relative.x * MOUSE_SENSITIVITY
	pitch = clampf(pitch + relative.y * MOUSE_SENSITIVITY, PITCH_MIN, PITCH_MAX)


## Molette : facteur < 1 rapproche la caméra, facteur > 1 l'éloigne.
func zoom(factor: float) -> void:
	distance = clampf(distance * factor, MIN_DISTANCE, MAX_DISTANCE)


## Secousse courte appliquée sur les coups d'impact.
func add_shake(strength: float) -> void:
	_shake_time = SHAKE_TIME
	_shake_strength = maxf(_shake_strength, strength)


## Point autour duquel la caméra tourne (le héros, à hauteur de poitrine).
func focus_point() -> Vector3:
	return _focus


## Axe horizontal visé par la caméra : sert de direction de visée au héros.
func forward() -> Vector3:
	var direction: Vector3 = -camera.global_basis.z
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return Vector3.FORWARD
	return direction.normalized()


func update(delta: float) -> void:
	if camera == null or target == null or not is_instance_valid(target):
		return
	_shake_time = maxf(_shake_time - delta, 0.0)
	if _shake_time <= 0.0:
		_shake_strength = 0.0
	_focus = _focus.lerp(_focus_point(), 1.0 - exp(-FOLLOW_SPEED * delta))
	_place()


func _focus_point() -> Vector3:
	if target == null or not is_instance_valid(target):
		return _focus
	return target.global_position + Vector3.UP * FOCUS_HEIGHT


func _place() -> void:
	var orbit: Vector3 = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var offset: Vector3 = orbit * distance
	if _shake_time > 0.0:
		offset += Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5),
			randf_range(-1.0, 1.0)) * _shake_strength
	var place: Vector3 = _focus + offset
	# Ne jamais passer sous le terrain/les pieds du perso (évite vue sous la map).
	var min_cam_y: float = MIN_HEIGHT
	if target != null and is_instance_valid(target) and target.world != null:
		var ground_at_cam: float = target.world.builder.sample_height(place) + 0.9
		var ground_at_target: float = target.world.builder.sample_height(target.global_position) + 0.9
		min_cam_y = maxf(min_cam_y, maxf(ground_at_cam, ground_at_target))
	place.y = maxf(place.y, min_cam_y)
	camera.global_position = place
	camera.look_at(_focus, Vector3.UP)
