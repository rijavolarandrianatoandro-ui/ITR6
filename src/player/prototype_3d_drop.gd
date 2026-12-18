class_name Prototype3DDrop
extends RefCounted

## Largage 3D : embarquement dans l'avion, chute contrôlée et atterrissage.

const FALL_DURATION: float = 3.0
const DRIFT_SPEED: float = 4.0

var actor: Prototype3DActor = null
var plane: Prototype3DPlane = null
var fall_time: float = 0.0


func _init(owner_actor: Prototype3DActor) -> void:
	actor = owner_actor


func board(target_plane: Prototype3DPlane) -> void:
	plane = target_plane
	actor.state = Prototype3DActor.State.IN_PLANE
	actor.protected = 999.0
	plane.board(actor)
	actor.global_position = plane.global_position


func update_in_plane() -> void:
	if plane != null and is_instance_valid(plane):
		actor.global_position = plane.global_position
		actor.velocity = Vector3.ZERO
	else:
		jump()


func jump() -> void:
	if actor.state != Prototype3DActor.State.IN_PLANE:
		return
	if plane != null and is_instance_valid(plane):
		plane.unboard(actor)
	plane = null
	actor.state = Prototype3DActor.State.FALLING
	fall_time = 0.0
	actor.velocity = Vector3.ZERO
	actor.protected = FALL_DURATION + 6.0
	actor.changed.emit()


func update_falling(delta: float) -> void:
	fall_time += delta
	var progress: float = clampf(fall_time / FALL_DURATION, 0.0, 1.0)
	var scale_value: float = lerpf(1.0, 0.45, progress)
	if actor._visual != null:
		actor._visual.scale = Vector3.ONE * scale_value
	var drift: Vector3 = actor.get_move_direction() * DRIFT_SPEED
	actor.velocity = Vector3(drift.x, -3.5, drift.z)
	actor.move_and_slide()
	if fall_time >= FALL_DURATION or actor.global_position.y <= 0.25:
		land()


func land() -> void:
	actor.state = Prototype3DActor.State.ALIVE
	actor.velocity = Vector3.ZERO
	actor.global_position.y = 0.2
	actor.protected = 6.0
	if actor._visual != null:
		actor._visual.scale = Vector3.ONE
	if actor.world != null:
		actor.world.effects.pulse(actor.global_position, Color(0.8, 0.95, 1.0), 2.6)
		actor.world.effects.popup(actor.global_position, "OK", Color(0.8, 0.95, 1.0))
	actor.changed.emit()
