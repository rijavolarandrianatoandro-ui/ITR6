class_name Prototype3DControl
extends RefCounted

## Façon de jouer au héros : « Dieu » (on observe et on ne pilote rien), « Controler »
## (on touche la carte et le héros y va) et « Jouer » (joystick et boutons).
## C'est aussi ici que vit la sélection du héros — le nôtre uniquement — et la
## distinction entre un appui simple (action) et un glissement (caméra) : un appui
## est un appui tant que le doigt n'a pas bougé, quelle que soit sa durée.

enum Mode { INTRO, GOD, TAP, PLAY }

const TAP_SLOP: float = 18.0
## Rayon d'appui autour du héros : large, parce qu'au doigt on ne vise pas au pixel.
const PICK_RADIUS: float = 84.0
const NO_GROUND: Vector3 = Vector3(INF, INF, INF)
const MOUSE_POINTER_ID: int = -100

signal mode_changed(mode: int)
signal selection_changed(selected: bool)

var world: Prototype3D = null
var hero: Prototype3DActor = null
var mode: int = Mode.INTRO
var selected: bool = false

var _pressed: bool = false
var _travelled: float = 0.0
var _last_at: Vector2 = Vector2.ZERO
# Suivi d'un seul pointeur (souris ou doigt) pour que le joystick tactile
# n'entraîne pas la caméra en orbite (multi-touch).
var _pointer_id: int = -1


func setup(owner_world: Prototype3D, actor: Prototype3DActor) -> void:
	world = owner_world
	hero = actor


func set_mode(new_mode: int) -> void:
	if mode == new_mode:
		return
	mode = new_mode
	if mode != Mode.GOD:
		selected = false
	_refresh_marker()
	mode_changed.emit(mode)


## Sélection du héros (elle affiche les boutons « Controler » et « Jouer »).
func select() -> void:
	select_actor(hero)


func select_actor(actor: Prototype3DActor) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.alive or actor.is_bot:
		return
	var changed_hero: bool = actor != hero
	hero = actor
	if changed_hero and world != null:
		# La caméra "Jouer" doit suivre le héros sélectionné.
		world.rig.target = hero
	if selected and not changed_hero:
		return
	selected = true
	_refresh_marker()
	selection_changed.emit(true)


func deselect() -> void:
	if not selected:
		return
	selected = false
	_refresh_marker()
	selection_changed.emit(false)


func _exit_control_to_selection() -> void:
	# Sort du mode Contrôler en revenant à la vue Dieu avec le héros sélectionné,
	# pour ré-afficher le choix Jouer / Contrôler.
	if world == null:
		return
	world.set_mode(Mode.GOD)
	select_actor(hero)


# --- entrées pointeur (souris et tactile) ------------------------------------

func pointer_pressed(position: Vector2, pointer_id: int = MOUSE_POINTER_ID) -> void:
	# Un appui sur le joystick ou les boutons ne concerne pas la caméra/orbite.
	if world.blocks_pointer(position):
		return
	# On ne suit qu'un seul pointeur à la fois (évite les sauts quand un autre
	# doigt pilote le joystick en même temps).
	if _pressed:
		return
	_pressed = true
	_pointer_id = pointer_id
	_travelled = 0.0
	_last_at = position


func pointer_moved(position: Vector2, pointer_id: int = MOUSE_POINTER_ID) -> void:
	if not _pressed or pointer_id != _pointer_id:
		return
	var delta: Vector2 = position - _last_at
	_last_at = position
	_travelled += delta.length()
	look(delta)


## Fait tourner (ou glisser) la caméra : glissement à l'écran, ou bouton droit.
## En mode Jouer, c'est une orbite autour du héros (souris/tactile), sans faire
## tourner le personnage lui-même : seul le déplacement oriente le perso.
func look(delta: Vector2) -> void:
	if mode == Mode.PLAY:
		world.rig.look_around(delta)
	elif mode == Mode.GOD or mode == Mode.TAP:
		world.god.pan(delta)


func pointer_released(position: Vector2, pointer_id: int = MOUSE_POINTER_ID) -> void:
	if not _pressed or pointer_id != _pointer_id:
		return
	_pressed = false
	_pointer_id = -1
	_last_at = position
	if _travelled > TAP_SLOP:
		return
	_handle_tap(position)


func _handle_tap(position: Vector2) -> void:
	match mode:
		Mode.INTRO:
			pass
		Mode.GOD:
			var picked: Prototype3DActor = actor_at(position)
			if picked != null:
				if selected and picked == hero:
					# Appuyer de nouveau sur le héros sélectionné ferme le choix.
					deselect()
				else:
					select_actor(picked)
			else:
				deselect()
		Mode.TAP:
			var picked: Prototype3DActor = actor_at(position)
			if picked != null and picked == hero:
				# Rappuyer sur le héros contrôlé sort du mode Contrôler
				# et ré-affiche le choix Jouer / Contrôler.
				_exit_control_to_selection()
			elif picked != null:
				# Sélectionner un autre héros à proximité : sort du contrôle
				# et affiche son choix Jouer / Contrôler.
				if world != null:
					world.set_mode(Mode.GOD)
				select_actor(picked)
			else:
				order_at(position)
		_:
			pass


# --- requêtes ----------------------------------------------------------------

## Envoie le héros à l'endroit touché et marque le sol deux secondes.
func order_at(screen: Vector2) -> bool:
	var point: Vector3 = ground_point(screen)
	if point == NO_GROUND or hero == null or not hero.alive:
		return false
	hero.order_move_to(point)
	world.marker.flash(point)
	return true


func has_ground(point: Vector3) -> bool:
	return point != NO_GROUND


## Point du sol sous un point de l'écran (NO_GROUND si le rayon ne le touche pas).
func ground_point(screen: Vector2) -> Vector3:
	var origin: Vector3 = world.camera.project_ray_origin(screen)
	var ray: Vector3 = world.camera.project_ray_normal(screen)
	if ray.y >= -0.0001:
		return NO_GROUND
	var previous_distance: float = 0.0
	var initial_gap: float = origin.y - world.builder.sample_height(origin)
	if initial_gap <= 0.0:
		return NO_GROUND
	var distance: float = 4.0
	while distance <= 500.0:
		var point: Vector3 = origin + ray * distance
		var gap: float = point.y - world.builder.sample_height(point)
		if gap <= 0.0:
			var low: float = previous_distance
			var high: float = distance
			for _iteration: int in 12:
				var middle: float = (low + high) * 0.5
				var middle_point: Vector3 = origin + ray * middle
				var middle_gap: float = middle_point.y - world.builder.sample_height(middle_point)
				if middle_gap > 0.0:
					low = middle
				else:
					high = middle
			var ground: Vector3 = origin + ray * high
			ground.y = world.builder.sample_height(ground)
			return ground
		previous_distance = distance
		distance += 4.0
	return NO_GROUND


func hero_screen_position() -> Vector2:
	return world.camera.unproject_position(hero.global_position + Vector3.UP * 1.1)


func is_hero_at(screen: Vector2) -> bool:
	if hero == null or not hero.alive or world.camera.is_position_behind(hero.global_position):
		return false
	return hero_screen_position().distance_to(screen) <= PICK_RADIUS


## Héros jouable (non-bot) sous le pointeur, le plus proche du centre du tap.
func actor_at(screen: Vector2) -> Prototype3DActor:
	var candidates: Array[Prototype3DActor] = []
	if hero != null:
		candidates.append(hero)
	if world != null:
		for node: Node in world.get_tree().get_nodes_in_group("prototype_damageable"):
			if node is Prototype3DActor:
				var actor: Prototype3DActor = node as Prototype3DActor
				if not actor.is_bot and actor not in candidates:
					candidates.append(actor)
	var best: Prototype3DActor = null
	var best_dist: float = PICK_RADIUS
	for actor: Prototype3DActor in candidates:
		if actor == null or not is_instance_valid(actor) or not actor.alive:
			continue
		if world.camera.is_position_behind(actor.global_position):
			continue
		var dist: float = world.camera.unproject_position(actor.global_position + Vector3.UP * 1.1).distance_to(screen)
		if dist <= best_dist:
			best_dist = dist
			best = actor
	return best


func _refresh_marker() -> void:
	if mode == Mode.TAP or selected:
		world.marker.attach(hero)
	else:
		world.marker.detach()
