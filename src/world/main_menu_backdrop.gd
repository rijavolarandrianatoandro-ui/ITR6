class_name MainMenuBackdrop
extends Node3D

## Scène de menu en 3D, éclairée avec un ciel clair et un diorama stylisé.

const AVATAR_PATH: String = "res://Assets/Models/GLB format/Sakalava_avatar.glb"
const TREE_PATH: String = "res://Assets/Models/GLB format/pine.glb"
const AUTUMN_PATH: String = "res://Assets/Models/GLB format/tree-autumn.glb"
const BOAT_PATH: String = "res://Assets/Models/GLB format/boat.glb"


func _ready() -> void:
	_build_environment()
	_build_landscape()
	_build_decor()
	_build_character()


func _build_environment() -> void:
	var camera: Camera3D = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		return
	var world_environment: WorldEnvironment = get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_environment == null:
		world_environment = WorldEnvironment.new()
		get_parent().add_child(world_environment)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.30, 0.52)
	sky_material.sky_horizon_color = Color(0.96, 0.61, 0.40)
	sky_material.ground_bottom_color = Color(0.12, 0.19, 0.22)
	sky_material.ground_horizon_color = Color(0.77, 0.62, 0.48)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.81, 0.90)
	environment.ambient_light_energy = 0.9
	world_environment.environment = environment
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -25.0, 0.0)
	sun.light_color = Color(1.0, 0.77, 0.57)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)


func _build_landscape() -> void:
	var land: MeshInstance3D = MeshInstance3D.new()
	var land_mesh: PlaneMesh = PlaneMesh.new()
	land_mesh.size = Vector2(90.0, 90.0)
	land.mesh = land_mesh
	land.position = Vector3(0.0, -0.3, -6.0)
	land.material_override = _mat(Color(0.29, 0.39, 0.25), 0.93)
	add_child(land)
	var lake: MeshInstance3D = MeshInstance3D.new()
	var lake_mesh: PlaneMesh = PlaneMesh.new()
	lake_mesh.size = Vector2(110.0, 45.0)
	lake.mesh = lake_mesh
	lake.position = Vector3(0.0, -1.2, -35.0)
	lake.material_override = _mat(Color(0.08, 0.43, 0.58), 0.2)
	add_child(lake)
	for index: int in 9:
		var ridge: MeshInstance3D = MeshInstance3D.new()
		var ridge_mesh: SphereMesh = SphereMesh.new()
		ridge_mesh.radius = 12.0 + float(index % 3) * 3.0
		ridge_mesh.height = ridge_mesh.radius * 1.35
		ridge.mesh = ridge_mesh
		ridge.position = Vector3(float(index - 4) * 14.0, 5.0, -49.0 - float(index % 2) * 5.0)
		ridge.scale = Vector3(1.0, 1.45, 0.7)
		ridge.material_override = _mat(Color(0.48, 0.55, 0.58) if index % 2 == 0 else Color(0.68, 0.67, 0.61), 1.0)
		add_child(ridge)


func _build_decor() -> void:
	var pine: PackedScene = load(TREE_PATH) as PackedScene if ResourceLoader.exists(TREE_PATH) else null
	var autumn: PackedScene = load(AUTUMN_PATH) as PackedScene if ResourceLoader.exists(AUTUMN_PATH) else null
	for index: int in 16:
		var source: PackedScene = autumn if index % 4 == 0 else pine
		if source == null:
			continue
		var tree: Node3D = source.instantiate() as Node3D
		if tree == null:
			continue
		tree.position = Vector3(float(index % 8 - 4) * 9.0, 0.0, 10.0 - floorf(float(index) / 8.0) * 13.0)
		tree.scale = Vector3.ONE * 1.25
		add_child(tree)
	var boat_scene: PackedScene = load(BOAT_PATH) as PackedScene if ResourceLoader.exists(BOAT_PATH) else null
	if boat_scene != null:
		var boat: Node3D = boat_scene.instantiate() as Node3D
		if boat != null:
			boat.position = Vector3(0.0, -0.75, -29.0)
			boat.scale = Vector3.ONE * 2.0
			add_child(boat)


func _build_character() -> void:
	if not ResourceLoader.exists(AVATAR_PATH):
		return
	var avatar_scene: PackedScene = load(AVATAR_PATH) as PackedScene
	if avatar_scene == null:
		return
	var avatar: Node3D = avatar_scene.instantiate() as Node3D
	if avatar == null:
		return
	avatar.name = "MenuAvatar"
	avatar.position = Vector3(-5.0, 0.0, 3.0)
	avatar.rotation.y = deg_to_rad(25.0)
	avatar.scale = Vector3.ONE * 1.25
	add_child(avatar)


func _mat(color: Color, roughness_value: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness_value
	return material
