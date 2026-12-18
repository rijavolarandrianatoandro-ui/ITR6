class_name Prototype3DActorInput
extends RefCounted

## Entrées clavier/souris du héros 3D, séparées de la physique de l'acteur.

var actor: Prototype3DActor = null
var last_craft_key: int = 0


func _init(owner_actor: Prototype3DActor) -> void:
	actor = owner_actor


func process_actions() -> void:
	if actor.is_bot or actor.world == null or not actor.alive \
			or actor.state != Prototype3DActor.State.ALIVE:
		return
	_update_mouse_aim()
	if Input.is_action_pressed("shoot"):
		actor.combat.attack()
	if Input.is_action_pressed("action_button"):
		actor.combat.harvest()
	if Input.is_action_just_pressed("ability"):
		actor.combat.call("cast_ability", 0)
	if Input.is_action_just_pressed("ability_alt"):
		actor.combat.call("cast_ability", 1)
	var craft_key: int = _pressed_craft_key()
	if craft_key != 0 and craft_key != last_craft_key:
		actor.combat.craft(craft_key - 1)
	last_craft_key = craft_key


func _pressed_craft_key() -> int:
	if Input.is_key_pressed(KEY_1):
		return 1
	if Input.is_key_pressed(KEY_2):
		return 2
	if Input.is_key_pressed(KEY_3):
		return 3
	return 0


func _update_mouse_aim() -> void:
	var mouse: Vector2 = actor.get_viewport().get_mouse_position()
	var origin: Vector3 = actor.world.camera.project_ray_origin(mouse)
	var ray: Vector3 = actor.world.camera.project_ray_normal(mouse)
	if absf(ray.y) < 0.001:
		return
	var point: Vector3 = origin + ray * ((actor.global_position.y - origin.y) / ray.y)
	var direction: Vector3 = point - actor.global_position
	direction.y = 0.0
	if direction.length_squared() > 0.01:
		actor.aim = direction.normalized()
