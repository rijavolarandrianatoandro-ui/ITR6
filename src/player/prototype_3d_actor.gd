class_name Prototype3DActor
extends CharacterBody3D

## Corps 3D commun au joueur et aux bots : déplacement, clans, vie et réplication locale.
## Les décisions de combat/craft sont déléguées à Prototype3DCombat.

signal changed()
signal eliminated(actor: Prototype3DActor)

enum State { IN_PLANE, FALLING, ALIVE, DEAD }

const GRAVITY: float = 24.0
const ARRIVE_DISTANCE: float = 1.2

var world: Prototype3D = null
var combat: Prototype3DCombat = null
var drop: Prototype3DDrop = null
var is_bot: bool = false
var character_category: StringName = CharacterAnimationCatalog.CATEGORY_ARCHER
var state: int = State.ALIVE
## Ordre de déplacement du mode « Controler » (le héros marche jusqu'à ce point).
var move_order: Vector3 = Vector3.ZERO
var has_order: bool = false
## Progression du héros (expérience, niveau, super pouvoir) — joueur uniquement.
var progress: PlayerProgress = null
var super_cooldown: float = 0.0
var clan: int = ClanData.Clan.WARRIOR
var hp: float = 160.0
var hp_max: float = 160.0
## Énergie (distincte des PV) : consommée par les actions/attaques, se recharge auto.
var energy: float = 100.0
var energy_max: float = 100.0
var energy_regen: float = 22.0
## Délai avant la recharge automatique après une dépense.
var _energy_regen_delay: float = 0.0
const ENERGY_REGEN_WAIT: float = 1.6
## Coûts d'énergie des actions (réglages globaux).
const ENERGY_COST_ATTACK: float = 10.0
const ENERGY_COST_ABILITY: float = 28.0
const ENERGY_COST_SUPER: float = 45.0
var wood: int = 0
var stone: int = 0
var weapon: int = Crafting.Weapon.FISTS
## Équipement épée : true => animations Sword Animation (pas Fight Animation).
var sword_equipped: bool = true
var speed: float = 5.5
var attack_power: float = 26.0
var harvest_power: float = 22.0
var range_mult: float = 1.0
var craft_mult: float = 1.0
var alive: bool = true
var protected: float = 0.0
var aim: Vector3 = Vector3.FORWARD
var cooldown: float = 0.0
var ability_cooldown: float = 0.0
var ability_alt_cooldown: float = 0.0
var fury_left: float = 0.0
var dash_left: float = 0.0
var dash_direction: Vector3 = Vector3.ZERO
var _base_attack: float = 26.0
var _visual: Node3D = null
var _visual_base_scale: Vector3 = Vector3.ONE
var _animation_players: Array[AnimationPlayer] = []
var animation_controller: Prototype3DAnimationController = null
var _swimming: bool = false
var _input_handler: Prototype3DActorInput = null
var team_id: int = -1
var home_position: Vector3 = Vector3.ZERO
var wood_cargo: int = 0
var stone_cargo: int = 0
var carry_capacity: int = 16
var jump_requested: bool = false
var jump_held: bool = false
var jump_held_touch: bool = false
var _jump_buffer_count: int = 0
var _jump_buffer_timer: float = 0.0
var _coyote_time: float = 0.0
var _jump_cut_applied: bool = false
var _was_on_floor: bool = false
var _hitstop_left: float = 0.0
var _squash_scale: Vector3 = Vector3.ONE
var _squash_target: Vector3 = Vector3.ONE
var _super_buffer_timer: float = 0.0
const INPUT_BUFFER_TIME: float = 0.18


func configure(owner_world: Prototype3D, clan_id: int, bot: bool = false) -> void:
	world = owner_world
	_input_handler = Prototype3DActorInput.new(self)
	clan = clan_id
	character_category = CharacterAnimationCatalog.CATEGORY_ARCHER
	is_bot = bot
	combat = Prototype3DCombat.new(self)
	var stats: Dictionary = ClanData.stats(clan)
	hp_max = float(stats["max_hp"])
	hp = hp_max
	energy_max = float(stats.get("max_energy", 100.0))
	energy = energy_max
	energy_regen = float(stats.get("energy_regen", 22.0))
	speed = float(stats["speed"]) / 45.0
	attack_power = float(stats["melee"])
	_base_attack = attack_power
	harvest_power = float(stats["harvest"])
	range_mult = float(stats["range_mult"])
	craft_mult = float(stats["craft_mult"])
	protected = 10.0 if not bot else 0.0
	collision_layer = 1 if not bot else 2
	collision_mask = 1 | 2 | 4 | 8
	add_to_group("prototype_damageable")
	_visual = get_node_or_null("BodyVisual") as Node3D
	_visual_base_scale = _visual.scale if _visual != null else Vector3.ONE
	_animation_players.clear()
	if _visual != null:
		for animation_node: Node in _visual.find_children("*", "AnimationPlayer", true, false):
			_animation_players.append(animation_node as AnimationPlayer)
	animation_controller = Prototype3DAnimationController.new()
	if _visual != null:
		animation_controller.setup(self, _visual)
	_apply_sword_visual()
	changed.emit()


func is_sword_equipped() -> bool:
	return sword_equipped


func _apply_sword_visual() -> void:
	if not sword_equipped or _visual == null:
		return
	var skeleton: Skeleton3D = _visual.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	# Évite les doublons si reconfiguré.
	var existing: Node = _visual.find_child("SwordStick", true, false)
	if existing != null:
		return
	var hand_bone: int = skeleton.find_bone("mixamorig_LeftHand")
	if hand_bone < 0:
		# Fallback : chercher un os "LeftHand".
		for i in range(skeleton.get_bone_count()):
			var bn: String = skeleton.get_bone_name(i).to_lower()
			if "lefthand" in bn or ("left" in bn and "hand" in bn):
				hand_bone = i
				break
	if hand_bone < 0:
		return
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = "LeftHandAttachment"
	attachment.bone_name = skeleton.get_bone_name(hand_bone)
	skeleton.add_child(attachment)

	var stick: MeshInstance3D = MeshInstance3D.new()
	stick.name = "SwordStick"
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.015
	mesh.bottom_radius = 0.02
	mesh.height = 0.7
	stick.mesh = mesh
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.38, 0.2, 1.0)
	mat.roughness = 0.8
	stick.material_override = mat
	# Orientation/position approximative dans la main (petit bâton tenu).
	stick.position = Vector3(0.0, 0.18, 0.02)
	stick.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	attachment.add_child(stick)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	if state != State.ALIVE:
		if drop != null:
			drop.process(delta)
		return

	# Hitstop local (ex: super niv.4) : on fige le mouvement mais on garde l'anim/pose.
	if _hitstop_left > 0.0:
		_hitstop_left = maxf(0.0, _hitstop_left - delta)
		velocity = Vector3.ZERO
		move_and_slide()
		_update_squash(delta)
		if animation_controller != null:
			animation_controller.tick(delta, false, false)
		return

	combat.tick(delta)
	ability_cooldown = maxf(ability_cooldown - delta, 0.0)
	ability_alt_cooldown = maxf(ability_alt_cooldown - delta, 0.0)
	super_cooldown = maxf(super_cooldown - delta, 0.0)
	_super_buffer_timer = maxf(0.0, _super_buffer_timer - delta)
	protected = maxf(protected - delta, 0.0)
	fury_left = maxf(fury_left - delta, 0.0)
	attack_power = _base_attack * (PlayerAbility.FURY_MELEE if fury_left > 0.0 else 1.0)
	_tick_energy(delta)
	# Input buffer attaque spéciale (super niv.4) : rejoue la demande dès que possible.
	if _super_buffer_timer > 0.0 and super_ready():
		cast_super()

	var on_floor_now: bool = is_on_floor()
	if on_floor_now:
		_coyote_time = Prototype3DCharacterFeel.COYOTE_TIME
		_jump_cut_applied = false
		if _jump_buffer_count > 0 and not _was_on_floor:
			# atterrissage: on garde le buffer pour déclencher au frame suivant
			pass
		if _jump_buffer_count > Prototype3DCharacterFeel.JUMP_BUFFER_MAX:
			_jump_buffer_count = Prototype3DCharacterFeel.JUMP_BUFFER_MAX
		if not _was_on_floor:
			_apply_landing_squash()
	else:
		_coyote_time = maxf(0.0, _coyote_time - delta)
		velocity.y -= GRAVITY * delta

	# Consomme la demande de saut (buffer max 2).
	if jump_requested:
		_jump_buffer_count = mini(_jump_buffer_count + 1, Prototype3DCharacterFeel.JUMP_BUFFER_MAX)
		_jump_buffer_timer = Prototype3DCharacterFeel.JUMP_BUFFER_TIME
		jump_requested = false
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
		if _jump_buffer_timer <= 0.0 and on_floor_now:
			_jump_buffer_count = 0

	# Déclenchement du saut (coyote + buffer).
	if _jump_buffer_count > 0 and _jump_buffer_timer > 0.0 \
			and (on_floor_now or _coyote_time > 0.0) \
			and (world == null or not world.is_water_at(global_position)):
		velocity.y = Prototype3DCharacterFeel.JUMP_VELOCITY
		_jump_buffer_count -= 1
		# Ne pas relancer le timer : un buffer = un saut (max 2 pressions mémorisées).
		if _jump_buffer_count <= 0:
			_jump_buffer_count = 0
			_jump_buffer_timer = 0.0
		_coyote_time = 0.0
		_jump_cut_applied = false
		_apply_jump_squash()
		if animation_controller != null:
			animation_controller.play_action(&"jump", 0.8)

	# Saut variable: relâcher tôt => saut plus court.
	if not on_floor_now and not jump_held and not _jump_cut_applied and velocity.y > 0.0:
		velocity.y *= Prototype3DCharacterFeel.JUMP_CUT_MULTIPLIER
		_jump_cut_applied = true

	var direction: Vector3 = get_move_direction()
	var multiplier: float = PlayerAbility.FURY_SPEED if fury_left > 0.0 else 1.0
	var accel: float = (speed * multiplier) / maxf(Prototype3DCharacterFeel.ACCEL_TIME, 0.01)
	var decel: float = (speed * multiplier) / maxf(Prototype3DCharacterFeel.DECEL_TIME, 0.01)

	if dash_left > 0.0:
		dash_left = maxf(dash_left - delta, 0.0)
		# Propulsion du dash (même pendant le verrou d'action).
		velocity.x = dash_direction.x * PlayerAbility.DASH_SPEED
		velocity.z = dash_direction.z * PlayerAbility.DASH_SPEED
	else:
		var target_velocity: Vector3 = direction * speed * multiplier
		var current_horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
		var rate: float = accel if direction.length_squared() > 0.0001 else decel
		var next_horizontal: Vector3 = current_horizontal.move_toward(target_velocity, rate * delta)
		velocity.x = next_horizontal.x
		velocity.z = next_horizontal.z

	_update_squash(delta, multiplier)
	move_and_slide()
	_was_on_floor = on_floor_now
	_update_facing(delta, direction)
	_process_water_animation()
	if animation_controller != null:
		var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
		var moving: bool = horizontal_speed > 0.15
		var running: bool = moving and horizontal_speed > speed * 0.75
		animation_controller.tick(delta, moving, running)
	process_actions()


func _process_water_animation() -> void:
	if world == null or _visual == null:
		return
	var swimming: bool = world.is_water_at(global_position)
	if swimming == _swimming:
		return
	_swimming = swimming
	# L'animation de nage est pilotée par Prototype3DAnimationController (clip Swimming.fbx).


func is_swimming() -> bool:
	return _swimming


## Le modèle regarde dans l'axe du déplacement. À l'arrêt il garde son orientation
## (l'orbite caméra ne doit pas faire tourner le perso ; `aim` reste séparé pour le combat).
func _update_facing(delta: float, direction: Vector3) -> void:
	if _visual == null:
		return
	var heading: Vector3 = direction
	heading.y = 0.0
	if heading.length_squared() < 0.0001:
		# Pendant une action, le joueur s'aligne sur sa visée (direction de l'action)
		# sans se déplacer ; les bots s'orientent vers leur cible.
		var action_locked: bool = animation_controller != null and animation_controller.is_action_locked()
		if is_bot or action_locked:
			heading = aim
			heading.y = 0.0
		else:
			return
	if heading.length_squared() < 0.0001:
		return
	# Le FBX Mixamo (Sakalava) fait face à +Z dans son repère local ; atan2(x, z)
	# donne le yaw qui oriente +Z vers `heading` (l'ancien -Z inversait le modèle).
	var target_yaw: float = atan2(heading.x, heading.z)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw,
		1.0 - exp(-Prototype3DCharacterFeel.TURN_SPEED * delta))


func _update_squash(delta: float, fury_mult: float = 1.0) -> void:
	if _visual == null:
		return
	_squash_scale = _squash_scale.lerp(_squash_target, 1.0 - exp(-delta / maxf(Prototype3DCharacterFeel.SQUASH_RECOVER_TIME, 0.01)))
	# retour progressif vers neutre
	_squash_target = _squash_target.lerp(Vector3.ONE, 1.0 - exp(-delta * 10.0))
	var base: Vector3 = _visual_base_scale * (1.12 if fury_mult > 1.0 else 1.0)
	_visual.scale = Vector3(base.x * _squash_scale.x, base.y * _squash_scale.y, base.z * _squash_scale.z)


func _apply_jump_squash() -> void:
	_squash_scale = Prototype3DCharacterFeel.SQUASH_JUMP
	_squash_target = Vector3.ONE


func _apply_landing_squash() -> void:
	_squash_scale = Prototype3DCharacterFeel.SQUASH_LAND
	_squash_target = Vector3.ONE


func apply_hitstop(duration: float) -> void:
	_hitstop_left = maxf(_hitstop_left, duration)


## --- Énergie ---------------------------------------------------------------

func _tick_energy(delta: float) -> void:
	if _energy_regen_delay > 0.0:
		_energy_regen_delay = maxf(0.0, _energy_regen_delay - delta)
		return
	if energy >= energy_max:
		return
	var before: float = energy
	energy = minf(energy_max, energy + energy_regen * delta)
	if not is_equal_approx(before, energy):
		changed.emit()


func _spend_energy(amount: float) -> bool:
	if energy < amount:
		return false
	energy = maxf(0.0, energy - amount)
	_energy_regen_delay = ENERGY_REGEN_WAIT
	changed.emit()
	return true


func energy_ratio() -> float:
	if energy_max <= 0.0:
		return 0.0
	return clampf(energy / energy_max, 0.0, 1.0)


func _notify_no_energy() -> void:
	if world != null and world.hud != null and world.hud.has_method("_notice"):
		world.hud.call("_notice", "Pas assez d'énergie")


## --- Effets magiques (Sakalava uniquement) ---------------------------------

## Effets visuels magiques pour le perso Sakalava : Katon boule de feu,
## tornade de feu, et pluie de kunai de glace. (sauf jump et A)
func _play_magic_fx(kind: String) -> void:
	# Uniquement le perso Sakalava (joueur non-bot).
	if is_bot or world == null:
		return
	match kind:
		"attack":
			_spawn_katon_fireball()
		"ability":
			_spawn_fire_tornado()
		"super":
			_spawn_fire_tornado()
			_spawn_katon_fireball()
			_spawn_ice_kunai_storm()
		_:
			_spawn_katon_fireball()


func _magic_tint(kind: String) -> Color:
	# Conservé pour compat / HUD éventuel.
	match kind:
		"attack":
			return Color(1.0, 0.45, 0.1, 1.0)
		"ability":
			return Color(1.0, 0.25, 0.05, 1.0)
		"super":
			return Color(0.55, 0.9, 1.0, 1.0)
		_:
			return Color(1.0, 0.5, 0.15, 1.0)


func _make_fire_material(alpha: float = 0.9) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.45, 0.1, alpha)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.28, 0.02)
	m.emission_energy_multiplier = 4.5
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _make_ice_material() -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.7, 0.95, 1.0, 0.95)
	m.emission_enabled = true
	m.emission = Color(0.4, 0.85, 1.0)
	m.emission_energy_multiplier = 3.5
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


## Katon : grosse boule de feu projetée vers l'avant + traînée + explosion.
func _spawn_katon_fireball() -> void:
	var dir: Vector3 = aim
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var start: Vector3 = global_position + Vector3.UP * 1.2 + dir * 0.8
	var end: Vector3 = start + dir * 8.0

	var root: Node3D = Node3D.new()
	root.name = "KatonFireball"
	world.add_child(root)
	root.global_position = start

	# Coeur de la boule de feu.
	var core: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.55
	sphere.height = 1.1
	sphere.radial_segments = 24
	sphere.rings = 12
	core.mesh = sphere
	core.material_override = _make_fire_material(0.95)
	root.add_child(core)

	# Halo externe.
	var halo: MeshInstance3D = MeshInstance3D.new()
	var hs: SphereMesh = SphereMesh.new()
	hs.radius = 0.9
	hs.height = 1.8
	hs.radial_segments = 16
	hs.rings = 8
	halo.mesh = hs
	var hm: StandardMaterial3D = _make_fire_material(0.35)
	hm.emission_energy_multiplier = 2.5
	halo.material_override = hm
	root.add_child(halo)

	# Traînée de feu (particules).
	var trail: GPUParticles3D = GPUParticles3D.new()
	trail.amount = 48
	trail.lifetime = 0.45
	trail.local_coords = false
	trail.emitting = true
	var tmat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	tmat.direction = Vector3(0, 1, 0)
	tmat.spread = 30.0
	tmat.initial_velocity_min = 0.2
	tmat.initial_velocity_max = 1.2
	tmat.gravity = Vector3(0, 0.8, 0)
	tmat.scale_min = 0.08
	tmat.scale_max = 0.22
	var tgrad: Gradient = Gradient.new()
	tgrad.set_color(0, Color(1.0, 0.9, 0.4, 1.0))
	tgrad.add_point(0.4, Color(1.0, 0.35, 0.05, 0.9))
	tgrad.set_color(1, Color(0.2, 0.05, 0.0, 0.0))
	var tgtex: GradientTexture1D = GradientTexture1D.new()
	tgtex.gradient = tgrad
	tmat.color_ramp = tgtex
	tmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	tmat.emission_sphere_radius = 0.25
	trail.process_material = tmat
	var tmesh: SphereMesh = SphereMesh.new()
	tmesh.radius = 0.12
	tmesh.height = 0.24
	tmesh.material = _make_fire_material(0.9)
	trail.draw_pass_1 = tmesh
	root.add_child(trail)

	# Lumière dynamique.
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.1)
	light.light_energy = 5.0
	light.omni_range = 8.0
	light.shadow_enabled = false
	root.add_child(light)

	var tween: Tween = world.create_tween()
	tween.set_parallel(true)
	tween.tween_property(root, "global_position", end, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(core, "scale", Vector3.ONE * 1.4, 0.35)
	tween.tween_property(halo, "scale", Vector3.ONE * 1.8, 0.45)
	tween.set_parallel(false)
	tween.tween_callback(func() -> void:
		trail.emitting = false
		_spawn_fire_explosion(end)
	)
	tween.tween_property(light, "light_energy", 0.0, 0.25)
	tween.tween_callback(root.queue_free)

	if world.effects != null:
		world.effects.pulse(start, Color(1.0, 0.45, 0.1), 1.6)


func _spawn_fire_explosion(at: Vector3) -> void:
	if world == null:
		return
	var boom: GPUParticles3D = GPUParticles3D.new()
	boom.amount = 42
	boom.lifetime = 0.6
	boom.one_shot = true
	boom.explosiveness = 1.0
	boom.local_coords = false
	var mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 2.0
	mat.initial_velocity_max = 6.0
	mat.gravity = Vector3(0, -1.0, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.26
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 0.95, 0.6, 1.0))
	grad.add_point(0.4, Color(1.0, 0.35, 0.05, 0.9))
	grad.set_color(1, Color(0.15, 0.02, 0.0, 0.0))
	var gtex: GradientTexture1D = GradientTexture1D.new()
	gtex.gradient = grad
	mat.color_ramp = gtex
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.4
	boom.process_material = mat
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.28
	mesh.material = _make_fire_material(0.95)
	boom.draw_pass_1 = mesh
	world.add_child(boom)
	boom.global_position = at
	boom.emitting = true
	if world.effects != null:
		world.effects.pulse(at, Color(1.0, 0.3, 0.05), 2.8)
		world.effects.popup(at + Vector3.UP * 0.8, "KATON!", Color(1.0, 0.6, 0.15))
	var t: Tween = world.create_tween()
	t.tween_interval(0.9)
	t.tween_callback(boom.queue_free)


## Tornade de feu : colonne tourbillonnante de flammes.
func _spawn_fire_tornado() -> void:
	var dir: Vector3 = aim
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var center: Vector3 = global_position + dir * 2.0

	var root: Node3D = Node3D.new()
	root.name = "FireTornado"
	world.add_child(root)
	root.global_position = center

	# Particules en anneau montant (tornade).
	var tornado: GPUParticles3D = GPUParticles3D.new()
	tornado.amount = 140
	tornado.lifetime = 0.9
	tornado.explosiveness = 0.1
	tornado.local_coords = false
	tornado.emitting = true
	var mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 20.0
	mat.initial_velocity_min = 2.5
	mat.initial_velocity_max = 5.5
	mat.gravity = Vector3(0, 2.5, 0)
	mat.angular_velocity_min = -360.0
	mat.angular_velocity_max = 360.0
	mat.tangential_accel_min = 6.0
	mat.tangential_accel_max = 12.0
	mat.scale_min = 0.08
	mat.scale_max = 0.28
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 0.95, 0.5, 1.0))
	grad.add_point(0.35, Color(1.0, 0.35, 0.05, 0.95))
	grad.set_color(1, Color(0.3, 0.02, 0.0, 0.0))
	var gtex: GradientTexture1D = GradientTexture1D.new()
	gtex.gradient = grad
	mat.color_ramp = gtex
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	mat.emission_ring_axis = Vector3(0, 1, 0)
	mat.emission_ring_height = 0.2
	mat.emission_ring_radius = 1.1
	mat.emission_ring_inner_radius = 0.4
	mat.emission_ring_cone_angle = 25.0
	tornado.process_material = mat
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.28
	mesh.material = _make_fire_material(0.9)
	tornado.draw_pass_1 = mesh
	root.add_child(tornado)

	# Noyau lumineux.
	var core_light: OmniLight3D = OmniLight3D.new()
	core_light.light_color = Color(1.0, 0.4, 0.08)
	core_light.light_energy = 6.0
	core_light.omni_range = 10.0
	core_light.shadow_enabled = false
	root.add_child(core_light)
	core_light.position = Vector3.UP * 1.2

	# Anneaux au sol.
	if world.effects != null:
		world.effects.pulse(center, Color(1.0, 0.35, 0.05), 2.6)
		world.effects.popup(center + Vector3.UP * 1.5, "TORNADE DE FEU!", Color(1.0, 0.55, 0.1))

	var tween: Tween = world.create_tween()
	# Avance légèrement la tornade.
	tween.set_parallel(true)
	tween.tween_property(root, "global_position", center + dir * 3.0, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_property(core_light, "light_energy", 0.0, 1.0)
	tween.set_parallel(false)
	tween.tween_callback(func() -> void: tornado.emitting = false)
	tween.tween_interval(0.8)
	tween.tween_callback(root.queue_free)


## Mille kunai de glace : nuage de kunai projetés vers l'avant.
func _spawn_ice_kunai_storm() -> void:
	var dir: Vector3 = aim
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var origin: Vector3 = global_position + Vector3.UP * 1.4 - dir * 0.2

	var root: Node3D = Node3D.new()
	root.name = "IceKunaiStorm"
	world.add_child(root)
	root.global_position = origin

	# Particules de glace (poussière / éclats).
	var mist: GPUParticles3D = GPUParticles3D.new()
	mist.amount = 90
	mist.lifetime = 0.8
	mist.one_shot = true
	mist.explosiveness = 0.7
	mist.local_coords = false
	var mmat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	mmat.direction = dir
	mmat.spread = 25.0
	mmat.initial_velocity_min = 5.0
	mmat.initial_velocity_max = 12.0
	mmat.gravity = Vector3(0, -1.5, 0)
	mmat.scale_min = 0.03
	mmat.scale_max = 0.1
	var mgrad: Gradient = Gradient.new()
	mgrad.set_color(0, Color(0.9, 1.0, 1.0, 1.0))
	mgrad.set_color(1, Color(0.4, 0.8, 1.0, 0.0))
	var mgtex: GradientTexture1D = GradientTexture1D.new()
	mgtex.gradient = mgrad
	mmat.color_ramp = mgtex
	mmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mmat.emission_sphere_radius = 0.6
	mist.process_material = mmat
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	sm.material = _make_ice_material()
	mist.draw_pass_1 = sm
	root.add_child(mist)
	mist.emitting = true

	# Kunai individuels (meshes) projetés en éventail.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var kunai_count: int = 24
	for i: int in kunai_count:
		var kunai: MeshInstance3D = MeshInstance3D.new()
		var km: PrismMesh = PrismMesh.new()
		km.size = Vector3(0.08, 0.45, 0.04)
		kunai.mesh = km
		kunai.material_override = _make_ice_material()
		root.add_child(kunai)
		var spread_x: float = rng.randf_range(-1.8, 1.8)
		var spread_y: float = rng.randf_range(-0.4, 1.2)
		var start: Vector3 = Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.2, 0.8), rng.randf_range(-0.3, 0.3))
		kunai.position = start
		# Oriente le kunai vers l'avant.
		kunai.rotation.x = PI * 0.5
		kunai.rotation.z = rng.randf_range(-0.4, 0.4)
		var target: Vector3 = start + dir * rng.randf_range(7.0, 12.0) + Vector3(spread_x, spread_y, 0.0)
		var dur: float = rng.randf_range(0.35, 0.7)
		var tw: Tween = world.create_tween()
		tw.set_parallel(true)
		tw.tween_property(kunai, "position", target, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(kunai, "scale", Vector3.ONE * 0.2, dur).set_delay(dur * 0.5)
		tw.set_parallel(false)
		tw.tween_callback(kunai.queue_free)

	# Lumière froide.
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(0.5, 0.9, 1.0)
	light.light_energy = 5.5
	light.omni_range = 9.0
	light.shadow_enabled = false
	root.add_child(light)
	light.position = Vector3.UP * 0.5

	if world.effects != null:
		world.effects.pulse(origin, Color(0.6, 0.9, 1.0), 2.2)
		world.effects.popup(origin + Vector3.UP * 0.8, "MILLE KUNAI DE GLACE!", Color(0.7, 0.95, 1.0))

	var t: Tween = world.create_tween()
	t.tween_property(light, "light_energy", 0.0, 0.7)
	t.tween_interval(0.4)
	t.tween_callback(root.queue_free)


## Déplacement relatif à la caméra, ou vers l'endroit désigné en mode « Controler ».
func get_move_direction() -> Vector3:
	# Pendant une action (A/1/2/super), le perso ne se déplace pas : l'action prime.
	# Exception : le dash (déplacement de capacité) garde sa propulsion.
	if animation_controller != null and animation_controller.is_action_locked() and dash_left <= 0.0:
		return Vector3.ZERO
	if has_order and not is_bot and world != null and world.control.mode == Prototype3DControl.Mode.TAP:
		var remaining_order: Vector3 = move_order - global_position
		remaining_order.y = 0.0
		if remaining_order.length() <= ARRIVE_DISTANCE:
			velocity.x = 0.0
			velocity.z = 0.0
			cancel_order()
			return Vector3.ZERO
	if is_bot or world == null:
		return Vector3.ZERO
	var stick: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if stick.length_squared() > 0.01:
		cancel_order()
		return camera_relative(stick)
	if has_order and world.control.mode == Prototype3DControl.Mode.TAP:
		var to_order: Vector3 = move_order - global_position
		to_order.y = 0.0
		if to_order.length() <= ARRIVE_DISTANCE:
			return Vector3.ZERO
		return to_order.normalized()
	return Vector3.ZERO


## Vecteur d'entrée (joystick ou clavier) ramené dans le repère de la caméra active.
func camera_relative(stick: Vector2) -> Vector3:
	var right: Vector3 = world.camera.global_basis.x
	var forward: Vector3 = -world.camera.global_basis.z
	var direction: Vector3 = right * stick.x - forward * stick.y
	direction.y = 0.0
	return direction.normalized()


## Mode « Controler » : le héros marche jusqu'au point touché sur la carte.
func order_move_to(point: Vector3) -> void:
	if world != null and world.control.mode == Prototype3DControl.Mode.PLAY:
		return
	move_order = Vector3(point.x, global_position.y, point.z)
	velocity.x = 0.0
	velocity.z = 0.0
	has_order = true
	var to_order: Vector3 = move_order - global_position
	to_order.y = 0.0
	if to_order.length_squared() > 0.01:
		aim = to_order.normalized()


func cancel_order() -> void:
	has_order = false


func process_actions() -> void:
	if _input_handler != null:
		_input_handler.process_actions()


func attack() -> void:
	if not alive or cooldown > 0.0:
		return
	# Le coup de poing/attaque consomme de l'énergie (toutes tribus) ; sans énergie,
	# l'action est refusée. La dépense n'a lieu que si l'attaque part vraiment.
	var cost: float = ENERGY_COST_ATTACK
	if not is_bot and energy < cost:
		_notify_no_energy()
		return
	if animation_controller != null:
		animation_controller.play_action(&"attack", 0.9)
	combat.attack()
	if not is_bot and cooldown > 0.0:
		_spend_energy(cost)
		_play_magic_fx("attack")


func fist_attack() -> void:
	if not alive or cooldown > 0.0:
		return
	var cost: float = ENERGY_COST_ATTACK
	if not is_bot and energy < cost:
		_notify_no_energy()
		return
	if animation_controller != null:
		animation_controller.play_action(&"fist", 0.9)
	combat.attack()
	if not is_bot and cooldown > 0.0:
		_spend_energy(cost)
		_play_magic_fx("attack")
func harvest() -> void:
	if not alive or cooldown > 0.0:
		return
	combat.harvest()
func do_action() -> bool:
	if not alive:
		return false
	return combat.do_action()
func craft(item: int) -> bool: return combat.craft(item)
func cast_ability(slot: int = 0) -> void:
	# Les capacités magiques consomment de l'énergie (pas de limite de temps, seulement l'énergie).
	if not alive:
		return
	var kind: int = PlayerAbility.main_for(clan) if slot == 0 else PlayerAbility.alt_for(clan)
	if kind < 0:
		return
	var on_cd: bool = (ability_cooldown > 0.0) if slot == 0 else (ability_alt_cooldown > 0.0)
	if on_cd:
		return
	if not is_bot and energy < ENERGY_COST_ABILITY:
		_notify_no_energy()
		return
	var cast: bool = combat.cast_ability(slot)
	if cast:
		if not is_bot:
			_spend_energy(ENERGY_COST_ABILITY)
		if animation_controller != null:
			animation_controller.play_action(&"ability", 1.1)
		if not is_bot:
			_play_magic_fx("ability")
func add_loot(wood_amount: int, stone_amount: int) -> void:
	if is_bot:
		wood_cargo += wood_amount
		stone_cargo += stone_amount
	else:
		combat.award_loot(wood_amount, stone_amount)


func deposit_cargo() -> void:
	if not is_bot or world == null:
		return
	wood += wood_cargo
	stone += stone_cargo
	wood_cargo = 0
	stone_cargo = 0
	changed.emit()


func choose_wander_target() -> void:
	if is_bot and world != null:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = hash("%d:%d:%d" % [GameState.match_seed, int(global_position.x), int(global_position.z)])
		var extent: float = world.builder.half_extent() - 4.0
		move_order = Vector3(rng.randf_range(-extent, extent), global_position.y,
			rng.randf_range(-extent, extent))
		has_order = true


## Niveau du héros (1 tant qu'aucune expérience n'est suivie).
func level() -> int:
	return progress.level if progress != null else 1


## Le super pouvoir est-il utilisable maintenant ?
func super_ready() -> bool:
	return progress != null and progress.super_unlocked() and super_cooldown <= 0.0


## État du bouton 4 : niveau requis, temps de recharge, ou rien si disponible.
func super_state() -> String:
	if progress == null or not progress.super_unlocked():
		return "Niv.%d" % PlayerProgress.SUPER_LEVEL
	if super_cooldown > 0.0:
		return "%ds" % int(ceilf(super_cooldown))
	return ""


func cast_spinning_fireball() -> void:
	if world == null:
		return
	var fireball: MeshInstance3D = MeshInstance3D.new()
	fireball.name = "ChapaFireball"
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.34
	sphere.height = 0.68
	sphere.radial_segments = 24
	sphere.rings = 12
	fireball.mesh = sphere
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.17, 0.025)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.08, 0.005)
	material.emission_energy_multiplier = 6.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	fireball.material_override = material
	fireball.position = global_position + Vector3.UP * 1.2 + aim * 0.7
	world.add_child(fireball)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(fireball, "position", fireball.position + aim.normalized() * 7.0, 0.9)
	tween.tween_property(fireball, "scale", Vector3(0.08, 0.08, 0.08), 0.9)
	tween.tween_property(material, "emission_energy_multiplier", 0.2, 0.9)
	tween.set_parallel(false)
	tween.tween_callback(fireball.queue_free)


func cast_super() -> bool:
	# Pas de limite de temps d'utilisation : le super dépend du niveau et de l'énergie.
	if progress == null or not progress.super_unlocked():
		return false
	if not is_bot and energy < ENERGY_COST_SUPER:
		_notify_no_energy()
		return false
	if not SuperAbility.cast(self):
		return false
	if not is_bot:
		_spend_energy(ENERGY_COST_SUPER)
	_super_buffer_timer = 0.0
	# Hitstop court sur attaque spéciale niv.4 (super) pour plus d'impact.
	apply_hitstop(Prototype3DCharacterFeel.SUPER_HITSTOP)
	if not is_bot:
		_play_magic_fx("super")
	changed.emit()
	return true


## Gagne de l'expérience (les bots n'en ont pas) ; annonce les montées de niveau.
func gain_xp(amount: int) -> void:
	if is_bot or progress == null:
		return
	if progress.add_xp(amount) and world != null:
		# L'énergie max augmente avec le niveau (varie selon tribu + niveau).
		var stats: Dictionary = ClanData.stats(clan)
		var base_energy: float = float(stats.get("max_energy", 100.0))
		energy_max = base_energy + float(maxi(progress.level - 1, 0)) * float(PlayerProgress.ENERGY_PER_LEVEL)
		energy = minf(energy, energy_max)
		world.effects.popup(global_position, "NIVEAU %d !" % progress.level, Color(1.0, 0.9, 0.4))
		world.effects.pulse(global_position, Color(1.0, 0.9, 0.4), 3.0)
		changed.emit()
func start_dash(direction: Vector3, duration: float) -> void:
	dash_direction = direction.normalized()
	dash_left = duration


func take_damage(amount: float, from: Node = null) -> void:
	if not alive or protected > 0.0:
		return
	hp -= amount
	Sfx.play(Sfx.Sound.HIT_FLESH, -2.0)
	if world != null:
		world.effects.hit(self, amount)
	if hp <= 0.0:
		hp = 0.0
		if animation_controller != null:
			animation_controller.play_death()
		alive = false
		state = State.DEAD
		velocity = Vector3.ZERO
		remove_from_group("prototype_damageable")
		eliminated.emit(self)
		if world != null:
			world.actor_eliminated(self, from)
	changed.emit()
