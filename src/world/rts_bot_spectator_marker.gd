class_name RTSBotSpectatorMarker
extends Node3D

## Marqueur flottant au-dessus des bots, rendu lisible de loin.

const TEAM_COLORS: Array[Color] = [Color(0.08, 0.82, 1.0), Color(1.0, 0.22, 0.12)]
const HEIGHT: float = 8.5

var _visual: Node3D = null
var _bot: Node3D = null


func setup(team_id: int) -> void:
	_bot = get_parent() as Node3D
	position = Vector3(0.0, HEIGHT, 0.0)
	_visual = Node3D.new()
	add_child(_visual)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = TEAM_COLORS[team_id % TEAM_COLORS.size()]
	material.emission_enabled = true
	material.emission = TEAM_COLORS[team_id % TEAM_COLORS.size()]
	material.emission_energy_multiplier = 3.5
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var stem_mesh: CylinderMesh = CylinderMesh.new()
	stem_mesh.top_radius = 0.09
	stem_mesh.bottom_radius = 0.09
	stem_mesh.height = 1.6
	stem_mesh.material = material
	var stem: MeshInstance3D = MeshInstance3D.new()
	stem.mesh = stem_mesh
	stem.position.y = 0.8
	_visual.add_child(stem)
	var marker_mesh: SphereMesh = SphereMesh.new()
	marker_mesh.radius = 0.55
	marker_mesh.height = 0.9
	marker_mesh.material = material
	var marker: MeshInstance3D = MeshInstance3D.new()
	marker.mesh = marker_mesh
	marker.position.y = 1.65
	_visual.add_child(marker)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED


func _process(_delta: float) -> void:
	if not is_instance_valid(_bot):
		return
	global_position = _bot.global_position + Vector3(0.0, HEIGHT, 0.0)
