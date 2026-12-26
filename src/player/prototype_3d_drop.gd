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


## Avancement du largage selon l'état du héros (appelé par l'acteur).
func process(delta: float) -> void:
	if actor.state == Prototype3DActor.State.IN_PLANE:
		update_in_plane()
	elif actor.state == Prototype3DActor.State.FALLING:
		update_falling(delta)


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
		actor._visual.scale = actor._visual_base_scale * scale_value
	var drift: Vector3 = actor.get_move_direction() * DRIFT_SPEED
	# Descente calculée sur l'altitude restante : on touche le sol en FALL_DURATION.
	var remaining: float = maxf(FALL_DURATION - fall_time, 0.1)
	var ground_y: float = actor.world.builder.sample_height(actor.global_position) if actor.world != null else 0.0
	var descent: float = clampf((actor.global_position.y - ground_y) / remaining, 2.0, 30.0)
	actor.velocity = Vector3(drift.x, -descent, drift.z)
	actor.move_and_slide()
	var landing_height: float = actor.world.builder.sample_height(actor.global_position) + 0.2 if actor.world != null else 0.2
	if fall_time >= FALL_DURATION or actor.global_position.y <= landing_height:
		land()


func land() -> void:
	actor.state = Prototype3DActor.State.ALIVE
	actor.velocity = Vector3.ZERO
	actor.global_position.y = actor.world.builder.sample_height(actor.global_position) + 0.2 if actor.world != null else 0.2
	actor.protected = 6.0
	if actor._visual != null:
		actor._visual.scale = actor._visual_base_scale
	if actor.world != null:
		actor.world.effects.pulse(actor.global_position, Color(0.8, 0.95, 1.0), 2.6)
		actor.world.effects.popup(actor.global_position, "OK", Color(0.8, 0.95, 1.0))
	actor.changed.emit()
