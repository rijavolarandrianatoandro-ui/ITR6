class_name WorldControls
extends Node

## Pilotage de la scène : limites et zoom de la caméra, entrées globales
## (molette, redémarrer, retour au menu) et suivi de la phase de partie.
## Responsabilité unique : l'interface de contrôle, pas les entités.

const ZOOM_MIN: float = 0.35
const ZOOM_MAX: float = 3.0
const ZOOM_STEP: float = 1.15
const START_ZOOM: float = 1.6

const SHAKE_AMPLITUDE: float = 7.0
const SHAKE_FREQUENCY: float = 1.4
const SHAKE_DURATION: float = 0.14
const SHAKE_DECAY: float = 0.22
const SHAKE_LAYER: int = 1

var _world: World = null
var _impact: PhantomCameraNoiseEmitter2D = null
var _result: WorldResult = null


func _ready() -> void:
	_world = get_parent() as World


## Appelé par World une fois la carte générée et les nœuds prêts.
func setup_camera() -> void:
	if _world == null or _world.pcam == null or _world.map == null:
		return
	var size: Vector2 = _world.map.map_size_px()
	_world.pcam.limit_left = 0
	_world.pcam.limit_top = 0
	_world.pcam.limit_right = int(size.x)
	_world.pcam.limit_bottom = int(size.y)
	_world.camera.ignore_rotation = false
	_world.pcam.rotation = Oblique.CAMERA_ANGLE
	_world.pcam.zoom = Oblique.zoom(START_ZOOM)


## Sécurités de partie : secousse d'écran et zone qui se resserre.
func setup_extras() -> void:
	setup_shake()
	if _world.zone == null:
		_world.zone = WorldZone.new()
		_world.zone.setup(_world)
	_result = WorldResult.new()
	_result.setup(_world)


## Vision du clan : l'Éclaireur voit plus large (caméra un peu plus dézoomée).
func set_vision(clan_id: int) -> void:
	if _world == null or _world.pcam == null:
		return
	var factor: float = float(ClanData.VISION_FACTOR.get(clan_id, 1.0))
	_world.pcam.zoom = Oblique.zoom(START_ZOOM * factor)


## La phase passe en jeu dès que le joueur local a les pieds sur terre.
func _process(delta: float) -> void:
	if _world == null:
		return
	if _world.zone != null:
		_world.zone.tick(delta)
	if _result != null:
		_result.tick(delta)
	var player: Player = _world.local_player
	if player == null or not is_instance_valid(player):
		return
	var new_phase: int = World.Phase.DROP
	if player.state == Player.State.ALIVE or player.state == Player.State.DEAD:
		new_phase = World.Phase.PLAY
	if new_phase != _world.phase:
		_world.phase = new_phase
		_world.hud.call("set_phase", new_phase)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(ZOOM_STEP)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.0 / ZOOM_STEP)
	if event.is_action_pressed("restart_match"):
		restart_match()
	if event.is_action_pressed("back_to_menu"):
		back_to_menu()


func zoom_by(factor: float) -> void:
	if _world == null or _world.pcam == null:
		return
	var value: float = clampf(_world.pcam.zoom.x * factor, ZOOM_MIN, ZOOM_MAX)
	_world.pcam.zoom = Oblique.zoom(value)


## Prépare l'émetteur de bruit de l'addon Phantom Camera (micro-secousses d'impact).
func setup_shake() -> void:
	if _world == null or _world.pcam == null:
		return
	var noise: PhantomCameraNoise2D = PhantomCameraNoise2D.new()
	noise.amplitude = SHAKE_AMPLITUDE
	noise.frequency = SHAKE_FREQUENCY
	_impact = PhantomCameraNoiseEmitter2D.new()
	_impact.name = "ImpactShake"
	_impact.noise = noise
	_impact.growth_time = 0.01
	_impact.duration = SHAKE_DURATION
	_impact.decay_time = SHAKE_DECAY
	_impact.noise_emitter_layer = SHAKE_LAYER
	_world.add_child(_impact)
	_world.pcam.noise_emitter_layer = SHAKE_LAYER


## Secousse courte et sèche : coup porté, tir, dégât reçu.
func shake(strength: float = 1.0) -> void:
	if _impact == null or _impact.noise == null:
		return
	_impact.noise.amplitude = SHAKE_AMPLITUDE * clampf(strength, 0.4, 2.2)
	_impact.emit()


## Relance la partie : l'hôte diffuse l'ordre, les autres ignorent la touche.
func restart_match() -> void:
	if _world == null:
		return
	if GameState.backend == GameState.Backend.ENET:
		if not _world.multiplayer.is_server():
			return
		rpc("restart_remote")
	if GameState.is_multiplayer():
		GameState.match_seed = randi()
	_reload()


@rpc("authority", "call_remote", "reliable")
func restart_remote() -> void:
	_reload()


func _reload() -> void:
	get_tree().reload_current_scene()


func back_to_menu() -> void:
	NetworkManager.close()
	get_tree().change_scene_to_file("res://src/ui/main_menu.tscn")
