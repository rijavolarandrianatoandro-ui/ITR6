class_name Prototype3DHud
extends CanvasLayer

## Interface du jeu 3D : état du héros, aide contextuelle, boutons de craft et
## résultat de la partie, plus les panneaux tactiles (les deux boutons de
## sélection du héros, puis le joystick et les quatre boutons de « Jouer »).
## Tout est construit en code, comme le reste du jeu.

const HINTS: Dictionary = {
	Prototype3DControl.Mode.GOD: "Touche ton personnage (ou Entrée) : bouton « Controler » ou « Jouer »",
	Prototype3DControl.Mode.TAP: "Touche la carte : il ira là-bas  •  cercle blanc = ton héros  •  Échap : retour",
	Prototype3DControl.Mode.PLAY: "Joystick gauche  •  Glisse caméra  •  JUMP : saut  •  A : action  •  1 : attaque  •  👊 : poing/arme  •  2 : capacité  •  S : super  •  (énergie se recharge)",
}

var world: Prototype3D = null
var player: Prototype3DActor = null

var stats_label: Label = null
var level_label: Label = null
var xp_bar: ProgressBar = null
var energy_bar: ProgressBar = null
var energy_label: Label = null
var hint_label: Label = null
var result_label: Label = null
var notice_label: Label = null
var selection: Prototype3DSelectionUi = null
var play: Prototype3DPlayUi = null

var _timer: float = 0.0
var _notice_left: float = 0.0


func setup(owner_world: Prototype3D, hero: Prototype3DActor) -> void:
	world = owner_world
	player = hero
	_build_panel()
	_build_hint()
	_build_craft()
	_build_selection()
	_build_play()
	_build_zoom_controls()
	world.control.selection_changed.connect(_on_selection_changed)
	player.changed.connect(_refresh)
	on_mode_changed(world.control.mode)
	_refresh()


## Le HUD se réorganise quand on change de façon de jouer.
func set_spectator_mode(enabled: bool) -> void:
	if not enabled:
		return
	if selection != null:
		selection.hide_buttons()
	if play != null:
		play.hide()
	if hint_label != null:
		hint_label.text = "Échap : retour au menu"
	if result_label != null:
		result_label.visible = false


func on_mode_changed(mode: int) -> void:
	if GameState.is_bot_vs_bot():
		set_spectator_mode(true)
		return
	if mode != Prototype3DControl.Mode.GOD and selection != null:
		selection.hide_buttons()
	if play != null:
		play.visible = mode == Prototype3DControl.Mode.PLAY
	if hint_label != null:
		hint_label.text = _hint_text()


## Zone des commandes tactiles : le jeu y renonce pour laisser faire l'interface.
## On parcourt tous les contrôles qui prennent la souris : un bouton ajouté plus
## tard est donc réservé automatiquement, sans rien à tenir à jour.
func blocks_pointer(at: Vector2) -> bool:
	if play != null and play.blocks_pointer(at):
		return true
	if selection != null and selection.blocks_pointer(at):
		return true
	return _control_under(at, self)


func _control_under(at: Vector2, node: Node) -> bool:
	for child: Node in node.get_children():
		if child is Control:
			var control: Control = child
			if control.visible and (control.mouse_filter != Control.MOUSE_FILTER_IGNORE \
					or control is PanelContainer or control is Panel) \
					and control.get_global_rect().has_point(at):
				return true
		if _control_under(at, child):
			return true
	return false


## Cache les deux boutons du héros (on entre dans une autre façon de jouer).
func hide_selection() -> void:
	if selection != null:
		selection.hide_buttons()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0 and player != null:
		_timer = 0.2
		_refresh()
	if selection != null and selection.is_shown():
		_place_selection()
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			notice_label.visible = false


# --- contenu -----------------------------------------------------------------

func _refresh() -> void:
	if GameState.is_bot_vs_bot():
		stats_label.text = "SPECTATEUR | Équipes %d | Bots actifs %d" % [GameState.bot_team_count, world.bots_alive()]
		level_label.visible = false
		xp_bar.visible = false
		energy_label.visible = false
		energy_bar.visible = false
		return
	level_label.visible = true
	xp_bar.visible = true
	energy_label.visible = true
	energy_bar.visible = true
	var weapon_name: String = Crafting.weapon_name(player.weapon)
	stats_label.text = "%d/%d PV | EN %d/%d | B %d | P %d | %s | Bots %d" % [
		int(player.hp), int(player.hp_max), int(player.energy), int(player.energy_max),
		player.wood, player.stone, weapon_name, world.bots_alive()]
	if player.progress != null:
		level_label.text = "%s  •  %s" % [player.progress.summary(),
			SuperAbility.label(player.clan)]
		xp_bar.value = player.progress.ratio()
	energy_bar.value = player.energy_ratio()
	energy_label.text = "Énergie %d/%d (recharge auto)" % [int(player.energy), int(player.energy_max)]
	if play != null:
		play.set_energy_state(player.energy, player.ENERGY_COST_ATTACK,
			player.ENERGY_COST_ABILITY, player.ENERGY_COST_SUPER,
			player.progress != null and not player.progress.super_unlocked())
	hint_label.text = _hint_text()
	if not player.alive:
		result_label.text = "ÉLIMINÉ"
		result_label.visible = true
	elif world.bots_alive() == 0:
		result_label.text = "VICTOIRE"
		result_label.visible = true


## Message bref au centre de l'écran (super pouvoir verrouillé, action impossible).
func _notice(text: String) -> void:
	notice_label.text = text
	notice_label.visible = true
	_notice_left = 1.8


func _hint_text() -> String:
	return String(HINTS.get(world.control.mode, ""))


func _build_panel() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.position = Vector2(16.0, 14.0)
	panel.custom_minimum_size = Vector2(470.0, 34.0)
	panel.size = Vector2(470.0, 34.0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(panel)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_child(stack)
	stats_label = Label.new()
	stats_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_label.add_theme_font_size_override("font_size", 16)
	stack.add_child(stats_label)
	level_label = Label.new()
	level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_label.add_theme_font_size_override("font_size", 14)
	level_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.5))
	stack.add_child(level_label)
	xp_bar = ProgressBar.new()
	xp_bar.max_value = 1.0
	xp_bar.value = 0.0
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(400.0, 10.0)
	stack.add_child(xp_bar)
	energy_label = Label.new()
	energy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_label.add_theme_font_size_override("font_size", 13)
	energy_label.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	energy_label.text = "Énergie"
	stack.add_child(energy_label)
	energy_bar = ProgressBar.new()
	energy_bar.max_value = 1.0
	energy_bar.value = 1.0
	energy_bar.show_percentage = false
	energy_bar.custom_minimum_size = Vector2(400.0, 10.0)
	stack.add_child(energy_bar)
	if GameState.is_bot_vs_bot():
		level_label.visible = false
		xp_bar.visible = false
		energy_label.visible = false
		energy_bar.visible = false
	notice_label = Label.new()
	notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_label.position = Vector2(0.0, 190.0)
	notice_label.size = Vector2(760.0, 40.0)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.add_theme_font_size_override("font_size", 20)
	notice_label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.55))
	notice_label.visible = false
	add_child(notice_label)
	result_label = Label.new()
	result_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_label.position = Vector2(0.0, 96.0)
	result_label.size = Vector2(700.0, 60.0)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 28)
	result_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38))
	result_label.visible = false
	add_child(result_label)


func _build_zoom_controls() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.position = Vector2(16.0, 180.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var zoom_in_button: Button = Button.new()
	zoom_in_button.text = "+"
	zoom_in_button.focus_mode = Control.FOCUS_NONE
	zoom_in_button.pressed.connect(func() -> void: world.zoom_in())
	row.add_child(zoom_in_button)
	var zoom_out_button: Button = Button.new()
	zoom_out_button.text = "−"
	zoom_out_button.focus_mode = Control.FOCUS_NONE
	zoom_out_button.pressed.connect(func() -> void: world.zoom_out())
	row.add_child(zoom_out_button)


func _build_hint() -> void:
	hint_label = Label.new()
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.position = Vector2(16.0, 140.0)
	hint_label.size = Vector2(760.0, 40.0)
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.99))
	add_child(hint_label)


func _build_craft() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.visible = not GameState.is_bot_vs_bot()
	row.position = Vector2(16.0, 96.0)
	add_child(row)
	for item: int in [Crafting.Item.SPEAR, Crafting.Item.BOW, Crafting.Item.SHIELD]:
		var button: Button = Button.new()
		button.text = ["Lance", "Arc", "Bouclier"][item]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_craft.bind(item))
		row.add_child(button)


func _build_selection() -> void:
	selection = Prototype3DSelectionUi.new()
	add_child(selection)
	selection.setup()
	selection.chosen.connect(_on_mode_chosen)
	selection.dismissed.connect(_on_dismissed)


## Joystick virtuel et quatre boutons ronds : les commandes du mode « Jouer ».
func _build_play() -> void:
	play = Prototype3DPlayUi.new()
	add_child(play)
	play.setup()
	play.visible = world.control.mode == Prototype3DControl.Mode.PLAY
	play.action_pressed.connect(_on_action)
	play.attack_pressed.connect(_on_attack)
	play.special_pressed.connect(_on_special)
	play.fist_pressed.connect(_on_fist)
	play.super_pressed.connect(_on_super)
	play.jump_pressed.connect(_on_jump)
	play.jump_released.connect(_on_jump_released)
	play.return_to_god_pressed.connect(_on_return_to_god)


func _on_action() -> void:
	if player != null and not player.do_action():
		_notice("Rien à faire ici : approche-toi d'une ressource")


func _on_attack() -> void:
	if player != null:
		player.attack()


func _on_fist() -> void:
	if player != null:
		player.fist_attack()


func _on_special() -> void:
	if player != null:
		player.cast_ability(0)


func _on_jump() -> void:
	if player == null or not player.alive:
		return
	if world != null and world.is_water_at(player.global_position):
		player.jump_requested = false
		player.jump_held_touch = false
		player.jump_held = false
		return
	player.jump_requested = true
	player.jump_held_touch = true
	player.jump_held = true


func _on_jump_released() -> void:
	if player != null:
		player.jump_held_touch = false
		player.jump_held = false


func _on_return_to_god() -> void:
	if world != null and world.control.mode == Prototype3DControl.Mode.PLAY:
		world.back_to_god()


func _on_super() -> void:
	if player == null:
		return
	if player.progress != null and not player.progress.super_unlocked():
		_notice("Super pouvoir : niveau %d requis" % PlayerProgress.SUPER_LEVEL)
		return
	if not player.cast_super():
		_notice("Super pouvoir en recharge (%s)" % player.super_state())


func _place_selection() -> void:
	if not world.control.selected or player == null or not player.alive \
			or world.camera.is_position_behind(player.global_position):
		selection.hide_buttons()
		return
	selection.show_at(world.control.hero_screen_position(), get_viewport().get_visible_rect().size)


func _craft(item: int) -> void:
	if player != null:
		player.craft(item)
		_refresh()


func _on_selection_changed(selected: bool) -> void:
	if selected:
		_place_selection()
	elif selection != null:
		selection.hide_buttons()


func _on_mode_chosen(mode: int) -> void:
	world.choose_mode(mode)


func _on_dismissed() -> void:
	world.control.deselect()
