class_name Prototype3DActorInput
extends RefCounted

## Entrées clavier/souris du héros 3D (raccourcis de test sur PC), séparées de la
## physique de l'acteur. Le HUD tactile appelle directement les mêmes méthodes
## (action, attaque, capacités) : les deux chemins finissent dans Prototype3DCombat.
## En mode « Jouer », la visée suit l'axe horizontal de la caméra ; en mode
## « Controler », elle pointe vers la destination choisie par le joueur.

var actor: Prototype3DActor = null


func _init(owner_actor: Prototype3DActor) -> void:
	actor = owner_actor


func process_actions() -> void:
	if actor.is_bot or actor.world == null or not actor.alive \
			or actor.state != Prototype3DActor.State.ALIVE:
		return
	_update_aim()
	# Maintien du saut (saut variable) : tactile (bouton) OU clavier/espace.
	var keyboard_jump: bool = Input.is_action_pressed("jump") if InputMap.has_action("jump") else Input.is_key_pressed(KEY_SPACE)
	actor.jump_held = actor.jump_held_touch or keyboard_jump
	if Input.is_action_pressed("shoot"):
		actor.attack()
	if Input.is_action_just_pressed("action_button"):
		actor.do_action()
	if Input.is_action_just_pressed("ability"):
		actor.cast_ability(0)
	if Input.is_action_just_pressed("ability_alt"):
		actor.cast_ability(1)


func _update_aim() -> void:
	if not actor.world.is_playing():
		return
	var look: Vector3 = actor.world.camera_forward()
	if look.length_squared() > 0.0001:
		actor.aim = look
