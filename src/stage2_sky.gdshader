shader_type sky;

// ==============================================================================
// STAGE 2 PROCEDURAL NEBULA & VOLCANIC PLANET SKY SHADER (PRODUCTION)
// Compositing Architecture:
// - Rendered natively in WorldEnvironment Sky background
// - Deep background space + Far Nebula -> Volcanic Planet Impostor -> Near Nebula
// - Hero Moment 1 (Stage 1 -> Stage 2) Transient Hyperspace Streak Injection:
//   Angular radial streaks + cyan/white energy surge + smooth emergence
// - ZERO depth/spatial interference with 3D gameplay geometry (player, enemies, lasers)
// - Legacy MultiMesh physical stars and Forward+ HDR strictly preserved
// ==============================================================================

// --- Nebula Slicing & Evolution Controls ---
uniform float u_time = 0.0;
uniform float forward_speed : hint_range(0.05, 5.0) = 1.15;
uniform float cloud_density : hint_range(0.2, 3.0) = 1.10;
uniform float depth_range : hint_range(10.0, 100.0) = 46.0;
uniform int layer_slices : hint_range(4, 24) = 13;

uniform float cloud_scale : hint_range(0.2, 4.0) = 1.60;
uniform float scale_variation : hint_range(0.0, 2.0) = 0.80;
uniform float lateral_drift : hint_range(0.0, 2.0) = 0.60;
uniform float rotation_speed : hint_range(0.0, 2.0) = 0.60;

uniform float cloud_opacity : hint_range(0.05, 1.5) = 0.30;
uniform float cloud_contrast : hint_range(0.5, 4.0) = 1.15;
uniform float cloud_emission : hint_range(0.0, 4.0) = 2.50;
uniform float detail_scale : hint_range(0.5, 6.0) = 2.20;
uniform float detail_strength : hint_range(0.0, 2.0) = 0.75;
uniform float deformation : hint_range(0.0, 2.0) = 0.75;

uniform float center_calm_radius : hint_range(0.0, 1.0) = 0.48;
uniform float center_calm_softness : hint_range(0.05, 1.0) = 0.49;
uniform float center_calm_attenuation : hint_range(0.0, 1.0) = 0.15;
uniform float peripheral_intensity : hint_range(0.0, 3.0) = 1.45;
uniform float master_intensity : hint_range(0.0, 2.0) = 1.10;

// Palette
uniform vec4 base_dark_color : source_color = vec4(0.027451, 0.007843, 0.090196, 1.0); // #070217
uniform vec4 energy_color_a : source_color = vec4(0.45098, 0.121569, 0.74902, 1.0);    // #731FBF
uniform vec4 energy_color_b : source_color = vec4(0.062745, 0.356863, 0.635294, 1.0);  // #105BA2
uniform vec4 filament_color : source_color = vec4(0.031373, 0.031373, 0.4, 1.0);       // #080866
uniform float energy_color_bias : hint_range(-1.0, 1.0) = 0.25;

// --- Planet Impostor Controls ---
uniform sampler2D planet_texture : source_color, filter_linear_mipmap;
uniform vec2 planet_center_uv = vec2(0.243, -0.154); // Centered aspect-normalized UV coordinate
uniform float planet_radius_uv = 0.345;              // Radius in UV units (corresponding to scale 1.15)
uniform float planet_depth_split : hint_range(0.0, 1.0) = 0.75; // Depth where planet sits in nebula
uniform float foreground_occlusion : hint_range(0.0, 1.5) = 0.90; // Near nebula opacity multiplier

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

// Geological Life & Emissive Animation
uniform float planet_breath_amount : hint_range(0.0, 0.30) = 0.12;
uniform float planet_breath_speed : hint_range(0.05, 1.0) = 0.25;
uniform float lava_emission_base : hint_range(0.0, 4.0) = 1.4;
uniform float lava_pulse_amount : hint_range(0.0, 0.50) = 0.25;
uniform float lava_pulse_speed : hint_range(0.05, 2.0) = 0.55;
uniform float lava_selectivity : hint_range(0.5, 3.0) = 1.6;

// --- Hero Moment 1 Transition Controls ---
uniform float transition_mix : hint_range(0.0, 1.0) = 1.0;      // 0.0 = Emergence start, 1.0 = Full Stage 2
uniform float transition_streak : hint_range(0.0, 1.0) = 0.0;   // Hyperspace streak energy & stretch intensity
uniform float transition_flare : hint_range(0.0, 1.0) = 0.0;    // Radial flare glow compression

// Noise & Hash Helpers (Dave Hoskins hash, CC0)
vec4 hash42(vec2 p) {
	vec4 p4 = fract(vec4(p.xyxy) * vec4(443.897, 441.423, 437.195, 444.129));
	p4 += dot(p4, p4.wzxy + 19.19);
	return fract((p4.xxyz + p4.yzzw) * p4.zywx);
}

vec2 rotate2d(vec2 p, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2d(vec2 p) {
	float val = 0.0;
	float amp = 0.55;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		val += amp * smooth_noise(p);
		p = rot * p * 2.02;
		amp *= 0.48;
	}
	return val;
}

// Evaluate single volumetric nebula slice
void evaluate_nebula_slice(
	int slice_index,
	int total_slices,
	float travel_offset,
	vec2 uv,
	float center_factor,
	float is_near_pass,
	inout vec3 accum_color,
	inout float accum_alpha
) {
	float slice_fraction = float(slice_index) / float(total_slices);
	float z = fract(slice_fraction - travel_offset); // 1.0 (far) -> 0.0 (near)
	
	float cycle_id = floor(slice_fraction - travel_offset);
	vec4 slice_rnd = hash42(vec2(float(slice_index) * 17.13, cycle_id * 31.41));
	
	vec2 drift_offset = (slice_rnd.xy - 0.5) * lateral_drift * 3.5;
	float persp_scale = mix(3.8, 0.45, z);
	
	float rot_angle = (slice_rnd.z * 6.28) + (u_time * rotation_speed * (slice_rnd.w - 0.5));
	vec2 sample_pos = rotate2d(uv * persp_scale + drift_offset, rot_angle);
	
	if (deformation > 0.001) {
		vec2 warp = vec2(
			smooth_noise(sample_pos * 1.2 + u_time * 0.1),
			smooth_noise(sample_pos * 1.2 + vec2(5.2, 1.3) - u_time * 0.1)
		) - 0.5;
		sample_pos += warp * deformation * 0.8;
	}
	
	float base_n = fbm2d(sample_pos * cloud_scale * (1.0 + (slice_rnd.x - 0.5) * scale_variation));
	float detail_n = smooth_noise(sample_pos * detail_scale * 3.0);
	float cloud_shape = mix(base_n, base_n * (0.6 + 0.8 * detail_n), detail_strength);
	
	float density_threshold = 0.38 / max(cloud_density, 0.01);
	float density_val = smoothstep(density_threshold, density_threshold + 0.45, cloud_shape);
	density_val = pow(density_val, cloud_contrast);
	
	float depth_fade = smoothstep(0.01, 0.16, z) * smoothstep(1.0, 0.82, z);
	float effective_opacity = cloud_opacity;
	if (is_near_pass > 0.5) {
		effective_opacity *= foreground_occlusion;
	}
	
	float slice_alpha = density_val * effective_opacity * depth_fade * center_factor;
	if (slice_alpha > 0.002) {
		float raw_blend = smoothstep(0.2, 0.8, cloud_shape + (slice_rnd.y - 0.5) * 0.3);
		float energy_blend = clamp(raw_blend + energy_color_bias * 0.5, 0.0, 1.0);
		vec3 slice_energy = mix(energy_color_a.rgb, energy_color_b.rgb, energy_blend);
		
		float filament = pow(smoothstep(0.55, 0.95, cloud_shape), 2.0) * cloud_emission;
		vec3 slice_col = mix(slice_energy, filament_color.rgb, filament * 0.5) + (filament_color.rgb * filament * 0.8);
		
		accum_color += slice_col * slice_alpha * (1.0 - accum_alpha);
		accum_alpha += slice_alpha * (1.0 - accum_alpha);
	}
}

// Evaluate Volcanic Planet Impostor
vec4 evaluate_planet(vec2 uv) {
	if (planet_radius_uv <= 0.0001) {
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

// Hero Moment Transition: Angular Star Hyperspace Streak Injection
vec3 evaluate_transition_streaks(vec2 uv) {
	if (transition_streak <= 0.001) {
		return vec3(0.0);
	}
	
	float r = length(uv);
	float angle = atan(uv.y, uv.x) / 6.28318 + 0.5; // [0, 1]
	
	// 48 Angular Slices around center
	float num_slices = 48.0;
	float slice_idx = floor(angle * num_slices);
	float slice_fract = fract(angle * num_slices);
	
	vec4 h = hash42(vec2(slice_idx * 13.37, 71.19));
	
	// Lateral offset inside slice
	float streak_offset = (h.x - 0.5) * 0.5;
	float streak_dist = abs(slice_fract - 0.5 + streak_offset);
	
	// Radial streak bounds and travel
	float streak_speed = 3.5 + h.y * 5.0;
	float streak_pos = fract(h.z - u_time * 0.4 * streak_speed);
	
	// Length stretched by transition_streak parameter
	float len = mix(0.12, 0.75, transition_streak);
	float radial_mask = smoothstep(streak_pos - len, streak_pos, r) * smoothstep(streak_pos + 0.05, streak_pos, r);
	
	// Width sharpness
	float width_mask = smoothstep(0.18, 0.01, streak_dist);
	
	// Energy Color Gradient: Electric Blue/Cyan -> White Core
	vec3 streak_col = mix(vec3(0.2, 0.75, 1.8), vec3(1.2, 1.3, 1.5), smoothstep(streak_pos - len * 0.4, streak_pos, r));
	
	vec3 result = streak_col * radial_mask * width_mask * transition_streak * 2.8;
	
	// Central compression flare
	if (transition_flare > 0.001) {
		float flare_kernel = pow(max(0.0, 1.0 - r * 1.8), 2.5);
		vec3 flare_col = vec3(0.4, 1.2, 2.8) * flare_kernel * transition_flare * 2.2;
		result += flare_col;
	}
	
	return result;
}

void sky() {
	// 1. Aspect-corrected centered UV coordinates [-1, 1] from Camera ray / SCREEN_UV
	vec2 uv = (SCREEN_UV - 0.5) * 2.0;
	if (abs(EYEDIR.z) > 0.0001) {
		uv = vec2(EYEDIR.x, -EYEDIR.y) / abs(EYEDIR.z);
	}
	
	// Readability calm mask in center reticle area
	float dist_from_center = length(uv);
	float calm_mask = smoothstep(center_calm_radius, center_calm_radius + center_calm_softness, dist_from_center);
	float center_factor = mix(center_calm_attenuation, 1.0, calm_mask);
	float peripheral_factor = 1.0 + peripheral_intensity * smoothstep(center_calm_radius, 1.5, dist_from_center);
	
	// 2. Far Nebula Pass (Back-to-Front: Slices behind planet depth split)
	vec3 far_color = base_dark_color.rgb;
	float far_alpha = 0.0;
	float travel_offset = u_time * 0.25 * forward_speed;
	int slices = layer_slices;
	
	for (int i = slices - 1; i >= 0; i--) {
		float slice_fraction = float(i) / float(slices);
		float z = fract(slice_fraction - travel_offset);
		if (z >= planet_depth_split) {
			evaluate_nebula_slice(i, slices, travel_offset, uv, center_factor, 0.0, far_color, far_alpha);
			if (far_alpha >= 0.96) break;
		}
	}
	
	// 3. Planet Impostor Pass (Scaled by transition_mix emergence)
	vec4 planet_col = evaluate_planet(uv);
	planet_col.a *= smoothstep(0.2, 0.8, transition_mix);
	
	vec3 composite_color = mix(far_color, planet_col.rgb, planet_col.a);
	
	// 4. Near Nebula Pass (Slices in front of planet depth split)
	vec3 near_color = vec3(0.0);
	float near_alpha = 0.0;
	
	for (int i = slices - 1; i >= 0; i--) {
		float slice_fraction = float(i) / float(slices);
		float z = fract(slice_fraction - travel_offset);
		if (z < planet_depth_split) {
			evaluate_nebula_slice(i, slices, travel_offset, uv, center_factor, 1.0, near_color, near_alpha);
			if (near_alpha >= 0.96) break;
		}
	}
	
	// Blend Near Nebula over Planet + Far Nebula
	composite_color = mix(composite_color, near_color, near_alpha);
	composite_color *= peripheral_factor * master_intensity;
	
	// Apply Transition Emergence: Start from deep space dark base and emerge into full nebula
	composite_color = mix(base_dark_color.rgb, composite_color, transition_mix);
	
	// 5. Inject Hero Moment Hyperspace Streaks and Flare
	vec3 streaks = evaluate_transition_streaks(uv);
	composite_color += streaks;
	
	// Final HDR Sky output
	COLOR = max(vec3(0.0), composite_color);
}