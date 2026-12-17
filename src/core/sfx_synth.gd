class_name SfxSynth
extends RefCounted

## Synthèse des bruits secs du prototype : aucun fichier, tout est calculé (4
## échantillons courts, 16 bits mono 22 kHz, décroissance très rapide).
## Responsabilité unique : fabriquer les échantillons, jamais les jouer.

const RATE: int = 22050
const PEAK: float = 0.85


## Coup de hache dans le bois : bruit sourd + corps grave qui descend.
static func wood_chop() -> AudioStreamWAV:
	var count: int = int(RATE * 0.22)
	var noise: PackedFloat32Array = _noise(count, 1701)
	var out: PackedFloat32Array = _blank(count)
	var low: float = 0.0
	for index: int in count:
		var t: float = _time(index)
		low = lerpf(low, noise[index] * 0.7, 0.22)
		var body: float = sin(TAU * (150.0 - 55.0 * t / 0.22) * t) * 0.5
		out[index] = (low + body) * exp(-t / 0.055)
	return _to_stream(out)


## Choc sur la pierre : bruit clair, claquement sec et petite résonance.
static func stone_hit() -> AudioStreamWAV:
	var count: int = int(RATE * 0.18)
	var noise: PackedFloat32Array = _noise(count, 2402)
	var out: PackedFloat32Array = _blank(count)
	var low: float = 0.0
	for index: int in count:
		var t: float = _time(index)
		low = lerpf(low, noise[index] * 0.85, 0.7)
		var clack: float = sin(TAU * 780.0 * t) * 0.35 * exp(-t / 0.02)
		var ring: float = sin(TAU * 1450.0 * t) * 0.18
		out[index] = (low + clack + ring) * exp(-t / 0.04)
	return _to_stream(out)


## Impact sur un corps : sourd et sans éclat aigu (un « poc »).
static func flesh_hit() -> AudioStreamWAV:
	var count: int = int(RATE * 0.20)
	var noise: PackedFloat32Array = _noise(count, 3303)
	var out: PackedFloat32Array = _blank(count)
	var low: float = 0.0
	for index: int in count:
		var t: float = _time(index)
		low = lerpf(low, noise[index] * 0.55, 0.1)
		var thud: float = sin(TAU * (95.0 - 30.0 * t / 0.20) * t) * 0.65
		out[index] = (low + thud) * exp(-t / 0.075)
	return _to_stream(out)


## Tir à l'arc : la corde qui claque, puis la flèche qui file.
static func arrow_shot() -> AudioStreamWAV:
	var count: int = int(RATE * 0.30)
	var noise: PackedFloat32Array = _noise(count, 4404)
	var out: PackedFloat32Array = _blank(count)
	var low: float = 0.0
	for index: int in count:
		var t: float = _time(index)
		low = lerpf(low, noise[index], 0.35)
		var pluck: float = sin(TAU * (330.0 - 120.0 * t / 0.30) * t) * 0.5 * exp(-t / 0.05)
		var whoosh: float = low * 0.35 * sin(PI * clampf(t / 0.30, 0.0, 1.0))
		out[index] = pluck + whoosh
	return _to_stream(out)


# --- outillage interne -------------------------------------------------------

static func _time(index: int) -> float:
	return float(index) / float(RATE)


static func _blank(count: int) -> PackedFloat32Array:
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(count)
	return values


## Bruit blanc reproductible : même graine, même son à chaque lancement.
static func _noise(count: int, seed_value: int) -> PackedFloat32Array:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var values: PackedFloat32Array = _blank(count)
	for index: int in count:
		values[index] = rng.randf_range(-1.0, 1.0)
	return values


## Convertit l'échantillon en flux 16 bits signé mono, sans saturation.
static func _to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for index: int in samples.size():
		var value: int = int(clampf(samples[index], -1.0, 1.0) * PEAK * 32767.0)
		bytes.encode_s16(index * 2, value)
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	return stream
