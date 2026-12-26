extends Node

const MENU_SCENE: PackedScene = preload("res://src/ui/main_menu.tscn")


func _make_menu() -> MainMenu:
	var menu: MainMenu = MENU_SCENE.instantiate() as MainMenu
	add_child(menu)
	return menu


func test_primary_buttons_switch_pages() -> void:
	var menu: MainMenu = _make_menu()
	await get_tree().process_frame
	var root: Control = menu.get_node("MenuPanel/Pages/RootPage") as Control
	(menu.get_node("MenuPanel/Pages/RootPage/PlayButton") as Button).pressed.emit()
	assert(menu.page == MainMenu.Page.PLAY)
	assert(menu.get_node("MenuPanel/Pages/PlayPage").visible)
	(menu.get_node("MenuPanel/Pages/PlayPage/BackButton") as Button).pressed.emit()
	(menu.get_node("MenuPanel/Pages/RootPage/OptionsButton") as Button).pressed.emit()
	assert(menu.page == MainMenu.Page.OPTIONS)
	(menu.get_node("MenuPanel/Pages/RootPage/CreditsButton") as Button).pressed.emit()
	assert(menu.page == MainMenu.Page.CREDITS)
	assert(root.visible == false)
	menu.queue_free()


func test_bot_slider_value_updates() -> void:
	var menu: MainMenu = _make_menu()
	await get_tree().process_frame
	menu._show_page(MainMenu.Page.PLAY)
	menu.bots_slider.value = 9.0
	assert(menu.bots_value.text == "9")
	menu.queue_free()


func test_options_language_and_credits_are_exact() -> void:
	var menu: MainMenu = _make_menu()
	await get_tree().process_frame
	menu.language_option.select(1)
	menu._set_language(1)
	assert(TranslationServer.get_locale() == "en")
	var credits: Label = menu.get_node("MenuPanel/Pages/CreditsPage/CreditsNames") as Label
	assert(credits.text == "Rithers\nKerney")
	menu.queue_free()
