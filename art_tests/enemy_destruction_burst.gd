@tool
extends Node3D
class_name EnemyDestructionBurst

signal burst_completed(burst_instance: EnemyDestructionBurst)

# ==============================================================================
# ENEMY DESTRUCTION VISUAL LAB 01 — GEOMETRIC DISASSEMBLY BURST
# Sequence:
#   1. Kill Flash (0.05 - 0.08s): Instant intense pure-white HDR burst + scale punch.
#   2. Geometric Disassembly (0.45 - 0.65s): 6-10 faceted low-poly fragments
#      (dark graphite body with archetype-colored wire/emissive edge accents)
#      flung radially in 3D with independent tumbling.
#   3. Archetype Energy Sparks / Burst (0.25 - 0.40s): Short luminous energy
#      streaks / needles radiating along trajectory vectors.
#   4. Deterministic Auto-Cleanup: Frees all resources and node instances when done.
# ==============================================================================

# Canonical Archetype Color Palette
const ARCHETYPE_COLORS = {
	"stinger": Color(1.0, 0.18, 0.18, 1.0),      # RED
	"raider": Color(0.15, 1.0, 0.35, 1.0),       # GREEN
	"rammer": Color(1.0, 0.58, 0.08, 1.0),       # ORANGE
	"weaver": Color(0.88, 0.22, 1.0, 1.0),       # PURPLE
	"interceptor": Color(0.18, 0.70, 1.0, 1.0),  # BLUE
	"player": Color(0.25, 0.95, 1.0, 1.0)        # CYAN -- matches ToroidFighter engine identity
}

const BODY_DARK_COLOR = Color(0.03, 0.035, 0.045, 1.0)

# Fragment internal structure
class FragmentData:
	var node: Node3D
	var velocity: Vector3
	var angular_velocity: Vector3
	var initial_scale: Vector3

var fragments: Array[FragmentData] = []
var spark_particles: GPUParticles3D = null
var flash_mesh: MeshInstance3D = null

var total_duration: float = 0.65
var flash_duration: float = 0.07
var elapsed_time: float = 0.0

var archetype_name: String = "stinger"
var archetype_color: Color = Color(1.0, 0.2, 0.2, 1.0)
var sound_destruction = preload("res://assets/sound/fx/enemy_destruction.wav")

func init_burst(p_archetype: String, p_transform: Transform3D, p_linear_velocity: Vector3 = Vector3.ZERO) -> void:
	archetype_name = p_archetype.to_lower()
	if ARCHETYPE_COLORS.has(archetype_name):
		archetype_color = ARCHETYPE_COLORS[archetype_name]
	else:
		archetype_color = Color(1.0, 0.3, 0.3, 1.0)
	
	global_transform = p_transform
	
	_build_kill_flash()
	_build_archetype_fragments(p_linear_velocity)
	_build_energy_sparks()
	_on_destruction_start()

func _on_destruction_start() -> void:
	# Clean single-point hook for destruction sound effect
	if not sound_destruction or not is_inside_tree():
		return
	var audio = AudioStreamPlayer.new()
	audio.name = "DestructionAudio"
	audio.stream = sound_destruction
	audio.volume_db = -1.5
	audio.pitch_scale = randf_range(0.94, 1.06) # Subtle natural pitch variation
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func _build_kill_flash() -> void:
	flash_mesh = MeshInstance3D.new()
	flash_mesh.name = "KillFlashCore"
	
	var sphere = SphereMesh.new()
	sphere.radius = 1.6
	sphere.height = 3.2
	sphere.radial_segments = 16
	sphere.rings = 10
	flash_mesh.mesh = sphere
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(3.5, 3.5, 3.5, 1.0) # High-energy HDR white flash
	flash_mesh.material_override = mat
	
	add_child(flash_mesh)

func _build_archetype_fragments(base_vel: Vector3) -> void:
	# Shared materials for debris to minimize draw overhead
	var body_mat = StandardMaterial3D.new()
	body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	body_mat.cull_mode = BaseMaterial3D.CULL_BACK
	body_mat.albedo_color = BODY_DARK_COLOR
	body_mat.metallic = 0.3
	body_mat.roughness = 0.4
	
	var wire_mat = StandardMaterial3D.new()
	wire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wire_mat.albedo_color = archetype_color * 4.5
	
	# Select fragment blueprints based on archetype silhouette identity
	var frag_blueprints = _get_archetype_fragment_blueprints(archetype_name)
	
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	
	for bp in frag_blueprints:
		var frag_root = Node3D.new()
		frag_root.position = bp.get("pos", Vector3.ZERO)
		
		# 1. Dark low-poly faceted body mesh
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var verts: Array = bp.get("verts", [])
		var tris: Array = bp.get("tris", [])
		for tri in tris:
			st.add_vertex(verts[tri[0]])
			st.add_vertex(verts[tri[1]])
			st.add_vertex(verts[tri[2]])
		st.generate_normals()
		var mesh_inst = MeshInstance3D.new()
		mesh_inst.mesh = st.commit()
		mesh_inst.material_override = body_mat
		frag_root.add_child(mesh_inst)
		
		# 2. Glowing archetype-colored wireframe contours
		var lines: Array = bp.get("lines", [])
		if lines.size() > 0:
			var st_w = SurfaceTool.new()
			st_w.begin(Mesh.PRIMITIVE_LINES)
			for line in lines:
				st_w.add_vertex(verts[line[0]])
				st_w.add_vertex(verts[line[1]])
			var wire_inst = MeshInstance3D.new()
			wire_inst.mesh = st_w.commit()
			wire_inst.material_override = wire_mat
			frag_root.add_child(wire_inst)
		
		add_child(frag_root)
		
		# Calculate 3D radial launch vector
		var local_dir = bp.get("dir", Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized())
		var speed = rng.randf_range(7.0, 14.0)
		var forward_bias = Vector3(0.0, 0.0, rng.randf_range(-3.0, 3.0))
		var launch_vel = local_dir * speed + base_vel * 0.3 + forward_bias
		
		var ang_vel = Vector3(
			rng.randf_range(-12.0, 12.0),
			rng.randf_range(-12.0, 12.0),
			rng.randf_range(-12.0, 12.0)
		)
		
		var fd = FragmentData.new()
		fd.node = frag_root
		fd.velocity = launch_vel
		fd.angular_velocity = ang_vel
		fd.initial_scale = Vector3.ONE
		fragments.append(fd)

func _get_archetype_fragment_blueprints(type: String) -> Array:
	var blueprints: Array = []
	
	match type:
		"stinger":
			# Heavy anchor: Central diamond core halves + 4 lateral outrigger bracket chunks
			# Core Top
			blueprints.append({
				"pos": Vector3(0.0, 0.25, 0.0),
				"dir": Vector3(0.0, 1.2, 0.3).normalized(),
				"verts": [Vector3(0,0.6,-0.4), Vector3(-0.6,0,-0.4), Vector3(0.6,0,-0.4), Vector3(0,0,0.6)],
				"tris": [[0,1,2], [0,2,3], [0,3,1], [1,3,2]],
				"lines": [[0,1],[1,2],[2,0],[0,3],[1,3],[2,3]]
			})
			# Core Bottom
			blueprints.append({
				"pos": Vector3(0.0, -0.25, 0.0),
				"dir": Vector3(0.0, -1.2, -0.3).normalized(),
				"verts": [Vector3(0,-0.6,-0.4), Vector3(0.6,0,-0.4), Vector3(-0.6,0,-0.4), Vector3(0,0,0.6)],
				"tris": [[0,1,2], [0,2,3], [0,3,1], [1,3,2]],
				"lines": [[0,1],[1,2],[2,0],[0,3],[1,3],[2,3]]
			})
			# Left Outrigger Top Wing Blade
			blueprints.append({
				"pos": Vector3(-1.6, 0.8, 0.0),
				"dir": Vector3(-1.4, 0.8, 0.2).normalized(),
				"verts": [Vector3(-0.8,0.9,0.0), Vector3(0,0,-0.6), Vector3(0,0,0.6), Vector3(0.4,0,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[1,2],[2,0],[0,3]]
			})
			# Left Outrigger Bottom Wing Blade
			blueprints.append({
				"pos": Vector3(-1.6, -0.8, 0.0),
				"dir": Vector3(-1.4, -0.8, -0.2).normalized(),
				"verts": [Vector3(-0.8,-0.9,0.0), Vector3(0,0,0.6), Vector3(0,0,-0.6), Vector3(0.4,0,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[1,2],[2,0],[0,3]]
			})
			# Right Outrigger Top Wing Blade
			blueprints.append({
				"pos": Vector3(1.6, 0.8, 0.0),
				"dir": Vector3(1.4, 0.8, 0.2).normalized(),
				"verts": [Vector3(0.8,0.9,0.0), Vector3(0,0,0.6), Vector3(0,0,-0.6), Vector3(-0.4,0,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[1,2],[2,0],[0,3]]
			})
			# Right Outrigger Bottom Wing Blade
			blueprints.append({
				"pos": Vector3(1.6, -0.8, 0.0),
				"dir": Vector3(1.4, -0.8, -0.2).normalized(),
				"verts": [Vector3(0.8,-0.9,0.0), Vector3(0,0,-0.6), Vector3(0,0,0.6), Vector3(-0.4,0,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[1,2],[2,0],[0,3]]
			})
			# Fore Lance
			blueprints.append({
				"pos": Vector3(0.0, 0.0, -0.8),
				"dir": Vector3(0.0, 0.0, -1.5).normalized(),
				"verts": [Vector3(0,0,-0.8), Vector3(-0.3,0.3,0), Vector3(0.3,0.3,0), Vector3(0,-0.3,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2],[2,3],[3,1]]
			})
			# Aft Engine
			blueprints.append({
				"pos": Vector3(0.0, 0.0, 0.8),
				"dir": Vector3(0.0, 0.0, 1.5).normalized(),
				"verts": [Vector3(0,0,0.7), Vector3(0.3,0.3,0), Vector3(-0.3,0.3,0), Vector3(0,-0.3,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2],[2,3],[3,1]]
			})
			
		"raider":
			# 4-prong forward knife blades + central elongated diamond shards
			# 4 Forward Blades
			blueprints.append({
				"pos": Vector3(-1.2, 0.8, -0.6),
				"dir": Vector3(-1.2, 0.8, -0.8).normalized(),
				"verts": [Vector3(-0.6,0.6,-0.8), Vector3(0,0,0.5), Vector3(0.3,0,0)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			blueprints.append({
				"pos": Vector3(-1.2, -0.8, -0.6),
				"dir": Vector3(-1.2, -0.8, -0.8).normalized(),
				"verts": [Vector3(-0.6,-0.6,-0.8), Vector3(0.3,0,0), Vector3(0,0,0.5)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			blueprints.append({
				"pos": Vector3(1.2, 0.8, -0.6),
				"dir": Vector3(1.2, 0.8, -0.8).normalized(),
				"verts": [Vector3(0.6,0.6,-0.8), Vector3(-0.3,0,0), Vector3(0,0,0.5)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			blueprints.append({
				"pos": Vector3(1.2, -0.8, -0.6),
				"dir": Vector3(1.2, -0.8, -0.8).normalized(),
				"verts": [Vector3(0.6,-0.6,-0.8), Vector3(0,0,0.5), Vector3(-0.3,0,0)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Nose Wedge
			blueprints.append({
				"pos": Vector3(0.0, 0.0, -1.0),
				"dir": Vector3(0.0, 0.2, -1.6).normalized(),
				"verts": [Vector3(0,0,-1.0), Vector3(-0.4,0.3,0.3), Vector3(0.4,0.3,0.3), Vector3(0,-0.3,0.3)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2],[2,3],[3,1]]
			})
			# Dorsal Spine
			blueprints.append({
				"pos": Vector3(0.0, 0.3, 0.2),
				"dir": Vector3(0.0, 1.4, 0.2).normalized(),
				"verts": [Vector3(0,0.4,0), Vector3(-0.3,0,-0.5), Vector3(0.3,0,-0.5), Vector3(0,0,0.7)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2]]
			})
			# Ventral Keel
			blueprints.append({
				"pos": Vector3(0.0, -0.3, 0.2),
				"dir": Vector3(0.0, -1.4, 0.2).normalized(),
				"verts": [Vector3(0,-0.4,0), Vector3(0.3,0,-0.5), Vector3(-0.3,0,-0.5), Vector3(0,0,0.7)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2]]
			})
			# Aft Twin Exhaust
			blueprints.append({
				"pos": Vector3(0.0, 0.0, 0.8),
				"dir": Vector3(0.0, 0.0, 1.6).normalized(),
				"verts": [Vector3(0,0,0.8), Vector3(0.4,0.2,0), Vector3(-0.4,0.2,0), Vector3(0,-0.3,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3]]
			})
			
		"rammer":
			# Long penetrating dart shards + cruciform stabilizing fins
			# Long Needle Spear Nose
			blueprints.append({
				"pos": Vector3(0.0, 0.0, -1.8),
				"dir": Vector3(0.0, 0.1, -1.8).normalized(),
				"verts": [Vector3(0,0,-1.6), Vector3(-0.25,0.25,0.5), Vector3(0.25,0.25,0.5), Vector3(0,-0.3,0.5)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2],[2,3],[3,1]]
			})
			# Mid Shaft Left
			blueprints.append({
				"pos": Vector3(-0.3, 0.0, 0.0),
				"dir": Vector3(-1.3, 0.2, 0.1).normalized(),
				"verts": [Vector3(-0.3,0.3,-0.6), Vector3(-0.4,0.4,0.6), Vector3(0,0,0.6), Vector3(0,0,-0.6)],
				"tris": [[0,1,2], [0,2,3]],
				"lines": [[0,1],[1,2],[2,3],[3,0]]
			})
			# Mid Shaft Right
			blueprints.append({
				"pos": Vector3(0.3, 0.0, 0.0),
				"dir": Vector3(1.3, -0.2, 0.1).normalized(),
				"verts": [Vector3(0.3,0.3,-0.6), Vector3(0,0,-0.6), Vector3(0,0,0.6), Vector3(0.4,0.4,0.6)],
				"tris": [[0,1,2], [0,2,3]],
				"lines": [[0,1],[1,2],[2,3],[3,0]]
			})
			# Top Tail Fin
			blueprints.append({
				"pos": Vector3(0.0, 0.8, 0.9),
				"dir": Vector3(0.0, 1.6, 0.6).normalized(),
				"verts": [Vector3(0,0.9,0.5), Vector3(0,0,-0.4), Vector3(0,0,0.5)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Bottom Tail Fin
			blueprints.append({
				"pos": Vector3(0.0, -0.8, 0.9),
				"dir": Vector3(0.0, -1.6, 0.6).normalized(),
				"verts": [Vector3(0,-0.9,0.5), Vector3(0,0,0.5), Vector3(0,0,-0.4)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Left Tail Fin
			blueprints.append({
				"pos": Vector3(-0.8, 0.0, 0.9),
				"dir": Vector3(-1.6, 0.0, 0.6).normalized(),
				"verts": [Vector3(-0.9,0,0.5), Vector3(0,0,0.5), Vector3(0,0,-0.4)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Right Tail Fin
			blueprints.append({
				"pos": Vector3(0.8, 0.0, 0.9),
				"dir": Vector3(1.6, 0.0, 0.6).normalized(),
				"verts": [Vector3(0.9,0,0.5), Vector3(0,0,-0.4), Vector3(0,0,0.5)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Massive Booster Core
			blueprints.append({
				"pos": Vector3(0.0, 0.0, 1.2),
				"dir": Vector3(0.0, 0.0, 1.8).normalized(),
				"verts": [Vector3(0,0,0.7), Vector3(-0.4,0.4,0), Vector3(0.4,0.4,0), Vector3(0.4,-0.4,0), Vector3(-0.4,-0.4,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,4], [0,4,1]],
				"lines": [[0,1],[0,2],[0,3],[0,4],[1,2],[2,3],[3,4],[4,1]]
			})
			
		"weaver":
			# Predatory beak + descending inverted-gull wing fragments
			# Predatory Beak / Head
			blueprints.append({
				"pos": Vector3(0.0, 0.0, -1.6),
				"dir": Vector3(0.0, -0.4, -1.8).normalized(),
				"verts": [Vector3(0,-0.1,-1.2), Vector3(0,0.3,0.4), Vector3(-0.3,0,0.4), Vector3(0.3,0,0.4)],
				"tris": [[0,1,2], [0,3,1], [0,2,3]],
				"lines": [[0,1],[0,2],[0,3],[1,2],[2,3],[3,1]]
			})
			# Raised Dorsal Spine / Hump
			blueprints.append({
				"pos": Vector3(0.0, 0.4, 0.1),
				"dir": Vector3(0.0, 1.5, 0.2).normalized(),
				"verts": [Vector3(0,0.5,0.0), Vector3(-0.5,0,-0.4), Vector3(0.5,0,-0.4), Vector3(0,0,0.8)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2]]
			})
			# Left Gull Wing Outer Tip (Downward-canted)
			blueprints.append({
				"pos": Vector3(-1.8, -0.5, -0.2),
				"dir": Vector3(-1.6, -0.6, -0.4).normalized(),
				"verts": [Vector3(-1.0,-0.4,-0.4), Vector3(0,0.4,-0.1), Vector3(0,-0.2,0.6)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Left Gull Wing Inboard Shoulder
			blueprints.append({
				"pos": Vector3(-0.8, 0.3, 0.2),
				"dir": Vector3(-1.2, 0.8, 0.3).normalized(),
				"verts": [Vector3(-0.6,0.3,0), Vector3(0,0,-0.4), Vector3(0,0,0.6)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Right Gull Wing Outer Tip (Downward-canted)
			blueprints.append({
				"pos": Vector3(1.8, -0.5, -0.2),
				"dir": Vector3(1.6, -0.6, -0.4).normalized(),
				"verts": [Vector3(1.0,-0.4,-0.4), Vector3(0,-0.2,0.6), Vector3(0,0.4,-0.1)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Right Gull Wing Inboard Shoulder
			blueprints.append({
				"pos": Vector3(0.8, 0.3, 0.2),
				"dir": Vector3(1.2, 0.8, 0.3).normalized(),
				"verts": [Vector3(0.6,0.3,0), Vector3(0,0,0.6), Vector3(0,0,-0.4)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Ventral Keel
			blueprints.append({
				"pos": Vector3(0.0, -0.4, 0.3),
				"dir": Vector3(0.0, -1.4, 0.4).normalized(),
				"verts": [Vector3(0,-0.4,0), Vector3(0.4,0,-0.4), Vector3(-0.4,0,-0.4), Vector3(0,0,0.7)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3]]
			})
			# Aft Twin Nozzles
			blueprints.append({
				"pos": Vector3(0.0, 0.1, 1.1),
				"dir": Vector3(0.0, 0.0, 1.6).normalized(),
				"verts": [Vector3(0,0,0.7), Vector3(-0.4,0.2,0), Vector3(0.4,0.2,0), Vector3(0,-0.2,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3]]
			})
			
		"interceptor", _:
			# Needle delta fuselage + swept wing facets
			# Sharp Needle Beak
			blueprints.append({
				"pos": Vector3(0.0, 0.0, -1.6),
				"dir": Vector3(0.0, 0.1, -1.8).normalized(),
				"verts": [Vector3(0,0,-1.3), Vector3(-0.3,0.2,0.4), Vector3(0.3,0.2,0.4), Vector3(0,-0.3,0.4)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2],[2,3],[3,1]]
			})
			# Left Swept Delta Wing (Leading & Trailing edges)
			blueprints.append({
				"pos": Vector3(-1.4, 0.0, 0.3),
				"dir": Vector3(-1.6, 0.4, 0.1).normalized(),
				"verts": [Vector3(-1.2,0.1,0.2), Vector3(0,0.2,-0.5), Vector3(0,0,0.8)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Right Swept Delta Wing
			blueprints.append({
				"pos": Vector3(1.4, 0.0, 0.3),
				"dir": Vector3(1.6, 0.4, 0.1).normalized(),
				"verts": [Vector3(1.2,0.1,0.2), Vector3(0,0,0.8), Vector3(0,0.2,-0.5)],
				"tris": [[0,1,2]],
				"lines": [[0,1],[1,2],[2,0]]
			})
			# Dorsal Ridge Spine Apex
			blueprints.append({
				"pos": Vector3(0.0, 0.35, -0.2),
				"dir": Vector3(0.0, 1.4, -0.2).normalized(),
				"verts": [Vector3(0,0.4,0), Vector3(-0.4,0,-0.4), Vector3(0.4,0,-0.4), Vector3(0,0,0.6)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2]]
			})
			# Ventral Keel Underbelly
			blueprints.append({
				"pos": Vector3(0.0, -0.3, 0.0),
				"dir": Vector3(0.0, -1.4, 0.2).normalized(),
				"verts": [Vector3(0,-0.35,0), Vector3(0.35,0,-0.4), Vector3(-0.35,0,-0.4), Vector3(0,0,0.6)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3],[1,2]]
			})
			# Aft Twin Engine Core
			blueprints.append({
				"pos": Vector3(0.0, 0.1, 1.1),
				"dir": Vector3(0.0, 0.0, 1.7).normalized(),
				"verts": [Vector3(0,0,0.7), Vector3(-0.35,0.2,0), Vector3(0.35,0.2,0), Vector3(0,-0.2,0)],
				"tris": [[0,1,2], [0,2,3], [0,3,1]],
				"lines": [[0,1],[0,2],[0,3]]
			})
	
	return blueprints

func _build_energy_sparks() -> void:
	spark_particles = GPUParticles3D.new()
	spark_particles.name = "EnergySparks"
	spark_particles.amount = 28
	spark_particles.lifetime = 0.38
	spark_particles.one_shot = true
	spark_particles.explosiveness = 0.95
	spark_particles.randomness = 0.3
	spark_particles.local_coords = false
	
	var p_mat = ParticleProcessMaterial.new()
	p_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p_mat.emission_sphere_radius = 0.3
	p_mat.direction = Vector3(0.0, 0.0, 0.0)
	p_mat.spread = 180.0
	p_mat.initial_velocity_min = 14.0
	p_mat.initial_velocity_max = 24.0
	p_mat.gravity = Vector3.ZERO
	p_mat.damping_min = 12.0
	p_mat.damping_max = 18.0
	
	# Color gradient: Ultra-bright white-colored HDR -> Archetype colored -> Transparent fade
	var grad = Gradient.new()
	grad.set_color(0, Color(3.5, 3.5, 3.5, 1.0))
	grad.set_color(1, archetype_color * 3.0)
	grad.add_point(0.25, archetype_color * 4.0)
	grad.add_point(1.0, Color(archetype_color.r, archetype_color.g, archetype_color.b, 0.0))
	var grad_tex = GradientTexture1D.new()
	grad_tex.gradient = grad
	p_mat.color_ramp = grad_tex
	
	# Scale Curve: Stretched / expanding needles
	var curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.6, 0.7))
	curve.add_point(Vector2(1.0, 0.0))
	var curve_tex = CurveTexture.new()
	curve_tex.curve = curve
	p_mat.scale_curve = curve_tex
	
	spark_particles.process_material = p_mat
	
	# Quad draw pass with additive blend
	var spark_mat = StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	
	var quad_mesh = QuadMesh.new()
	quad_mesh.size = Vector2(0.22, 0.22)
	quad_mesh.material = spark_mat
	spark_particles.draw_pass_1 = quad_mesh
	
	add_child(spark_particles)
	spark_particles.emitting = true

func _process(delta: float) -> void:
	elapsed_time += delta
	
	# 1. Kill Flash Lifecycle (0.00s -> 0.07s)
	if flash_mesh and is_instance_valid(flash_mesh):
		if elapsed_time <= flash_duration:
			var flash_progress = elapsed_time / flash_duration
			var flash_scale = lerp(1.2, 1.9, flash_progress)
			flash_mesh.scale = Vector3(flash_scale, flash_scale, flash_scale)
			var flash_alpha = 1.0 - flash_progress
			if flash_mesh.material_override is StandardMaterial3D:
				var f_mat = flash_mesh.material_override as StandardMaterial3D
				f_mat.albedo_color = Color(3.5 * flash_alpha, 3.5 * flash_alpha, 3.5 * flash_alpha, flash_alpha)
		else:
			flash_mesh.queue_free()
			flash_mesh = null
	
	# 2. Fragment Motion & Independent Tumbling (0.00s -> 0.65s)
	var frag_progress = clampf(elapsed_time / total_duration, 0.0, 1.0)
	var fade_scale = 1.0 - ease(frag_progress, 2.0)
	
	for fd in fragments:
		if fd.node and is_instance_valid(fd.node):
			# Linear kinematic displacement
			fd.node.position += fd.velocity * delta
			# Independent 3-axis angular rotation
			fd.node.rotate_x(fd.angular_velocity.x * delta)
			fd.node.rotate_y(fd.angular_velocity.y * delta)
			fd.node.rotate_z(fd.angular_velocity.z * delta)
			# Scale taper / shrink to zero near end of life
			fd.node.scale = fd.initial_scale * fade_scale
	
	# 3. Deterministic Auto-Cleanup
	if elapsed_time >= total_duration:
		burst_completed.emit(self)
		queue_free()
