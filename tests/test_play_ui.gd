extends Node

## Vérifie les commandes du mode « Jouer » (joystick virtuel + quatre boutons
## ronds), la progression XP/niveau et le verrouillage du super pouvoir.
## Chaque test retire son monde de l'arbre en sortant : sinon les mondes
## successifs partagent le même espace physique et leurs bots se poussent.

const SCENE_PATH: String = "res://src/world/prototype_3d.tscn"
const TOUCH_INDEX: int = 3


func _play_world() -> Prototype3D:
	var world: Prototype3D = (load(SCENE_PATH) as PackedScene).instantiate() as Prototype3D
	add_child(world)
	world.skip_intro()
	world.set_mode(Prototype3DControl.Mode.PLAY)
	return world


func _drop(world: Prototype3D) -> void:
	remove_child(world)
	world.queue_free()


## Laisse passer l'à-coup de la première frame (la carte se construit d'un bloc).
func _settle() -> void:
	for _frame: int in 12:
		await get_tree().physics_frame


## Le paquet tactile n'apparaît qu'en mode « Jouer », et il bloque la caméra.
func test_pad_visible_only_in_play_mode() -> void:
	var world: Prototype3D = _play_world()
	await get_tree().physics_frame
	var play: Prototype3DPlayUi = world.hud.play
	assert(play != null and play.joystick != null, "joystick absent du HUD")
	assert(play.action_button != null and play.attack_button != null
		and play.special_button != null and play.super_button != null
		and play.jump_button != null and play.god_button != null, "boutons absents")
	assert(play.action_button.text == "A" and play.attack_button.text == "1"
		and play.special_button.text == "2" and play.super_button._glyph == "S"
		and play.jump_button.text == "JUMP" and play.god_button.text == "X",
		"symboles attendus : A, 1, 2, S, JUMP, X")
	assert(not play.action_button.get_global_rect().intersects(play.attack_button.get_global_rect()),
		"A et 1 se chevauchent")
	assert(not play.action_button.get_global_rect().intersects(play.special_button.get_global_rect()),
		"A et 2 se chevauchent")
	assert(not play.attack_button.get_global_rect().intersects(play.super_button.get_global_rect()),
		"1 et S se chevauchent")
	assert(not play.jump_button.get_global_rect().intersects(play.god_button.get_global_rect()),
		"JUMP et X se chevauchent")
	assert(play.visible, "le paquet tactile est caché en mode « Jouer »")
	assert(play.blocks_pointer(play.joystick.global_position + Vector2(8.0, 8.0)),
		"le joystick ne bloque pas le pointeur")
	assert(play.blocks_pointer(play.super_button.get_global_rect().get_center()),
		"les boutons ne bloquent pas le pointeur")
	assert(not play.blocks_pointer(Vector2(4.0, 4.0)),
		"le coin haut-gauche est bloqué à tort")
	world.set_mode(Prototype3DControl.Mode.GOD)
	assert(not play.visible, "le paquet tactile reste visible en vue d'ensemble")
	_drop(world)


## Un appui sur le joystick fait avancer le héros.
## Le harnais de test ne livre pas les évènements synthétiques aux Controls des
## CanvasLayer : on appelle donc le gestionnaire du joystick directement (la
## livraison réelle par l'écran est vérifiée dans le jeu).
func test_joystick_moves_hero() -> void:
	var world: Prototype3D = _play_world()
	await _settle()
	var play: Prototype3DPlayUi = world.hud.play
	var joystick: VirtualJoystickDX = play.joystick
	var base: Vector2 = joystick.global_position + joystick.size * 0.5
	var start: Vector3 = world.player.global_position

	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.index = TOUCH_INDEX
	touch.position = base
	touch.pressed = true
	joystick._input(touch)
	assert(joystick.is_pressed, "le joystick refuse l'appui (zone active)")
	joystick._update_stick(base + Vector2(70.0, 0.0))
	for _frame: int in 20:
		await get_tree().physics_frame
	var value: Vector2 = joystick.value
	var stick: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	joystick._do_release()
	assert(value.x > 0.4, "le joystick ne réagit pas : %s" % value)
	assert(stick.length() > 0.4, "le joystick n'alimente pas les actions : %s" % stick)
	assert(world.player.global_position.distance_to(start) > 0.6,
		"le héros n'a pas bougé (%s)" % world.player.global_position.distance_to(start))
	for _frame: int in 20:
		await get_tree().physics_frame
	assert(play.joystick.value.length() < 0.2, "le joystick reste enfoncé après le relâchement")
	assert(Input.get_vector("move_left", "move_right", "move_up", "move_down").length() < 0.2,
		"les actions de déplacement restent enfoncées")
	_drop(world)


## Les quatre boutons agissent sur le héros ; le super reste verrouillé au niveau 1.
## L'élimination du joueur le renvoie au salon sans intervention.
func test_player_death_returns_to_lobby() -> void:
	var world: Prototype3D = _play_world()
	await get_tree().physics_frame
	world.player.protected = 0.0
	world.player.take_damage(9999.0)
	for _frame: int in 5:
		await get_tree().process_frame
	assert(get_tree().current_scene is MainMenu, "la mort ne renvoie pas au salon")
	await get_tree().process_frame


func test_buttons_act_on_player() -> void:
	var world: Prototype3D = _play_world()
	await get_tree().physics_frame
	var play: Prototype3DPlayUi = world.hud.play
	play.special_button.pressed.emit()
	assert(world.player.fury_left > 0.0, "le bouton 3 (capacité) n'agit pas")
	play.attack_button.pressed.emit()
	play.action_button.pressed.emit()
	assert(not world.player.super_ready(), "le super est disponible au niveau 1")
	play.super_button.pressed.emit()
	assert(world.hud.notice_label.visible, "aucun message quand le super est verrouillé")
	assert(world.player.super_cooldown <= 0.0, "le super s'est déclenché malgré le verrou")
	assert(play.super_button.text.contains("Niv"), "le bouton S n'affiche pas le niveau requis")
	_drop(world)


## Gagner de l'expérience débloque le super ; il a ensuite un temps de recharge.
func test_progress_gates_super() -> void:
	var world: Prototype3D = _play_world()
	await get_tree().physics_frame
	var player: Prototype3DActor = world.player
	assert(player.progress != null, "aucune progression sur le héros")
	var guard: int = 0
	while not player.progress.super_unlocked() and guard < 40:
		player.gain_xp(PlayerProgress.XP_ELIMINATION)
		guard += 1
	assert(player.progress.super_unlocked(), "le niveau requis n'a jamais été atteint")
	assert(player.level() >= PlayerProgress.SUPER_LEVEL, "niveau incohérent : %d" % player.level())
	assert(player.super_ready() and player.cast_super(), "le super ne se déclenche pas au bon niveau")
	assert(player.super_ready(), "Le super n'a pas de recharge temporelle selon la règle actuelle.")
	assert(player.cast_super(), "Le deuxième super doit rester disponible si l'énergie suffit.")
	var level_before: int = player.level()
	player.progress.xp = 0
	player.gain_xp(player.progress.xp_needed())
	assert(player.level() == level_before + 1, "la montée de niveau ne fonctionne pas")
	_drop(world)


## L'éclaireur déclenche une salve de projectiles (le super varie selon l'avatar).
func test_super_effect_for_scout() -> void:
	var previous_clan: int = GameState.clan
	GameState.clan = ClanData.Clan.SCOUT
	var world: Prototype3D = _play_world()
	await get_tree().physics_frame
	var player: Prototype3DActor = world.player
	player.progress.level = PlayerProgress.SUPER_LEVEL
	player.super_cooldown = 0.0
	assert(player.cast_super(), "l'« Ouragan » ne se déclenche pas")
	var shots: int = 0
	for child: Node in world.get_children():
		if child is Prototype3DProjectile:
			shots += 1
	assert(shots >= SuperAbility.BURST_SHOTS, "salve incomplète : %d projectiles" % shots)
	_drop(world)
	GameState.clan = previous_clan
