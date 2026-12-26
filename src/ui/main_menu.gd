class_name MainMenu
extends Control

## Menu principal : jouer en local, options, credits.

const WORLD_SCENE: String = "res://src/world/prototype_3d.tscn"

enum Page { ROOT, PLAY, OPTIONS, CREDITS }

@onready var root_page: Control = $MenuPanel/Pages/RootPage
@onready var play_page: Control = $MenuPanel/Pages/PlayPage
@onready var options_page: Control = $MenuPanel/Pages/OptionsPage
@onready var credits_page: Control = $MenuPanel/Pages/CreditsPage
@onready var language_option: OptionButton = $MenuPanel/Pages/OptionsPage/LanguageOption
@onready var local_button: Button = $MenuPanel/Pages/PlayPage/LocalButton
@onready var bots_slider: HSlider = $MenuPanel/Pages/PlayPage/BotsSlider
@onready var bots_value: Label = $MenuPanel/Pages/PlayPage/BotsValue
@onready var map_option: OptionButton = $MenuPanel/Pages/PlayPage/MapOption

var page: int = Page.ROOT
var clan: int = ClanData.Clan.WARRIOR


func _ready() -> void:
	$MenuPanel.visible = true
	$MenuPanel/Pages/RootPage/PlayButton.pressed.connect(_show_page.bind(Page.PLAY))
	$MenuPanel/Pages/RootPage/OptionsButton.pressed.connect(_show_page.bind(Page.OPTIONS))
	$MenuPanel/Pages/RootPage/CreditsButton.pressed.connect(_show_page.bind(Page.CREDITS))
	for back_button: Button in [$MenuPanel/Pages/PlayPage/BackButton, $MenuPanel/Pages/OptionsPage/OptionsBackButton, $MenuPanel/Pages/CreditsPage/CreditsBackButton]:
		back_button.pressed.connect(_show_page.bind(Page.ROOT))
	local_button.pressed.connect(_start_local)
	bots_slider.value_changed.connect(_update_bot_count)
	_update_bot_count(bots_slider.value)
	language_option.item_selected.connect(_set_language)
	_show_page(Page.ROOT)


func _show_page(new_page: int) -> void:
	page = new_page
	root_page.visible = page == Page.ROOT
	play_page.visible = page == Page.PLAY
	options_page.visible = page == Page.OPTIONS
	credits_page.visible = page == Page.CREDITS


func prepare_match() -> String:
	GameState.start_solo(clan, int(bots_slider.value), map_option.get_selected_id())
	return WORLD_SCENE


func _start_local() -> void:
	prepare_match()
	get_tree().change_scene_to_file(WORLD_SCENE)


func _update_bot_count(value: float) -> void:
	bots_value.text = "%d" % int(value)


func select_clan(clan_id: int) -> void:
	clan = clan_id


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		if page == Page.PLAY:
			_start_local()


func _set_language(index: int) -> void:
	var locale: String = "fr" if index == 0 else "en"
	TranslationServer.set_locale(locale)
