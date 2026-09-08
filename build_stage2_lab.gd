extends SceneTree

func _init():
	var root_node = Control.new()
	root_node.name = "Stage2NebulaLab"
	root_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_node.set_script(load("res://art_tests/stage2_nebula_lab.gd"))
	
	# WorldEnvironment for Forward+ HDR Bloom
	var env_node = WorldEnvironment.new()
	env_node.name = "WorldEnvironment"
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 1)
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_strength = 1.1
	env.glow_bloom = 0.25
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.0
	env_node.environment = env
	root_node.add_child(env_node)
	env_node.owner = root_node
	
	# Nebula Canvas ColorRect
	var neb_rect = ColorRect.new()
	neb_rect.name = "NebulaRect"
	neb_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	neb_rect.color = Color(0, 0, 0, 1)
	var mat = ShaderMaterial.new()
	mat.shader = load("res://art_tests/stage2_nebula.gdshader")
	neb_rect.material = mat
	root_node.add_child(neb_rect)
	neb_rect.owner = root_node
	
	# Readability Reference Layer
	var read_layer = Control.new()
	read_layer.name = "ReadabilityLayer"
	read_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	read_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_node.add_child(read_layer)
	read_layer.owner = root_node
	
	var cross_h = ColorRect.new()
	cross_h.name = "CrosshairH"
	cross_h.set_anchors_preset(Control.PRESET_CENTER)
	cross_h.offset_left = -30
	cross_h.offset_right = 30
	cross_h.offset_top = -1
	cross_h.offset_bottom = 1
	cross_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross_h.color = Color(1, 0.2, 0.2, 0.6)
	read_layer.add_child(cross_h)
	cross_h.owner = root_node
	
	var cross_v = ColorRect.new()
	cross_v.name = "CrosshairV"
	cross_v.set_anchors_preset(Control.PRESET_CENTER)
	cross_v.offset_left = -1
	cross_v.offset_right = 1
	cross_v.offset_top = -30
	cross_v.offset_bottom = 30
	cross_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross_v.color = Color(1, 0.2, 0.2, 0.6)
	read_layer.add_child(cross_v)
	cross_v.owner = root_node
	
	var ref_rect = ReferenceRect.new()
	ref_rect.name = "CombatCoreGuide"
	ref_rect.set_anchors_preset(Control.PRESET_CENTER)
	ref_rect.offset_left = -180
	ref_rect.offset_right = 180
	ref_rect.offset_top = -180
	ref_rect.offset_bottom = 180
	ref_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ref_rect.border_color = Color(0.2, 0.8, 1, 0.35)
	ref_rect.border_width = 1.5
	ref_rect.editor_only = false
	read_layer.add_child(ref_rect)
	ref_rect.owner = root_node
	
	var player_box = ColorRect.new()
	player_box.name = "PlayerShipRef"
	player_box.set_anchors_preset(Control.PRESET_CENTER)
	player_box.offset_left = -16
	player_box.offset_right = 16
	player_box.offset_top = 100
	player_box.offset_bottom = 132
	player_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_box.color = Color(0.3, 1, 0.4, 0.8)
	read_layer.add_child(player_box)
	player_box.owner = root_node
	
	# UI Panel
	var ui_margin = MarginContainer.new()
	ui_margin.name = "UI"
	ui_margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	ui_margin.custom_minimum_size = Vector2(420, 0)
	ui_margin.add_theme_constant_override("margin_left", 12)
	ui_margin.add_theme_constant_override("margin_top", 12)
	ui_margin.add_theme_constant_override("margin_right", 12)
	ui_margin.add_theme_constant_override("margin_bottom", 12)
	root_node.add_child(ui_margin)
	ui_margin.owner = root_node
	
	var panel = PanelContainer.new()
	panel.name = "Panel"
	ui_margin.add_child(panel)
	panel.owner = root_node
	
	var vbox = VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)
	vbox.owner = root_node
	
	var title = Label.new()
	title.name = "Title"
	title.text = "STAGE 2 NEBULA LAB"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	title.owner = root_node
	
	var debug_lbl = Label.new()
	debug_lbl.name = "DebugLabel"
	debug_lbl.text = "FPS: 60 | Time: 0.0s | State: RUNNING\nStruct: DEFAULT | Palette: VIOLET / CYAN"
	debug_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(debug_lbl)
	debug_lbl.owner = root_node
	
	var sep1 = HSeparator.new()
	vbox.add_child(sep1)
	sep1.owner = root_node
	
	var scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)
	scroll.owner = root_node
	
	var grid = GridContainer.new()
	grid.name = "Grid"
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	grid.owner = root_node
	
	# SECTION 1: COLOR AUTHORING CONTROLS
	var sec_col = Label.new()
	sec_col.text = "--- COLOR PALETTE ---"
	sec_col.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grid.add_child(sec_col)
	sec_col.owner = root_node
	var dummy_c1 = Label.new()
	grid.add_child(dummy_c1)
	dummy_c1.owner = root_node
	var dummy_c2 = Label.new()
	grid.add_child(dummy_c2)
	dummy_c2.owner = root_node
	
	# Dark / Base Matter Color
	var lbl_dark = Label.new()
	lbl_dark.text = "Base Matter:"
	grid.add_child(lbl_dark)
	lbl_dark.owner = root_node
	
	var pick_dark = ColorPickerButton.new()
	pick_dark.name = "PickerDark"
	pick_dark.color = Color("#03050b")
	pick_dark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(pick_dark)
	pick_dark.owner = root_node
	
	var val_dark = Label.new()
	val_dark.name = "ValDark"
	val_dark.text = "#03050B"
	val_dark.custom_minimum_size = Vector2(65, 0)
	grid.add_child(val_dark)
	val_dark.owner = root_node
	
	# Energy Color A
	var lbl_ea = Label.new()
	lbl_ea.text = "Energy A:"
	grid.add_child(lbl_ea)
	lbl_ea.owner = root_node
	
	var pick_ea = ColorPickerButton.new()
	pick_ea.name = "PickerEnergyA"
	pick_ea.color = Color("#731fbf")
	pick_ea.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(pick_ea)
	pick_ea.owner = root_node
	
	var val_ea = Label.new()
	val_ea.name = "ValEnergyA"
	val_ea.text = "#731FBF"
	val_ea.custom_minimum_size = Vector2(65, 0)
	grid.add_child(val_ea)
	val_ea.owner = root_node
	
	# Energy Color B
	var lbl_eb = Label.new()
	lbl_eb.text = "Energy B:"
	grid.add_child(lbl_eb)
	lbl_eb.owner = root_node
	
	var pick_eb = ColorPickerButton.new()
	pick_eb.name = "PickerEnergyB"
	pick_eb.color = Color("#26b3f2")
	pick_eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(pick_eb)
	pick_eb.owner = root_node
	
	var val_eb = Label.new()
	val_eb.name = "ValEnergyB"
	val_eb.text = "#26B3F2"
	val_eb.custom_minimum_size = Vector2(65, 0)
	grid.add_child(val_eb)
	val_eb.owner = root_node
	
	# Filament / Highlight Color
	var lbl_fil = Label.new()
	lbl_fil.text = "Filament Core:"
	grid.add_child(lbl_fil)
	lbl_fil.owner = root_node
	
	var pick_fil = ColorPickerButton.new()
	pick_fil.name = "PickerFilament"
	pick_fil.color = Color("#d8f2ff")
	pick_fil.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(pick_fil)
	pick_fil.owner = root_node
	
	var val_fil = Label.new()
	val_fil.name = "ValFilament"
	val_fil.text = "#D8F2FF"
	val_fil.custom_minimum_size = Vector2(65, 0)
	grid.add_child(val_fil)
	val_fil.owner = root_node
	
	# Energy Color Bias
	var lbl_bias = Label.new()
	lbl_bias.text = "Energy Bias (A↔B):"
	grid.add_child(lbl_bias)
	lbl_bias.owner = root_node
	
	var s_bias = HSlider.new()
	s_bias.name = "SliderBias"
	s_bias.min_value = -1.0
	s_bias.max_value = 1.0
	s_bias.step = 0.05
	s_bias.value = 0.0
	s_bias.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(s_bias)
	s_bias.owner = root_node
	
	var val_bias = Label.new()
	val_bias.name = "ValBias"
	val_bias.text = "0.00"
	val_bias.custom_minimum_size = Vector2(65, 0)
	grid.add_child(val_bias)
	val_bias.owner = root_node
	
	# SECTION 2: STRUCTURAL CONTROLS
	var sec_struct = Label.new()
	sec_struct.text = "--- STRUCTURE & DEPTH ---"
	sec_struct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grid.add_child(sec_struct)
	sec_struct.owner = root_node
	var dummy_s1 = Label.new()
	grid.add_child(dummy_s1)
	dummy_s1.owner = root_node
	var dummy_s2 = Label.new()
	grid.add_child(dummy_s2)
	dummy_s2.owner = root_node
	
	var slider_defs = [
		{"name": "Speed", "label": "Speed:", "min": 0.05, "max": 5.0, "step": 0.05, "val": 0.80, "fmt": "0.80"},
		{"name": "Density", "label": "Density:", "min": 0.2, "max": 3.0, "step": 0.05, "val": 1.00, "fmt": "1.00"},
		{"name": "Depth", "label": "Depth:", "min": 10.0, "max": 100.0, "step": 1.0, "val": 45.0, "fmt": "45.0"},
		{"name": "Slices", "label": "Slices:", "min": 4.0, "max": 24.0, "step": 1.0, "val": 14.0, "fmt": "14"},
		{"name": "Scale", "label": "Scale:", "min": 0.2, "max": 4.0, "step": 0.05, "val": 1.10, "fmt": "1.10"},
		{"name": "ScaleVar", "label": "Scale Var:", "min": 0.0, "max": 2.0, "step": 0.05, "val": 0.60, "fmt": "0.60"},
		{"name": "Drift", "label": "Drift:", "min": 0.0, "max": 2.0, "step": 0.05, "val": 0.40, "fmt": "0.40"},
		{"name": "Rotation", "label": "Rotation:", "min": 0.0, "max": 2.0, "step": 0.05, "val": 0.25, "fmt": "0.25"},
		{"name": "Opacity", "label": "Opacity:", "min": 0.05, "max": 1.5, "step": 0.05, "val": 0.75, "fmt": "0.75"},
		{"name": "Contrast", "label": "Contrast:", "min": 0.5, "max": 4.0, "step": 0.05, "val": 1.80, "fmt": "1.80"},
		{"name": "Emission", "label": "Emission:", "min": 0.0, "max": 4.0, "step": 0.05, "val": 1.50, "fmt": "1.50"},
		{"name": "DetailScale", "label": "Det Scale:", "min": 0.5, "max": 6.0, "step": 0.1, "val": 2.40, "fmt": "2.40"},
		{"name": "DetailStr", "label": "Det Str:", "min": 0.0, "max": 2.0, "step": 0.05, "val": 0.85, "fmt": "0.85"},
		{"name": "Deformation", "label": "Deform:", "min": 0.0, "max": 2.0, "step": 0.05, "val": 0.50, "fmt": "0.50"},
		{"name": "CalmRadius", "label": "Calm Rad:", "min": 0.0, "max": 1.0, "step": 0.02, "val": 0.32, "fmt": "0.32"},
		{"name": "CalmSoftness", "label": "Calm Sft:", "min": 0.05, "max": 1.0, "step": 0.02, "val": 0.45, "fmt": "0.45"},
		{"name": "Peripheral", "label": "Periph:", "min": 0.0, "max": 3.0, "step": 0.05, "val": 1.30, "fmt": "1.30"},
		{"name": "Master", "label": "Master:", "min": 0.0, "max": 2.0, "step": 0.05, "val": 1.00, "fmt": "1.00"}
	]
	
	for s in slider_defs:
		var lbl = Label.new()
		lbl.text = s.label
		grid.add_child(lbl)
		lbl.owner = root_node
		
		var slider = HSlider.new()
		slider.name = "Slider" + s.name
		slider.min_value = s.min
		slider.max_value = s.max
		slider.step = s.step
		slider.value = s.val
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(slider)
		slider.owner = root_node
		
		var val_lbl = Label.new()
		val_lbl.name = "Val" + s.name
		val_lbl.text = s.fmt
		val_lbl.custom_minimum_size = Vector2(65, 0)
		grid.add_child(val_lbl)
		val_lbl.owner = root_node
	
	var sep2 = HSeparator.new()
	vbox.add_child(sep2)
	sep2.owner = root_node
	
	# Structure Presets Row
	var lbl_p1 = Label.new()
	lbl_p1.text = "STRUCTURE PRESETS:"
	vbox.add_child(lbl_p1)
	lbl_p1.owner = root_node
	
	var hbox_pre_struct = HBoxContainer.new()
	hbox_pre_struct.name = "HBoxStructPresets"
	hbox_pre_struct.add_theme_constant_override("separation", 4)
	vbox.add_child(hbox_pre_struct)
	hbox_pre_struct.owner = root_node
	
	var s_defs = [
		{"name": "BtnPresetDef", "text": "DEFAULT (R)", "method": "apply_preset_default"},
		{"name": "BtnPresetSubtle", "text": "SUBTLE", "method": "apply_preset_subtle"},
		{"name": "BtnPresetDense", "text": "DENSE", "method": "apply_preset_dense"},
		{"name": "BtnPresetViolent", "text": "VIOLENT", "method": "apply_preset_violent"}
	]
	for p in s_defs:
		var btn = Button.new()
		btn.name = p.name
		btn.text = p.text
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(Callable(root_node, p.method))
		hbox_pre_struct.add_child(btn)
		btn.owner = root_node
	
	# Color Presets Row
	var lbl_p2 = Label.new()
	lbl_p2.text = "COLOR PALETTE PRESETS:"
	vbox.add_child(lbl_p2)
	lbl_p2.owner = root_node
	
	var hbox_pre_color = HBoxContainer.new()
	hbox_pre_color.name = "HBoxColorPresets"
	hbox_pre_color.add_theme_constant_override("separation", 4)
	vbox.add_child(hbox_pre_color)
	hbox_pre_color.owner = root_node
	
	var c_defs = [
		{"name": "BtnColVioletCyan", "text": "VIOLET/CYAN", "method": "apply_color_preset_violet_cyan"},
		{"name": "BtnColBlueMagenta", "text": "BLUE/MAGENTA", "method": "apply_color_preset_blue_magenta"},
		{"name": "BtnColRedViolet", "text": "RED/VIOLET", "method": "apply_color_preset_red_violet"},
		{"name": "BtnColIceBlue", "text": "ICE BLUE", "method": "apply_color_preset_ice_blue"},
		{"name": "BtnColMono", "text": "MONO", "method": "apply_color_preset_monochrome"}
	]
	for p in c_defs:
		var btn = Button.new()
		btn.name = p.name
		btn.text = p.text
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(Callable(root_node, p.method))
		hbox_pre_color.add_child(btn)
		btn.owner = root_node
	
	var sep3 = HSeparator.new()
	vbox.add_child(sep3)
	sep3.owner = root_node
	
	# SECTION 3: CURRENT PROFILE EXPORT SECTION
	var prof_sec = VBoxContainer.new()
	prof_sec.name = "ProfileSection"
	prof_sec.add_theme_constant_override("separation", 4)
	vbox.add_child(prof_sec)
	prof_sec.owner = root_node
	
	var lbl_prof = Label.new()
	lbl_prof.text = "CURRENT PROFILE EXPORT:"
	prof_sec.add_child(lbl_prof)
	lbl_prof.owner = root_node
	
	var text_edit = TextEdit.new()
	text_edit.name = "ProfileTextEdit"
	text_edit.custom_minimum_size = Vector2(0, 110)
	text_edit.editable = false
	text_edit.selecting_enabled = true
	prof_sec.add_child(text_edit)
	text_edit.owner = root_node
	
	var btn_copy = Button.new()
	btn_copy.name = "BtnCopyProfile"
	btn_copy.text = "COPY PROFILE"
	btn_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prof_sec.add_child(btn_copy)
	btn_copy.owner = root_node
	
	var sep4 = HSeparator.new()
	vbox.add_child(sep4)
	sep4.owner = root_node
	
	# Action Buttons
	var hbox_act = HBoxContainer.new()
	hbox_act.name = "HBoxActions"
	hbox_act.add_theme_constant_override("separation", 6)
	vbox.add_child(hbox_act)
	hbox_act.owner = root_node
	
	var btn_p = Button.new()
	btn_p.name = "BtnPause"
	btn_p.text = "PAUSE (Space)"
	btn_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_p.pressed.connect(Callable(root_node, "toggle_pause"))
	hbox_act.add_child(btn_p)
	btn_p.owner = root_node
	
	var btn_r = Button.new()
	btn_r.name = "BtnReadability"
	btn_r.text = "REF: ON (H)"
	btn_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_r.pressed.connect(Callable(root_node, "toggle_readability_reference"))
	hbox_act.add_child(btn_r)
	btn_r.owner = root_node
	
	var btn_rst = Button.new()
	btn_rst.name = "BtnReset"
	btn_rst.text = "RESET ALL (R)"
	btn_rst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_rst.pressed.connect(Callable(root_node, "apply_preset_default"))
	hbox_act.add_child(btn_rst)
	btn_rst.owner = root_node
	
	var packed = PackedScene.new()
	var res = packed.pack(root_node)
	if res == OK:
		ResourceSaver.save(packed, "res://art_tests/stage2_nebula_lab.tscn")
		print("SUCCESS: Saved res://art_tests/stage2_nebula_lab.tscn")
	else:
		print("FAIL: pack returned ", res)
	quit(0)