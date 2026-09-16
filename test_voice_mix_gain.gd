extends SceneTree

func _init() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var voice_bus = AudioServer.get_bus_index(&"Voice")
	assert(voice_bus >= 0, "Voice bus missing")
	assert(is_equal_approx(AudioServer.get_bus_volume_db(voice_bus), 5.0))
	assert(AudioServer.get_bus_send(voice_bus) == &"Master")
	assert(AudioServer.get_bus_effect_count(voice_bus) == 0)
	assert(is_zero_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Master"))))
	var arena = load("res://src/greybox_arena.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	assert(arena.audio_player.bus == &"Voice")
	assert(is_equal_approx(arena.audio_player.volume_db, -2.0))
	var player = arena.get_node("PlayerShip")
	assert(player.sam_audio_player.bus == &"Voice")
	assert(is_zero_approx(player.sam_audio_player.volume_db))
	assert(player.sfx_audio_player.bus == &"Master")
	assert(player.weapon_audio_player.bus == &"Master")
	assert(is_equal_approx(player.sfx_audio_player.volume_db, -1.0))
	assert(is_equal_approx(player.weapon_audio_player.volume_db, -2.0))
	assert(is_equal_approx(arena.music_player.volume_db, -4.0))
	arena.queue_free()
	await process_frame
	var fortress = load("res://src/fortress_stage.tscn").instantiate()
	root.add_child(fortress)
	await process_frame
	fortress._on_fortress_intro_stinger_timeout()
	assert(fortress.rayfan_sfx_player.bus == &"Voice")
	assert(fortress.rayfan_sfx_player.stream == fortress.sound_partys_over)
	fortress._show_stabilizer_warning()
	assert(fortress.rayfan_sfx_player.bus == &"Voice")
	assert(fortress.rayfan_sfx_player.stream == fortress.sound_warning3x)
	assert(is_zero_approx(fortress.rayfan_sfx_player.volume_db))
	assert(fortress.music_player.bus == &"Master")
	fortress._set_rayfan_mode(fortress.RayFanMode.RETINA_PROTECTION)
	assert(fortress.rayfan_sfx_player.bus == &"Master")
	assert(fortress.rayfan_sfx_player.stream == fortress.sound_rayfan_visor_on)
	fortress._show_stabilizer_warning()
	fortress._set_rayfan_mode(fortress.RayFanMode.OFF)
	assert(fortress.rayfan_sfx_player.bus == &"Master")
	assert(fortress.rayfan_sfx_player.stream == fortress.sound_rayfan_view_change)
	fortress._show_stabilizer_warning()
	fortress.final_phase = fortress.FortressFinalPhase.FORTRESS_KABOOM
	fortress.final_phase_elapsed = 0.0
	fortress._kaboom_fired = false
	fortress._process_final_sequence(0.001)
	assert(fortress.rayfan_sfx_player.bus == &"Master")
	assert(fortress.rayfan_sfx_player.stream == fortress.sound_final_explosion)
	fortress.queue_free()
	await process_frame
	print("VOICE_MIX_GAIN_PASS: +5 dB bus; narrative/player/Fortress voices routed; other players unchanged")
	quit(0)
