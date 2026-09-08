shader_type sky;

// ==============================================================================
// STAGE 3 PROCEDURAL PSYCHEDELIC SKY & VOLCANIC PLANET SHADER (PRODUCTION)
// Compositing Architecture:
// - Rendered natively in WorldEnvironment Sky background
// - 3-Band Translucent Psychedelic Energy Field + Dark Pockets
// - Volcanic Destination Planet Impostor integrated with zero quad/rectangle artifacts
// - Zero depth/spatial interference with 3D gameplay geometry (player, enemies, lasers)
// ==============================================================================

uniform bool field_enabled = true;
uniform float background_opacity : hint_range(0.0, 1.0) = 0.10;
uniform float pocket_strength : hint_range(0.0, 2.0) = 0.25;

uniform float large_scale : hint_range(0.2, 8.0) = 2.50;
uniform float medium_scale : hint_range(0.5, 12.0) = 5.80;

uniform float field_drift_speed : hint_range(0.0, 3.0) = 0.95;
uniform float deformation_speed : hint_range(0.0, 3.0) = 0.45;
uniform float deformation_amount : hint_range(0.0, 2.5) = 0.80;

uniform float depth_parallax : hint_range(0.0, 2.0) = 1.00;
uniform float curve_influence : hint_range(0.0, 1.0) = 0.80;

uniform float color_saturation : hint_range(0.0, 4.0) = 2.50;
uniform float field_brightness : hint_range(0.0, 4.0) = 2.50;
uniform float production_background_gain : hint_range(0.5, 5.0) = 1.00;
uniform float sparse_hdr_accent : hint_range(0.0, 3.0) = 1.15;
uniform float color_phase_speed : hint_range(0.0, 2.0) = 0.80;
uniform float layer_separation : hint_range(0.0, 2.0) = 0.85;

// Color Palette
uniform vec4 deep_base_color : source_color = vec4(0.035, 0.035, 0.039, 1.0);  // #09090a
uniform vec4 violet_color : source_color = vec4(0.655, 0.051, 0.780, 1.0);     // #a70dc7
uniform vec4 magenta_color : source_color = vec4(0.851, 0.082, 0.549, 1.0);    // #d9158c
uniform vec4 blue_color : source_color = vec4(0.078, 0.220, 0.878, 1.0);       // #1438e0
uniform vec4 cyan_accent : source_color = vec4(0.525, 0.196, 0.094, 1.0);      // #863218

uniform float u_time = 0.0;
uniform vec2 curve_offset = vec2(0.0, 0.0);

// --- Volcanic Planet Destination Anchor ---
uniform sampler2D planet_texture : source_color, filter_linear_mipmap;
uniform vec2 planet_center_uv = vec2(0.243, -0.154);
uniform float planet_radius_uv = 0.345;
uniform vec3 light_direction = vec3(-0.75, 0.45, 0.55);

uniform vec4 atmo_rim_color : source_color = vec4(0.2, 0.7, 1.4, 1.0);
uniform vec4 lava_glow_color : source_color = vec4(2.5, 0.9, 0.1, 1.0);
uniform vec4 halo_color : source_color = vec4(0.1, 0.35, 0.8, 0.4);
uniform float rim_power : hint_range(0.5, 6.0) = 2.5;
uniform float rim_intensity : hint_range(0.0, 4.0) = 2.2;
uniform float planet_glow_intensity : hint_range(0.0, 4.0) = 1.4;
uniform float halo_intensity : hint_range(0.0, 4.0) = 1.2;
uniform float halo_radius : hint_range(1.0, 1.8) = 1.28;
uniform float halo_softness : hint_range(0.01, 1.0) = 0.4;
uniform float night_ambient : hint_range(0.0, 0.5) = 0.08;
uniform float planet_opacity : hint_range(0.0, 1.0) = 1.0;
uniform float edge_fade : hint_range(0.0, 0.2) = 0.02;

uniform float planet_breath_amount : hint_range(0.0, 0.30) = 0.12;
uniform float planet_breath_speed : hint_range(0.05, 1.0) = 0.25;
uniform float lava_emission_base : hint_range(0.0, 4.0) = 1.4;
uniform float lava_pulse_amount : hint_range(0.0, 0.50) = 0.25;
uniform float lava_pulse_speed : hint_range(0.05, 2.0) = 0.55;
uniform float lava_selectivity : hint_range(0.5, 3.0) = 1.6;

// Smooth 2D rotation helper
vec2 rot2d(vec2 p, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

// Multi-octave smooth harmonic potential for large-scale color masses
float smooth_flow_mass(vec2 p, float t, float def_amt, float def_spd) {
	vec2 w1 = vec2(
		sin(p.y * 1.3 + t * def_spd * 0.7),
		cos(p.x * 1.1 - t * def_spd * 0.6)
	) * def_amt * 0.5;
	
	vec2 q = p + w1;
	
	float f = sin(q.x * 0.85 + t * 0.2) * cos(q.y * 0.75 - t * 0.15);
	vec2 q2 = rot2d(q * 1.6, 0.785) + vec2(t * 0.1, -t * 0.12);
	f += sin(q2.x * 0.9 + cos(q2.y * 0.7)) * 0.5;
	
	vec2 q3 = rot2d(q * 2.8, -0.523) + vec2(-t * 0.15, t * 0.18);
	f += sin(q3.x * 1.1 + q3.y * 0.9) * 0.25;
	
	return f * 0.57;
}

// Volcanic Planet Impostor Evaluation
vec4 evaluate_planet(vec2 uv) {
	if (planet_radius_uv <= 0.0001 || planet_opacity <= 0.001) {
		return vec4(0.0);
	}
	
	const float DISC_SCALE = 0.55;
	vec2 p = (uv - planet_center_uv) / planet_radius_uv;
	float r = length(p) / DISC_SCALE;
	
	float breath_mod = 1.0 + sin(u_time * planet_breath_speed * 6.28318) * planet_breath_amount;
	float effective_halo_intensity = halo_intensity * breath_mod;
	float effective_glow_intensity = planet_glow_intensity * (1.0 + sin(u_time * planet_breath_speed * 6.28318) * (planet_breath_amount * 0.5));
	
	if (r > 1.0) {
		// Outer atmosphere halo / corona
		float max_halo = halo_radius;
		if (r > max_halo) {
			return vec4(0.0);
		}
		float halo_factor = smoothstep(max_halo, 1.0, r);
		halo_factor = pow(halo_factor, 1.0 / max(halo_softness, 0.01));
		vec3 halo_rgb = halo_color.rgb * halo_factor * effective_halo_intensity * rim_intensity;
		float halo_a = halo_factor * halo_color.a * effective_halo_intensity * planet_opacity;
		return vec4(halo_rgb, clamp(halo_a, 0.0, 1.0));
	} else {
		// Spherical surface
		vec2 disc_p = p / DISC_SCALE;
		float z = sqrt(max(0.0, 1.0 - r * r));
		vec3 norm = normalize(vec3(disc_p.x, -disc_p.y, z));
		vec3 l_dir = normalize(light_direction);
		
		vec2 tex_uv = disc_p * 0.5 + vec2(0.5);
		vec4 tex_color = texture(planet_texture, tex_uv);
		
		// Lava mask extraction
		float warm_diff = clamp(tex_color.r * 1.5 - tex_color.b * 1.25, 0.0, 1.0);
		float lava_intensity_raw = pow(warm_diff * tex_color.r, lava_selectivity);
		float lava_mask = clamp(lava_intensity_raw, 0.0, 1.0) * tex_color.a;
		
		float disc_edge = smoothstep(1.0, 1.0 - max(0.005, edge_fade), r);
		float final_alpha = disc_edge * tex_color.a * planet_opacity;
		
		float NdotL = dot(norm, l_dir);
		float day_factor = smoothstep(-0.2, 0.3, NdotL);
		float illumination = mix(night_ambient, 1.0, day_factor);
		
		float fresnel = pow(1.0 - norm.z, rim_power);
		vec3 atmo_rim = atmo_rim_color.rgb * fresnel * rim_intensity * (0.3 + 0.7 * day_factor);
		
		float lava_osc1 = sin(u_time * lava_pulse_speed * 6.28318 + 1.8);
		float lava_osc2 = sin(u_time * lava_pulse_speed * 13.1947 + disc_p.x * 2.5) * 0.25;
		float lava_pulse = 1.0 + (lava_osc1 + lava_osc2) * lava_pulse_amount;
		
		float total_lava_boost = lava_emission_base * effective_glow_intensity * lava_pulse;
		vec3 lava_emission = lava_glow_color.rgb * lava_mask * total_lava_boost;
		
		vec3 surface_rgb = tex_color.rgb * illumination + lava_emission + atmo_rim;
		return vec4(surface_rgb, final_alpha);
	}
}

void sky() {
	if (!field_enabled || background_opacity <= 0.001) {
		vec2 dir_proj = vec2(
			atan(EYEDIR.x, -EYEDIR.z),
			asin(clamp(EYEDIR.y, -0.999, 0.999))
		);
		vec4 planet_col = evaluate_planet(dir_proj);
		COLOR = mix(deep_base_color.rgb * 0.4, planet_col.rgb, planet_col.a);
	} else {
		// EYEDIR points outward from camera. Singularity-free projection toward -Z (forward flight)
		vec2 dir_proj = vec2(
			atan(EYEDIR.x, -EYEDIR.z),
			asin(clamp(EYEDIR.y, -0.999, 0.999))
		);
		
		float t = u_time;
		vec2 c_offset = curve_offset * curve_influence * 0.08;
		
		// --- 1. FAR DEPTH BAND (Enormous slow color veils) ---
		vec2 p_far = dir_proj * (large_scale * 0.6) + c_offset * 0.3;
		p_far += vec2(t * field_drift_speed * 0.05, t * field_drift_speed * 0.03);
		float m_far = smooth_flow_mass(p_far, t, deformation_amount * 0.6, deformation_speed * 0.4);
		float val_far = m_far * 0.5 + 0.5;
		
		// --- 2. MID-FAR DEPTH BAND (Medium masses & folding currents) ---
		vec2 p_midfar = dir_proj * medium_scale + c_offset * 0.6;
		p_midfar += vec2(-t * field_drift_speed * 0.12 * depth_parallax, t * field_drift_speed * 0.09 * depth_parallax);
		p_midfar += vec2(cos(p_far.y * 2.0), sin(p_far.x * 2.0)) * (deformation_amount * 0.35);
		float m_midfar = smooth_flow_mass(p_midfar, t * 1.2, deformation_amount * 0.8, deformation_speed * 0.7);
		float val_midfar = m_midfar * 0.5 + 0.5;
		
		// --- 3. MID DEPTH BAND (Translucent filaments & subtle localized veils) ---
		vec2 p_mid = dir_proj * (medium_scale * 2.2) + c_offset;
		p_mid += vec2(t * field_drift_speed * 0.22 * depth_parallax, -t * field_drift_speed * 0.16 * depth_parallax);
		float m_mid = smooth_flow_mass(p_mid, t * 1.5, deformation_amount * 1.0, deformation_speed * 1.0);
		float val_mid = m_mid * 0.5 + 0.5;
		
		// --- 4. DARK / TRANSPARENT POCKETS CALCULATION ---
		vec2 p_pocket = rot2d(dir_proj * (large_scale * 0.85) + c_offset * 0.4, 0.45);
		p_pocket += vec2(t * field_drift_speed * 0.04, -t * field_drift_speed * 0.06);
		float pocket_noise = sin(p_pocket.x * 1.2 + 0.5) * cos(p_pocket.y * 1.0 - 0.3)
		                   + sin(p_pocket.y * 2.1 - p_pocket.x * 1.4) * 0.45;
		
		float pocket_threshold = mix(0.1, 0.7, clamp(pocket_strength * 0.65, 0.0, 1.0));
		float pocket_factor = smoothstep(-0.8 + pocket_threshold, 0.6 + pocket_threshold, pocket_noise);
		
		// --- 5. COLOR COMPOSITION & PSYCHEDELIC MAPPING ---
		float color_phase = sin(t * color_phase_speed + val_far * 2.0) * 0.5 + 0.5;
		
		vec3 col_layer1 = mix(deep_base_color.rgb, blue_color.rgb, smoothstep(0.15, 0.65, val_far));
		col_layer1 = mix(col_layer1, violet_color.rgb, smoothstep(0.40, 0.85, val_far));
		
		vec3 col_layer2 = mix(violet_color.rgb, magenta_color.rgb, smoothstep(0.30, 0.80, val_midfar));
		if (color_phase > 0.5) {
			col_layer2 = mix(col_layer2, blue_color.rgb * 1.1, (color_phase - 0.5) * 0.5 * smoothstep(0.4, 0.9, val_midfar));
		}
		
		vec3 field_col = mix(col_layer1, col_layer2, smoothstep(0.25, 0.75, val_midfar) * layer_separation);
		
		float mid_accent_gate = smoothstep(0.65, 0.95, val_mid);
		field_col = mix(field_col, magenta_color.rgb * 1.2, mid_accent_gate * 0.45);
		
		float cyan_gate = smoothstep(0.82, 0.98, val_mid * val_midfar);
		vec3 hdr_burst = cyan_accent.rgb * (sparse_hdr_accent * 2.5);
		field_col += hdr_burst * cyan_gate;
		
		float luma = dot(field_col, vec3(0.2126, 0.7152, 0.0722));
		field_col = mix(vec3(luma), field_col, color_saturation) * field_brightness;
		
		float effective_alpha = clamp(background_opacity * pocket_factor, 0.0, 1.0);
		vec3 deep_space = deep_base_color.rgb * 0.3;
		vec3 field_composite = mix(deep_space, field_col, effective_alpha) * production_background_gain;
		
		// Composite Destination Planet over deep background
		vec4 planet_col = evaluate_planet(dir_proj);
		vec3 final_color = mix(field_composite, planet_col.rgb, planet_col.a);
		
		COLOR = final_color;
	}
}
