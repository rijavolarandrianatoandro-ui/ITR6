class_name HudButtons
extends RefCounted

## Câblage des boutons du HUD vers le joueur et le monde (attaque, action, annuler,
## craft, zoom) et barre de capacités du clan, créée à la volée.
## Responsabilité unique : transformer un appui de bouton en intention de jeu.

var ability: HudAbility = null

var _hud: GameHud = null
var _player: Player = null


func setup(hud: GameHud) -> void:
	_hud = hud
	ability = HudAbility.new()
	ability.setup(hud)
	hud.attack_button.pressed.connect(_on_attack)
	hud.action_button.pressed.connect(_on_action)
	hud.cancel_button.pressed.connect(_on_cancel)
	hud.craft_button.pressed.connect(_on_craft)
	hud.zoom_in_button.pressed.connect(_on_zoom_in)
	hud.zoom_out_button.pressed.connect(_on_zoom_out)
	hud.craft_menu.craft_requested.connect(_on_craft_done)


func bind_player(player: Player) -> void:
	_player = player
	ability.bind_player(player)


## Rafraîchit l'état des capacités (nom ou secondes restantes).
func paint() -> void:
	ability.refresh()


func _on_attack() -> void:
	if _player != null:
		_player.attack()


func _on_action() -> void:
	if _player == null:
		return
	if _hud.craft_menu.visible:
		_hud.craft_menu.close()
		return
	_player.do_action()


func _on_cancel() -> void:
	if _hud.craft_menu.visible:
		_hud.craft_menu.close()
		return
	if _player != null:
		_player.cancel_action()
		_hud.prompts.hint("Action annulée.")


func _on_craft() -> void:
	_hud.craft_menu.toggle()


func _on_craft_done(_item: int) -> void:
	_hud.stats.refresh_from_player()


func _on_zoom_in() -> void: _zoom(1.15)
func _on_zoom_out() -> void: _zoom(1.0 / 1.15)


func _zoom(factor: float) -> void:
	if _hud.world != null:
		_hud.world.call("zoom_by", factor)
