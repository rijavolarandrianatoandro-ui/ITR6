class_name Prototype3DMarker
extends RefCounted

## Repères au sol du jeu 3D : le cercle blanc qui marque le héros contrôlé
## (il le suit) et le petit cercle affiché deux secondes là où on l'a envoyé.

const RING_HEIGHT: float = 0.12
const RING_RADIUS: float = 0.95
const FLASH_TIME: float = 2.0
const FLASH_RADIUS: float = 0.8
const WHITE: Color = Color(1.0, 1.0, 1.0, 0.9)

var world: Prototype3D = null

var _ring: MeshInstance3D = null
var _flash: MeshInstance3D = null
var _flash_time: float = 0.0


func setup(owner_world: Prototype3D) -> void:
	world = owner_world


## Colle l'anneau blanc sous un personnage : il le suit en marchant.
func attach(actor: Node3D) -> void:
	detach()
	if actor == null or world == null:
		return
	_ring = _make_ring(RING_RADIUS)
	_ring.position = Vector3(0.0, RING_HEIGHT, 0.0)
	actor.add_child(_ring)


func detach() -> void:
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null


## Cercle blanc temporaire à l'endroit visé (il s'efface au bout de deux secondes).
func flash(point: Vector3) -> void:
	if world == null:
		return
	if _flash != null and is_instance_valid(_flash):
		_flash.queue_free()
	_flash = _make_ring(FLASH_RADIUS)
	world.add_child(_flash)
	_flash.global_position = Vector3(point.x, RING_HEIGHT, point.z)
	_flash_time = FLASH_TIME


func tick(delta: float) -> void:
	if _flash_time <= 0.0:
		return
	_flash_time = maxf(_flash_time - delta, 0.0)
	if _flash == null or not is_instance_valid(_flash):
		return
	_flash.transparency = 1.0 - _flash_time / FLASH_TIME
	if _flash_time <= 0.0:
		_flash.queue_free()
		_flash = null


## Un cercle de destination est-il en train de s'afficher ?
func has_flash() -> bool:
	return _flash != null and is_instance_valid(_flash)


## L'anneau du héros contrôlé est-il en place ?
func is_attached() -> bool:
	return _ring != null and is_instance_valid(_ring)


func _make_ring(radius: float) -> MeshInstance3D:
	var ring: MeshInstance3D = MeshInstance3D.new()
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = 0.86
	mesh.outer_radius = 1.0
	mesh.ring_segments = 32
	var surface: StandardMaterial3D = StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color = WHITE
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = surface
	ring.mesh = mesh
	ring.scale = Vector3(radius, 1.0, radius)
	return ring
