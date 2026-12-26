extends Node

## Vérifie la caméra 3e personne du mode « Jouer » : cadrage derrière le héros,
## rotation au glissement, zoom, déplacement relatif à la caméra et attaque.
## La scène démarre par le saut d'avion : on passe donc l'ouverture et on entre
## dans le mode « Jouer » avant de mesurer.
##
## Chaque test retire son monde de l'arbre dès qu'il a fini : sinon les mondes
## successifs partagent le même espace physique et leurs bots se poussent entre eux.

const SCENE_PATH: String = "res://src/world/prototype_3d.tscn"
const FOCUS_HEIGHT: float = 1.45


func _play_world() -> Prototype3D:
	var world: Prototype3D = (load(SCENE_PATH) as PackedScene).instantiate() as Prototype3D
	add_child(world)
	world.skip_intro()
	world.set_mode(Prototype3DControl.Mode.PLAY)
	return world


func _drop(world: Prototype3D) -> void:
	remove_child(world)
	world.queue_free()


func test_third_person_controls() -> void:
	var world: Prototype3D = _play_world()
	# On laisse passer l'à-coup de la première frame (construction de la carte) :
	# le moteur rattrape plusieurs pas de physique d'un coup, puis on vérifie que
	# le héros reste immobile avant de mesurer le cadrage de la caméra.
	for _frame: int in 12:
		await get_tree().physics_frame
	var settled: Vector3 = world.player.global_position
	for _frame: int in 5:
		await get_tree().physics_frame
	assert(world.player.global_position.distance_to(settled) < 0.3,
		"le héros bouge tout seul en mode « Jouer » : %s -> %s" % [settled, world.player.global_position])

	var player: Prototype3DActor = world.player
	var camera: Camera3D = world.camera

	assert(player != null and player.alive, "héros absent ou mort")
	assert(player.state == Prototype3DActor.State.ALIVE, "le héros n'est pas vivant")
	assert(player.combat != null, "combat non branché")
	assert(player.state == Prototype3DActor.State.ALIVE, "le personnage doit être prêt à jouer au démarrage")
	assert(camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "caméra non perspective")
	assert(world.control.mode == Prototype3DControl.Mode.PLAY, "mode « Jouer » inactif")

	var focus: Vector3 = player.global_position + Vector3.UP * FOCUS_HEIGHT
	var back: Vector3 = camera.global_position - focus
	assert(back.z > 0.0 and back.y > 0.0, "caméra pas derrière/au-dessus : %s" % back)
	assert(absf(back.length() - 6.5) < 0.3, "distance caméra %.2f m (hero=%s focus=%s)" % [
		back.length(), player.global_position, world.rig.focus_point()])
	assert((-camera.global_basis.z).dot(-back.normalized()) > 0.995, "caméra pas braquée sur le héros")

	var forward_before: Vector3 = world.camera_forward()
	assert(forward_before.dot(Vector3(0.0, 0.0, -1.0)) > 0.99, "visée initiale %s" % forward_before)

	# --- rotation au glissement (souris ou doigt) ------------------------------
	var pitch_before: float = world.rig.pitch
	world.control.pointer_pressed(Vector2(600.0, 200.0))
	world.control.pointer_moved(Vector2(920.0, 240.0))
	world.control.pointer_released(Vector2(920.0, 240.0))
	await get_tree().physics_frame
	var forward_after: Vector3 = world.camera_forward()
	assert(forward_after.x > 0.5, "glissement vers la droite : visée %s" % forward_after)
	var turned: float = rad_to_deg(forward_before.angle_to(forward_after))
	assert(absf(turned - 64.0) < 4.0, "rotation horizontale %.1f°" % turned)
	assert(world.rig.pitch > pitch_before, "glissement vers le bas : la caméra devrait monter")
	back = camera.global_position - focus
	assert((-camera.global_basis.z).dot(-back.normalized()) > 0.995, "caméra plus derrière après rotation")

	# --- zoom ------------------------------------------------------------------
	var distance_before: float = world.rig.distance
	world.rig.zoom(0.9)
	assert(world.rig.distance < distance_before, "la molette ne rapproche pas")
	world.rig.zoom(1.0 / 0.9)
	assert(absf(world.rig.distance - distance_before) < 0.01, "le zoom ne revient pas à sa distance")
	await get_tree().physics_frame

	# --- déplacement relatif à la caméra ---------------------------------------
	Input.action_press("move_up")
	await get_tree().physics_frame
	var stick_direction: Vector3 = player.get_move_direction()
	assert(stick_direction.dot(world.camera_forward()) > 0.99, "« avant » != axe caméra : %s" % stick_direction)
	var start: Vector3 = player.global_position
	for _frame: int in 24:
		await get_tree().physics_frame
	var travelled: Vector3 = player.global_position - start
	assert(travelled.length() > 0.5, "le héros n'a pas avancé (%.2f m)" % travelled.length())
	var horizontal_travel: Vector3 = Vector3(travelled.x, 0.0, travelled.z).normalized()
	var horizontal_camera: Vector3 = Vector3(world.camera_forward().x, 0.0,
		world.camera_forward().z).normalized()
	assert(horizontal_travel.dot(horizontal_camera) > 0.95, "avance hors axe horizontal caméra")
	var body: Node3D = player.get_node("BodyVisual") as Node3D
	# L'avant visuel dépend de l'asset (le FBX Mixamo Sakalava fait face à +Z).
	var forward_dot: float = maxf(body.global_basis.z.dot(horizontal_camera),
		(-body.global_basis.z).dot(horizontal_camera))
	assert(forward_dot > 0.85, "modèle pas tourné vers son déplacement (dot=%.2f)" % forward_dot)

	Input.action_release("move_up")
	Input.action_press("shoot")
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(player.cooldown > 0.0, "attaque inopérante")
	Input.action_release("shoot")

	# --- action contextuelle ---------------------------------------------------
	Input.action_press("action_button")
	await get_tree().physics_frame
	Input.action_release("action_button")

	# --- HUD -------------------------------------------------------------------
	await get_tree().process_frame
	await get_tree().process_frame
	assert(not world.hud.stats_label.text.is_empty(), "HUD sans statistiques")
	assert(not world.hud.hint_label.text.is_empty(), "HUD sans aide contextuelle")
	_drop(world)
