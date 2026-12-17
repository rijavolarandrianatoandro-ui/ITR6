class_name HudZone
extends RefCounted

## Bandeau de zone du HUD : temps restant avant la fin du rétrécissement, et alerte
## rouge dès que le joueur local se trouve en dehors de la zone.
## Responsabilité unique : ces deux messages, aucune règle de jeu.

const SAFE_COLOR: Color = Color(0.85, 0.9, 1.0)
const DANGER_COLOR: Color = Color(1.0, 0.35, 0.3)

var _label: Label = null
var _world: World = null
var _player: Player = null


func setup(hud: GameHud) -> void:
	_label = hud.get_node_or_null("ZoneLabel") as Label


func bind_world(world: World) -> void:
	_world = world
	if world != null and world.zone != null and not world.zone.changed.is_connected(_on_zone_changed):
		world.zone.changed.connect(_on_zone_changed)


func bind_player(player: Player) -> void:
	_player = player


## Affiche « ZONE — m:ss » dedans, « HORS ZONE ! » dehors.
func _on_zone_changed(_radius: float, time_left: float) -> void:
	if _label == null or _world == null or _world.zone == null:
		return
	var inside: bool = _player == null or _world.zone.is_inside(_player.global_position)
	if inside:
		var seconds: int = int(time_left)
		var minutes: int = int(seconds / 60.0)
		_label.text = "ZONE — %d:%02d" % [minutes, seconds % 60]
		_label.modulate = SAFE_COLOR
	else:
		_label.text = "HORS ZONE !"
		_label.modulate = DANGER_COLOR
