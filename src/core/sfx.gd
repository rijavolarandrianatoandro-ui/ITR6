extends Node

## Autoload audio : les bruits secs du prototype, synthétisés à la demande (aucun
## fichier, voir SfxSynth). Un petit pool de lecteurs permet d'enchaîner les impacts.
## Responsabilité unique : déclencher un son au bon volume et à la bonne hauteur.

enum Sound { CHOP_WOOD, HIT_STONE, HIT_FLESH, SHOOT_ARROW }

const POOL_SIZE: int = 6
const VOLUME_DB: float = -7.0
const PITCH_VARIATION: float = 0.07

var enabled: bool = true

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _next: int = 0


func _ready() -> void:
	for index: int in POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Sfx%d" % index
		player.volume_db = VOLUME_DB
		add_child(player)
		_players.append(player)


## Joue un des bruits secs (le premier usage fabrique l'échantillon).
func play(sound: int, volume_offset: float = 0.0) -> void:
	if not enabled or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _stream_for(sound)
	player.volume_db = VOLUME_DB + volume_offset
	player.pitch_scale = 1.0 + (randf() * 2.0 - 1.0) * PITCH_VARIATION
	player.play()


## Nombre de lecteurs occupés (utile aux sondes de vérification).
func playing_count() -> int:
	var count: int = 0
	for player: AudioStreamPlayer in _players:
		if player.playing:
			count += 1
	return count


## Échantillon correspondant au son, fabriqué une seule fois puis gardé en cache.
func _stream_for(sound: int) -> AudioStreamWAV:
	var cached: AudioStreamWAV = _streams.get(sound) as AudioStreamWAV
	if cached != null:
		return cached
	var stream: AudioStreamWAV = null
	match sound:
		Sound.CHOP_WOOD:
			stream = SfxSynth.wood_chop()
		Sound.HIT_STONE:
			stream = SfxSynth.stone_hit()
		Sound.HIT_FLESH:
			stream = SfxSynth.flesh_hit()
		_:
			stream = SfxSynth.arrow_shot()
	_streams[sound] = stream
	return stream
