extends Node3D
class_name PlayerShip

@export var move_speed: float = 24.0
@export var bounds_x: float = 13.5 # Inset to keep full visible ship footprint in viewport
@export var bounds_y: float = 7.2  # Inset to keep full visible ship footprint in viewport
@export var max_roll: float = deg_to_rad(28.0)
@export var max_pitch: float = deg_to_rad(15.0)
@export var roll_speed: float = 10.0

@export var fire_rate: float = 0.12 # Fast arcade rate
var fire_cooldown: float = 0.0

# CUT 5 (FORTRESS CLIMAX): optional external movement/fire-projectile-speed
# multiplier, defaulting to 1.0 (zero behavior change for Stage 1-3 or any
# caller that never touches it). Set by FortressStage during the climactic
# local slow-motion beat -- deliberately NOT Engine.time_scale, so input
# responsiveness/fire-rate/music are unaffected, only outgoing movement and
# laser velocity read this.
var external_speed_multiplier: float = 1.0

# Health / Hit feedback (CUT 6K: 1-hit Shield, 3-hit Hull)
@export var max_shield: int = 1
var current_shield: int = 1 # 1 = ACTIVE, 0 = DOWN
@export var max_hull: int = 3
var current_hull: int = 3
var is_shield_active: bool = true

# Natural Shield Recharge (30.0s continuous damage-free survival)
@export var shield_recharge_duration: float = 30.0
var shield_recharge_timer: float = 0.0

# SAM Voice Feedback & Action Barks
var sound_kill_more = preload("res://assets/sound/voice/kill_more.wav")
var sound_shieldup = preload("res://assets/sound/voice/shieldup.wav")
var sound_more_power = preload("res://assets/sound/voice/more_power.wav")
var sound_machine_gun = preload("res://assets/sound/voice/i_have_a_machine_gun.wav")

var roll_sam_barks = [
	preload("res://assets/sound/voice/sexy.wav"),
	preload("res://assets/sound/voice/yahoo.wav"),
	preload("res://assets/sound/voice/nice.wav"),
	preload("res://assets/sound/voice/oh_yeah.wav"),
	preload("res://assets/sound/voice/watch_me_roll.wav")
]
var last_roll_bark_idx: int = -1

# Synthetic Combat SFX Assets
var sound_laser_p1 = preload("res://assets/sound/fx/laser_power_1.wav")
var sound_laser_p2 = preload("res://assets/sound/fx/laser_power_2.wav")
var sound_laser_p3 = preload("res://assets/sound/fx/laser_power_3.wav")
var sound_shield_impact = preload("res://assets/sound/fx/shield_impact.wav")
var sound_hull_impact = preload("res://assets/sound/fx/hull_impact.wav")
var sound_shield_recharge = preload("res://assets/sound/fx/shield_recharge.wav")
var sound_power_up = preload("res://assets/sound/fx/power_tier_up.wav")
var sound_power_down = preload("res://assets/sound/fx/power_tier_down.wav")
var sound_barrel_roll = preload("res://assets/sound/fx/barrel_roll.wav")

var sam_audio_player: AudioStreamPlayer = null
var sfx_audio_player: AudioStreamPlayer = null
var weapon_audio_player: AudioStreamPlayer = null

var hit_flash_timer: float = 0.0
var invulnerability_timer: float = 0.0
var current_velocity: Vector3 = Vector3.ZERO
var is_lethal_disabled: bool = false
var is_intro_locked: bool = false
@export var canonical_position: Vector3 = Vector3(0.0, -2.0, 0.0)

func set_intro_locked(locked: bool) -> void:
	is_intro_locked = locked
	if locked:
		current_velocity = Vector3.ZERO
		is_barrel_rolling = false
		barrel_roll_timer = 0.0

func reset_to_canonical_pose() -> void:
	position = canonical_position
	rotation = Vector3.ZERO
	current_roll = 0.0
	current_pitch = 0.0
	current_velocity = Vector3.ZERO
	is_barrel_rolling = false
	barrel_roll_timer = 0.0

# Barrel Roll / Emergency Evasion (Active Candidate for Cut 5B / 6G)
@export var barrel_roll_cooldown_max: float = 1.0
@export var barrel_roll_duration: float = 0.45
@export var barrel_roll_invuln_duration: float = 0.38
var barrel_roll_cooldown: float = 0.0
var is_barrel_rolling: bool = false
var barrel_roll_timer: float = 0.0
var roll_direction: float = 1.0 # +1 right, -1 left
# One-shot barrel-roll request captured from key-DOWN events (Q / E / Shift).
# Edge-triggered on purpose: Godot 4.7 reports modifier keys (Shift/Ctrl/Alt)
# unreliably through Input.is_key_pressed()/is_action_pressed(), which made a
# held Shift poll retrigger the roll every cooldown. Consumed once per frame.
var _barrel_roll_requested: bool = false

# POWER Loop System (Tiers I, II, III) - Tuned for CUT 6H denser combat
@export var power_level: int = 1
@export var power_charge: float = 0.0
@export var charge_to_tier_2: float = 11.0  # 11 confirmed hits to reach POWER II (slowed from 6.0)
@export var charge_to_tier_3: float = 19.0 # 19 additional confirmed hits to reach POWER III (slowed from 10.0)

@onready var visual_root: Node3D = $VisualRoot
@onready var left_cannon: Marker3D = $LeftCannon
@onready var right_cannon: Marker3D = $RightCannon
@onready var hitbox_area: Area3D = $HitBoxArea

var current_visual: Node3D = null
var current_shield_visual: ShieldEnvelope = null

var laser_scene = preload("res://src/player_laser.tscn")
var current_roll: float = 0.0
var current_pitch: float = 0.0
var alternate_cannon: bool = false

var normal_mat: StandardMaterial3D
var hit_mat: StandardMaterial3D

# RELEASE POLISH CUT 4: local weapon-discharge light. One small OmniLight3D
# reused for every shot (no per-shot allocation, no persistent scene-wide
# light) -- repositioned to the active cannon muzzle and briefly lit from the
# single existing fire() authority. Works identically in Stage 1/2/3/Fortress
# because they all share this PlayerShip.
const WEAPON_LIGHT_RANGE: float = 7.0
const WEAPON_LIGHT_DECAY_RATE: float = 26.0
var weapon_light: OmniLight3D = null
var weapon_light_energy: float = 0.0

# Current aim point in 3D world space (at aim depth plane)
var aim_world_pos: Vector3 = Vector3(0, 0, -40.0)

# Signals for UI feedback
signal shield_changed(is_active: bool, recharge_progress: float, recharge_max: float)
signal hull_changed(current: int, max_val: int)
signal power_changed(level: int, current_charge: float, max_charge: float)
signal player_damaged()
signal power_upgraded(new_level: int)
signal barrel_roll_state_changed(is_rolling: bool, cooldown_left: float, cooldown_max: float)
signal player_lethal_condition()

func _reset_survival_and_combat_state() -> void:
	is_shield_active = true
	current_shield = 1
	current_hull = max_hull
	shield_recharge_timer = 0.0
	is_lethal_disabled = false
	power_level = 1
	power_charge = 0.0
	invulnerability_timer = 0.0
	hit_flash_timer = 0.0

# PLAYER DEATH / RUN FAILURE CUT: PlayerShip is a single persistent node
# across the whole session (never re-instantiated), so a genuine new run
# must explicitly restore everything a death sequence changed -- otherwise
# the ship would stay dead/invisible after a restart.
func reset_for_new_run() -> void:
	_reset_survival_and_combat_state()
	reset_to_canonical_pose()
	if visual_root:
		visual_root.visible = true
		visual_root.scale = Vector3.ONE
	if current_visual and current_visual.has_method("restore_normal_materials"):
		current_visual.restore_normal_materials()
	if current_shield_visual:
		current_shield_visual.set_shield_active(true)
	# SAM ENGINE PARTICLE ENTRY CUT: a fresh run must go through the same
	# OFF -> begin_engine_entrance() -> ON lifecycle as the very first run,
	# not carry over an already-ON state from the previous run.
	if current_visual and "particles_enabled" in current_visual:
		current_visual.particles_enabled = false
	_emit_survival_state()
	_emit_power_state()
	_emit_roll_state()

# SAM ENGINE PARTICLE ENTRY CUT: the single authoritative trigger for turning
# engine exhaust on -- called exactly where SAM's actual visible entrance
# begins (Run Intro's start), or immediately if Run Intro is disabled and
# gameplay begins directly. Never a timer.
func begin_engine_entrance() -> void:
	if current_visual and "particles_enabled" in current_visual:
		current_visual.particles_enabled = true

# PLAYABLE METAL TUTORIAL CUT: stages a controlled shield-down precondition
# for the SHIELD lesson using the exact same state fields take_damage()'s
# shield-down branch sets -- without its POWER-tier penalty side effect,
# since the lesson specifically needs the player to already be at POWER II
# when the real RMB transfer is demonstrated. Does not alter shield rules.
func tutorial_force_shield_down() -> void:
	is_shield_active = false
	current_shield = 0
	shield_recharge_timer = 0.0
	if current_shield_visual:
		current_shield_visual.set_shield_active(false)
	_emit_survival_state()

func _ready() -> void:
	add_to_group("player")
	position = canonical_position
	_reset_survival_and_combat_state()

	sam_audio_player = AudioStreamPlayer.new()
	sam_audio_player.name = "SAMPlayer"
	sam_audio_player.volume_db = 0.0
	sam_audio_player.bus = &"Voice"
	add_child(sam_audio_player)
	
	sfx_audio_player = AudioStreamPlayer.new()
	sfx_audio_player.name = "PlayerSFXPlayer"
	sfx_audio_player.volume_db = -1.0
	add_child(sfx_audio_player)
	
	weapon_audio_player = AudioStreamPlayer.new()
	weapon_audio_player.name = "WeaponAudioPlayer"
	weapon_audio_player.volume_db = -2.0
	add_child(weapon_audio_player)
	
	hit_mat = StandardMaterial3D.new()
	hit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hit_mat.albedo_color = Color(2.5, 2.5, 2.5, 1.0) # Pure white HDR damage flash
	
	_setup_visual()
	_setup_weapon_light()
	
	_emit_power_state()
	_emit_roll_state()
	_emit_survival_state()

func _setup_visual() -> void:
	if visual_root:
		for child in visual_root.get_children():
			if child is ToroidPlayerMeshVisual:
				current_visual = child
				current_visual.auto_rotate = false
			elif child is ShieldEnvelope:
				current_shield_visual = child
	if current_visual == null and visual_root:
		var visual_script = preload("res://src/toroid_player_mesh_visual.gd")
		current_visual = visual_script.new()
		if "auto_rotate" in current_visual:
			current_visual.auto_rotate = false
		visual_root.add_child(current_visual)
	if current_shield_visual == null and visual_root:
		var shield_script = preload("res://src/shield_envelope.gd")
		current_shield_visual = shield_script.new()
		visual_root.add_child(current_shield_visual)
	
	if current_shield_visual:
		current_shield_visual.set_shield_active(is_shield_active)

	# SAM ENGINE PARTICLE ENTRY CUT: engine exhaust must stay OFF until the
	# actual ship-entry authority (Run Intro's start, or immediate gameplay
	# start when Run Intro is disabled) explicitly begins it -- see
	# begin_engine_entrance() -- instead of emitting the instant this visual
	# is created, regardless of whether the ship is on-screen yet.
	if current_visual and "particles_enabled" in current_visual:
		current_visual.particles_enabled = false

func set_aim_target(target_3d: Vector3) -> void:
	aim_world_pos = target_3d

func _unhandled_input(event: InputEvent) -> void:
	if is_lethal_disabled or is_intro_locked:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			try_power_shield_transfer()
	elif event is InputEventKey and event.pressed and not event.echo:
		# Barrel roll is edge-triggered from the key-DOWN event only (one roll
		# per press) -- Q, E, and Shift all share this exact contract. Echo
		# events are ignored so an OS key-repeat while holding cannot retrigger.
		if _is_barrel_roll_key(event):
			_barrel_roll_requested = true

func _is_barrel_roll_key(event: InputEventKey) -> bool:
	return event.keycode == KEY_Q or event.keycode == KEY_E or event.keycode == KEY_SHIFT

func _process(delta: float) -> void:
	_handle_shield_recharge(delta)
	_handle_barrel_roll_input(delta)
	_handle_movement(delta)
	_handle_firing(delta)
	_handle_hit_feedback(delta)
	_handle_weapon_light(delta)

func _handle_shield_recharge(delta: float) -> void:
	if is_shield_active:
		shield_recharge_timer = 0.0
		return
	
	shield_recharge_timer += delta
	if shield_recharge_timer >= shield_recharge_duration:
		# 30 continuous damage-free seconds reached: Restore Shield
		is_shield_active = true
		current_shield = 1
		shield_recharge_timer = 0.0
		_play_sfx(sound_shield_recharge)
		if current_shield_visual:
			current_shield_visual.trigger_recharge_sequence()
		_emit_survival_state()

func try_power_shield_transfer() -> void:
	# If shield is already active, do nothing (silent no-op)
	if is_shield_active:
		return
	
	# If Shield is DOWN:
	if power_level > 1:
		# POWER III -> POWER II or POWER II -> POWER I
		power_level -= 1
		power_charge = 0.0
		is_shield_active = true
		current_shield = 1
		shield_recharge_timer = 0.0 # Cleanly reset natural recharge
		
		_play_sfx(sound_shield_recharge)
		_play_sam_bark(sound_shieldup, true) # Deterministic action confirmation
		
		if current_shield_visual:
			current_shield_visual.trigger_recharge_sequence()
		_update_ship_appearance()
		_emit_power_state()
		_emit_survival_state()
	else:
		# POWER I: Offensive floor, cannot sacrifice. Play SAM "Kill more!"
		_play_sam_kill_more()

func _play_sam_kill_more() -> void:
	# Minimal overlap protection: only play if not already currently playing
	_play_sam_bark(sound_kill_more, false)

func _play_sam_bark(stream: AudioStream, force_override: bool = false) -> void:
	if not sam_audio_player or not stream or not is_inside_tree():
		return
	if force_override or not sam_audio_player.playing:
		sam_audio_player.stop()
		sam_audio_player.stream = stream
		sam_audio_player.play()

func _play_sfx(stream: AudioStream, vol_offset: float = 0.0, pitch_var: float = 0.0) -> void:
	if not stream or not is_inside_tree():
		return
	var player_inst = AudioStreamPlayer.new()
	player_inst.stream = stream
	var base_vol = sfx_audio_player.volume_db if sfx_audio_player else -1.0
	player_inst.volume_db = base_vol + vol_offset
	if pitch_var > 0.0:
		player_inst.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	add_child(player_inst)
	player_inst.finished.connect(player_inst.queue_free)
	player_inst.play()

func _emit_survival_state() -> void:
	shield_changed.emit(is_shield_active, shield_recharge_timer, shield_recharge_duration)
	hull_changed.emit(current_hull, max_hull)

func _handle_barrel_roll_input(delta: float) -> void:
	# Consume this frame's edge-triggered request exactly once. Never poll a
	# held key here: a held Shift must not repeatedly retrigger the roll.
	var roll_requested := _barrel_roll_requested
	_barrel_roll_requested = false

	if barrel_roll_cooldown > 0.0:
		barrel_roll_cooldown -= delta
		if barrel_roll_cooldown < 0.0:
			barrel_roll_cooldown = 0.0
		_emit_roll_state()
	
	if is_barrel_rolling:
		barrel_roll_timer += delta
		var progress = barrel_roll_timer / barrel_roll_duration
		if progress >= 1.0:
			is_barrel_rolling = false
			_emit_roll_state()
	else:
		if is_lethal_disabled or is_intro_locked:
			return
		if roll_requested and barrel_roll_cooldown <= 0.0:
			trigger_barrel_roll()

func trigger_barrel_roll() -> void:
	is_barrel_rolling = true
	barrel_roll_timer = 0.0
	barrel_roll_cooldown = barrel_roll_cooldown_max
	invulnerability_timer = barrel_roll_invuln_duration
	
	# Play Barrel Roll movement SFX
	_play_sfx(sound_barrel_roll)
	
	# Play random non-repeating SAM action bark
	_play_random_roll_bark()
	
	# Determine roll spin direction from horizontal movement or default to right
	var move_x = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_Q):
		move_x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_E):
		move_x += 1.0
	roll_direction = -1.0 if move_x < 0 else 1.0
	
	_emit_roll_state()

func _play_random_roll_bark() -> void:
	if roll_sam_barks.is_empty():
		return
	var idx = randi() % roll_sam_barks.size()
	if idx == last_roll_bark_idx and roll_sam_barks.size() > 1:
		idx = (idx + 1) % roll_sam_barks.size()
	last_roll_bark_idx = idx
	_play_sam_bark(roll_sam_barks[idx], true)

func _emit_roll_state() -> void:
	barrel_roll_state_changed.emit(is_barrel_rolling, barrel_roll_cooldown, barrel_roll_cooldown_max)

func _handle_movement(delta: float) -> void:
	if is_lethal_disabled or is_intro_locked:
		return
	
	var move_input = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_input.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_input.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_input.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_input.y -= 1.0
	
	if move_input.length_squared() > 1.0:
		move_input = move_input.normalized()
	
	var prev_pos = position
	var effective_speed = move_speed * external_speed_multiplier
	if is_barrel_rolling:
		effective_speed = move_speed * 1.35 * external_speed_multiplier
		# If moving laterally, impulse along roll
		if move_input.x != 0.0:
			position.x += move_input.x * effective_speed * delta
		else:
			position.x += roll_direction * 6.0 * delta
	else:
		position.x += move_input.x * effective_speed * delta
	
	position.y += move_input.y * effective_speed * delta

	# Strictly clamp inside visible viewport bounds (including barrel roll)
	position.x = clampf(position.x, -bounds_x, bounds_x)
	position.y = clampf(position.y, -bounds_y, bounds_y)
	
	if delta > 0.0001:
		current_velocity = (position - prev_pos) / delta
	else:
		current_velocity = Vector3.ZERO

	if is_barrel_rolling:
		# Full 360 degree spin around Z axis with easing
		var progress = barrel_roll_timer / barrel_roll_duration
		var eased_spin = ease(progress, 0.5) * TAU * roll_direction
		rotation.z = current_roll + eased_spin
	else:
		# Responsive banking/pitch for fluid flight feel
		var target_roll = -move_input.x * max_roll
		var target_pitch = -move_input.y * max_pitch
		
		current_roll = lerpf(current_roll, target_roll, roll_speed * delta)
		current_pitch = lerpf(current_pitch, target_pitch, roll_speed * delta)
		
		rotation.z = current_roll
		rotation.x = current_pitch

func _handle_firing(delta: float) -> void:
	if fire_cooldown > 0.0:
		fire_cooldown -= delta
	
	if is_lethal_disabled or is_intro_locked:
		return
	
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE):
		if fire_cooldown <= 0.0:
			fire()
			fire_cooldown = fire_rate

func fire() -> void:
	if not laser_scene:
		return
	
	# Alternate dual cannons for satisfying arcade cadence
	var muzzle = left_cannon if alternate_cannon else right_cannon
	alternate_cannon = not alternate_cannon
	
	var muzzle_pos = muzzle.global_position if muzzle else global_position
	_trigger_weapon_light(muzzle, power_level)
	
	var laser = laser_scene.instantiate() as PlayerLaser
	get_parent().add_child(laser)
	laser.init_trajectory(muzzle_pos, aim_world_pos, power_level)
	if external_speed_multiplier != 1.0:
		laser.velocity *= external_speed_multiplier
	
	var laser_sfx = sound_laser_p1
	if power_level == 2:
		laser_sfx = sound_laser_p2
	elif power_level >= 3:
		laser_sfx = sound_laser_p3
	_play_sfx(laser_sfx, 0.0, 0.04)

# RELEASE POLISH CUT 4: reusable local muzzle-light authority. Created once,
# reused every shot, off while idle. Purely visual -- never touches damage,
# cadence, projectile authority, or any gameplay state.
func _setup_weapon_light() -> void:
	weapon_light = OmniLight3D.new()
	weapon_light.name = "WeaponLight"
	weapon_light.omni_range = WEAPON_LIGHT_RANGE
	weapon_light.omni_attenuation = 1.0
	weapon_light.light_color = Color(1.0, 0.72, 0.35)
	weapon_light.light_energy = 0.0
	weapon_light.shadow_enabled = false
	weapon_light.visible = false
	add_child(weapon_light)

func _trigger_weapon_light(muzzle: Node3D, level: int) -> void:
	if not weapon_light:
		return
	if muzzle:
		weapon_light.position = muzzle.position
	# Brief, range-limited pulse; intensity scales gently with POWER tier.
	weapon_light_energy = [2.6, 3.6, 5.0][clampi(level - 1, 0, 2)]
	weapon_light.light_energy = weapon_light_energy
	weapon_light.visible = true

func _handle_weapon_light(delta: float) -> void:
	if weapon_light_energy <= 0.0:
		return
	weapon_light_energy = maxf(0.0, weapon_light_energy - WEAPON_LIGHT_DECAY_RATE * delta)
	if weapon_light:
		weapon_light.light_energy = weapon_light_energy
		if weapon_light_energy <= 0.0:
			weapon_light.visible = false

func on_target_hit_confirmed(damage_dealt: int) -> void:
	# Effective aggression charges POWER
	if power_level < 3:
		power_charge += float(damage_dealt)
		_check_power_tier_progression()
	_emit_power_state()

func _check_power_tier_progression() -> void:
	if power_level == 1 and power_charge >= charge_to_tier_2:
		power_level = 2
		power_charge = 0.0
		_on_power_upgraded()
	elif power_level == 2 and power_charge >= charge_to_tier_3:
		power_level = 3
		power_charge = 0.0
		_on_power_upgraded()

func _on_power_upgraded() -> void:
	_update_ship_appearance()
	_play_sfx(sound_power_up)
	if power_level == 2:
		_play_sam_bark(sound_more_power, true)
	elif power_level == 3:
		_play_sam_bark(sound_machine_gun, true)
	
	power_upgraded.emit(power_level)
	
	# Brief celebratory scale pulse on ship
	var tween = create_tween()
	scale = Vector3(1.3, 1.3, 1.3)
	tween.tween_property(self, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _update_ship_appearance() -> void:
	# POWER visual tier alterations on player ship model are deferred to future visual pass
	pass

func _emit_power_state() -> void:
	var max_ch = charge_to_tier_2 if power_level == 1 else (charge_to_tier_3 if power_level == 2 else 1.0)
	power_changed.emit(power_level, power_charge, max_ch)

func _handle_hit_feedback(delta: float) -> void:
	if hit_flash_timer > 0.0:
		hit_flash_timer -= delta
		if hit_flash_timer <= 0.0:
			if current_visual and current_visual.has_method("restore_normal_materials"):
				current_visual.restore_normal_materials()
	
	if invulnerability_timer > 0.0:
		invulnerability_timer -= delta
		# Visible flicker during invulnerability (unless currently performing a clean barrel roll)
		if visual_root and hit_flash_timer <= 0.0 and not is_barrel_rolling:
			visual_root.visible = (int(invulnerability_timer * 20.0) % 2 == 0)
	else:
		if visual_root:
			visual_root.visible = true

func take_damage(_amount: int = 1) -> void:
	if invulnerability_timer > 0.0 or is_barrel_rolling or is_lethal_disabled or is_intro_locked:
		return # Invulnerable / evading / lethal threshold reached / intro locked
	
	var prev_shield = is_shield_active
	var prev_hull = current_hull
	var prev_power = power_level
	
	# CUT 6K Discrete Damage Authority
	if is_shield_active:
		# Shield absorbs entire hit (no Hull damage)
		is_shield_active = false
		current_shield = 0
		shield_recharge_timer = 0.0 # Start 30s damage-free recharge
		_play_sfx(sound_shield_impact)
		if current_shield_visual:
			current_shield_visual.trigger_impact_sequence()
	else:
		# Shield DOWN: remove exactly 1 Hull point and reset recharge timer
		current_hull -= 1
		shield_recharge_timer = 0.0 # Hull damage resets recharge timer to 0 (requires clean 30s)
		_play_sfx(sound_hull_impact)
		if current_shield_visual:
			current_shield_visual.set_shield_active(false)
		
		# Hull takes visual event: HDR hit flash
		hit_flash_timer = 0.18
		if current_visual and current_visual.has_method("apply_material_override"):
			current_visual.apply_material_override(hit_mat)
		
		if current_hull <= 0:
			current_hull = 0
			is_lethal_disabled = true
			player_lethal_condition.emit()
	
	invulnerability_timer = 0.6
	
	# POWER PENALTY: Taking damage resets current charge and drops 1 tier if available
	if power_level > 1:
		power_level -= 1
		power_charge = 0.0
		_play_sfx(sound_power_down)
	else:
		power_charge = 0.0
	
	_emit_power_state()
	
	player_damaged.emit()
	_emit_survival_state()
	
	print("[DAMAGE_AUDIT] Hit taken. Shield: %s -> %s | Hull: %d -> %d | Power: T%d -> T%d | Lethal: %s" % [
		"ACTIVE" if prev_shield else "DOWN",
		"ACTIVE" if is_shield_active else "DOWN",
		prev_hull, current_hull,
		prev_power, power_level,
		"TRUE (SHIP IMMOBILIZED / 0 HULL)" if is_lethal_disabled else "FALSE (MOBILE)"
	])

func _on_hit_box_area_entered(area: Area3D) -> void:
	if invulnerability_timer > 0.0 or is_barrel_rolling or is_lethal_disabled or is_intro_locked:
		return
	if area is HostileBullet:
		take_damage(area.damage)
		area.queue_free()
	elif area is GreyboxTarget:
		# Physical collision with aggressive attack run enemy (guarded for fairness during rear ingress)
		if area.has_method("can_cause_collision_damage"):
			if area.can_cause_collision_damage():
				take_damage(1)
		else:
			take_damage(1)
