class_name Prototype3DHud
extends CanvasLayer

## Interface légère de la partie 3D : ressources, santé, zone et craft.

var world: Prototype3D = null
var player: Prototype3DActor = null
var stats_label: Label = null
var result_label: Label = null
var _timer: float = 0.0


func setup(owner_world: Prototype3D, hero: Prototype3DActor) -> void:
	world = owner_world
	player = hero
	_build_panel()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or player == null:
		return
	_timer = 0.2
	var weapon_name: String = Crafting.weapon_name(player.weapon)
	stats_label.text = "%d/%d | B %d | P %d | %s | Bot %d | Z %d" % [
		int(player.hp), int(player.hp_max), player.wood, player.stone,
		weapon_name, world.bots_alive(), int(world.zone_radius)]
	if not player.alive:
		result_label.text = "ÉLIMINÉ"
		result_label.visible = true
	elif world.bots_alive() == 0:
		result_label.text = "VICTOIRE"
		result_label.visible = true


func _build_panel() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(18.0, 16.0)
	panel.custom_minimum_size = Vector2(470.0, 78.0)
	add_child(panel)
	var stack: VBoxContainer = VBoxContainer.new()
	panel.add_child(stack)
	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 16)
	stack.add_child(stats_label)
	result_label = Label.new()
	result_label.position = Vector2(0.0, 110.0)
	result_label.size = Vector2(720.0, 60.0)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 28)
	result_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38))
	result_label.visible = false
	add_child(result_label)
	_build_craft_buttons()


func _build_craft_buttons() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.position = Vector2(18.0, 108.0)
	add_child(row)
	for item: int in [Crafting.Item.SPEAR, Crafting.Item.BOW, Crafting.Item.SHIELD]:
		var button: Button = Button.new()
		button.text = ["Lance", "Arc", "Bouclier"][item]
		button.pressed.connect(_craft.bind(item))
		row.add_child(button)


func _craft(item: int) -> void:
	if player != null:
		player.craft(item)
