@tool
extends Node3D
class_name ReadabilityReference

# ==============================================================================
# READABILITY REFERENCE LAYER
# Displays canonical production gameplay objects against the active background:
#   - 5 Canonical Enemy Archetypes (STINGER, RAIDER, RAMMER, WEAVER, INTERCEPTOR)
#   - Player Lasers (Cyan/White beams)
#   - Hostile Bullets (White core + Orange-Red halo)
#   - Aim Reticle & Depth Ring
# ==============================================================================

var enemy_nodes: Array[Node3D] = []
var bullet_nodes: Array[Node3D] = []
var laser_nodes: Array[Node3D] = []
var reticle_root: Node3D

var current_time: float = 0.0

func _ready() -> void:
	_build_enemy_references()
	_build_projectile_references()
	_build_reticle_reference()

func _build_enemy_references() -> void:
	var archetypes = [
		{"name": "STINGER", "script": "res://art_tests/stinger_mesh_visual.gd", "pos": Vector3(-9.0, 3.5, -35.0)},
		{"name": "RAIDER", "script": "res://art_tests/raider_mesh_visual.gd", "pos": Vector3(-4.5, -3.0, -32.0)},
		{"name": "RAMMER", "script": "res://art_tests/rammer_mesh_visual.gd", "pos": Vector3(0.0, 4.2, -28.0)},
		{"name": "WEAVER", "script": "res://art_tests/weaver_mesh_visual.gd", "pos": Vector3(4.5, -3.0, -36.0)},
		{"name": "INTERCEPTOR", "script": "res://art_tests/interceptor_mesh_visual.gd", "pos": Vector3(9.0, 3.5, -34.0)}
	]
	
	for entry in archetypes:
		var node = Node3D.new()
		node.name = entry["name"] + "_Ref"
		node.position = entry["pos"]
		
		var script_res = load(entry["script"])
		if script_res:
			var visual = script_res.new()
			if "auto_rotate" in visual:
				visual.auto_rotate = false
			node.add_child(visual)
		
		add_child(node)
		enemy_nodes.append(node)

func _build_projectile_references() -> void:
	# 1. Player Dual Lasers (Electric Cyan/White)
	var laser_mat = StandardMaterial3D.new()
	laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	laser_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	laser_mat.albedo_color = Color(0.2, 2.0, 3.2, 1.0)
	
	var laser_mesh = BoxMesh.new()
	laser_mesh.size = Vector3(0.18, 0.18, 4.2)
	
	for x_offset in [-1.8, 1.8]:
		var l_node = MeshInstance3D.new()
		l_node.name = "PlayerLaser_Ref"
		l_node.mesh = laser_mesh
		l_node.material_override = laser_mat
		l_node.position = Vector3(x_offset, -1.2, -22.0)
		add_child(l_node)
		laser_nodes.append(l_node)
	
	# 2. Hostile Bullets (Pure white core + orange-red additive halo)
	var core_mat = StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(3.5, 3.5, 3.5, 1.0)
	
	var halo_mat = StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.albedo_color = Color(3.0, 0.5, 0.05, 0.85)
	
	var core_mesh = SphereMesh.new()
	core_mesh.radius = 0.22
	core_mesh.height = 0.44
	
	var halo_mesh = SphereMesh.new()
	halo_mesh.radius = 0.55
	halo_mesh.height = 1.1
	
	for x_offset in [-6.0, 6.0]:
		var b_root = Node3D.new()
		b_root.name = "HostileBullet_Ref"
		b_root.position = Vector3(x_offset, 0.5, -26.0)
		
		var core = MeshInstance3D.new()
		core.mesh = core_mesh
		core.material_override = core_mat
		b_root.add_child(core)
		
		var halo = MeshInstance3D.new()
		halo.mesh = halo_mesh
		halo.material_override = halo_mat
		b_root.add_child(halo)
		
		add_child(b_root)
		bullet_nodes.append(b_root)

func _build_reticle_reference() -> void:
	reticle_root = Node3D.new()
	reticle_root.name = "ReticleReference"
	reticle_root.position = Vector3(0, 0, -40.0)
	
	# Depth ring
	var ring_mesh = TorusMesh.new()
	ring_mesh.inner_radius = 1.1
	ring_mesh.outer_radius = 1.25
	
	var ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.albedo_color = Color(0.3, 1.5, 2.5, 0.75)
	
	var ring_inst = MeshInstance3D.new()
	ring_inst.mesh = ring_mesh
	ring_inst.material_override = ring_mat
	ring_inst.rotation.x = PI * 0.5
	reticle_root.add_child(ring_inst)
	
	# Center dot / crosshair tick
	var dot_mesh = SphereMesh.new()
	dot_mesh.radius = 0.12
	dot_mesh.height = 0.24
	var dot_mat = StandardMaterial3D.new()
	dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot_mat.albedo_color = Color(3.0, 3.0, 3.0, 1.0)
	
	var dot_inst = MeshInstance3D.new()
	dot_inst.mesh = dot_mesh
	dot_inst.material_override = dot_mat
	reticle_root.add_child(dot_inst)
	
	add_child(reticle_root)

func _process(delta: float) -> void:
	current_time += delta
	
	# Gentle floating oscillation to test motion contrast
	for i in range(enemy_nodes.size()):
		var node = enemy_nodes[i]
		var y_bob = sin(current_time * 1.8 + i * 1.2) * 0.35
		var roll_bob = sin(current_time * 1.2 + i * 0.9) * 0.12
		node.rotation.z = roll_bob
		node.rotation.y = sin(current_time * 0.8 + i * 1.5) * 0.15
	
	# Bullet slow pulse
	for b in bullet_nodes:
		var pulse = 1.0 + sin(current_time * 8.0) * 0.15
		b.scale = Vector3.ONE * pulse
