extends Node

const MENU_SCENE: PackedScene = preload("res://src/ui/main_menu.tscn")


func _make_menu() -> MainMenu:
	var menu: MainMenu = MENU_SCENE.instantiate() as MainMenu
	add_child(menu)
	return menu


func test_root_has_only_three_primary_actions() -> void:
	var menu: MainMenu = _make_menu()
	await get_tree().process_frame
	var root: Control = menu.get_node("MenuPanel/Pages/RootPage") as Control
	var visible_buttons: Array[String] = []
	for child: Node in root.get_children():
		if child is Button and (child as Button).visible:
			visible_buttons.append(child.name)
	assert(visible_buttons.size() == 3)
	assert(visible_buttons.has("PlayButton"))
	assert(visible_buttons.has("OptionsButton"))
	assert(visible_buttons.has("CreditsButton"))
	menu.queue_free()


func test_pages_show_requested_content() -> void:
	var menu: MainMenu = _make_menu()
	await get_tree().process_frame
	menu._show_page(MainMenu.Page.PLAY)
	assert(menu.get_node("MenuPanel/Pages/PlayPage").visible)
	menu._show_page(MainMenu.Page.OPTIONS)
	assert(menu.get_node("MenuPanel/Pages/OptionsPage/LanguageOption") != null)
	menu._show_page(MainMenu.Page.CREDITS)
	var credits: Label = menu.get_node("MenuPanel/Pages/CreditsPage/CreditsNames") as Label
	assert(credits.text == "Rithers\nKerney")
	menu.queue_free()
