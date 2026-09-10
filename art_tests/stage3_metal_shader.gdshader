shader_type canvas_item;

// ==============================================================================
//  STAGE 3 METAL SHADER — VORTEX APPROACH (RESCUE I)
//  - Fully procedural swirling hyperspace vortex tunnel with structural alpha
//  - Analytical volcanic destination planet evaluated cleanly BEHIND the vortex
//  - Occlusion & spatial attenuation of destination planet inside vortex aperture
//  - Energy-based lens refraction / distortion mask
//  - Seamless polar coordinates: zero horizontal center seams or noise grid blocks
//  - Constant forward warm orange/yellow speed streaks
// ==============================================================================

// Vortex Kinematics & Composition
uniform float u_time = 0.0;
uniform float speed : hint_range(0.0, 3.0) = 0.6;
uniform float swirl : hint_range(0.0, 8.0) = 2.6;
uniform float ring_radius : hint_range(0.1, 1.2) = 0.62;
uniform float ring_intensity : hint_range(0.0, 5.0) = 2.4;

// Structural Opacity Multipliers
uniform float vortex_opacity : hint_range(0.0, 2.0) = 1.0;
uniform float body_opacity : hint_range(0.0, 2.0) = 0.85;
uniform float ring_opacity : hint_range(0.0, 2.0) = 1.0;
uniform float spark_opacity : hint_range(0.0, 2.0) = 1.0;

// Colors
uniform vec4 purple_col : source_color = vec4(0.42, 0.16, 0.85, 1.0);
uniform vec4 cyan_col   : source_color = vec4(0.15, 0.85, 1.00, 1.0);
uniform vec4 orange_col : source_color = vec4(1.00, 0.55, 0.15, 1.0);

// Refraction / Lens Distortion
uniform float lens_distortion_strength : hint_range(0.0, 0.35) = 0.05;

// Planet Occlusion & Aperture Controls
uniform float planet_inside_brightness : hint_range(0.0, 1.0) = 0.45;
uniform float planet_inside_opacity : hint_range(0.0, 1.0) = 0.65;
uniform float vortex_over_planet : hint_range(0.0, 1.5) = 0.85;
uniform float aperture_feather : hint_range(0.01, 0.5) = 0.15;

// Volcanic Destination Planet Behind Vortex
uniform bool planet_enabled = true;
uniform sampler2D planet_texture : source_color, filter_linear_mipmap;
uniform vec2 planet_center_uv = vec2(0.432, -0.123); // Stage 2 W4 handoff baseline
uniform float planet_radius_uv = 0.355;             // Stage 2 W4 handoff baseline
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
uniform float planet_lava_emissive_factor : hint_range(0.0, 1.0) = 1.0;
uniform float planet_lava_albedo_heat_factor : hint_range(0.0, 1.0) = 1.0;
uniform float planet_atmosphere_emissive_factor : hint_range(0.0, 1.0) = 1.0;

// HERO MOMENT 2 CUT: growing radial reveal aperture for the Stage 2 -> Stage 3
// warp formation transition. When disabled (normal Stage 3 gameplay), output
// alpha is always 1.0 -- zero behavior change from before this cut.
uniform bool transition_aperture_enabled = false;
uniform float transition_aperture_radius : hint_range(0.0, 2.0) = 0.0;
uniform float transition_aperture_feather : hint_range(0.01, 1.0) = 0.25;

// Noise & FBM Utilities
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
			   u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// Seamless cylindrical noise using 3D coordinates (cos(a), sin(a), z)
float noise3d(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec2 u = f.xy * f.xy * (3.0 - 2.0 * f.xy);
	float uz = f.z * f.z * (3.0 - 2.0 * f.z);
	
	float n000 = hash(i.xy + vec2(i.z * 17.0, i.z * 31.0));
	float n100 = hash(i.xy + vec2(1.0, 0.0) + vec2(i.z * 17.0, i.z * 31.0));
	float n010 = hash(i.xy + vec2(0.0, 1.0) + vec2(i.z * 17.0, i.z * 31.0));
	float n110 = hash(i.xy + vec2(1.0, 1.0) + vec2(i.z * 17.0, i.z * 31.0));
	
	float n001 = hash(i.xy + vec2((i.z + 1.0) * 17.0, (i.z + 1.0) * 31.0));
	float n101 = hash(i.xy + vec2(1.0, 0.0) + vec2((i.z + 1.0) * 17.0, (i.z + 1.0) * 31.0));
	float n011 = hash(i.xy + vec2(0.0, 1.0) + vec2((i.z + 1.0) * 17.0, (i.z + 1.0) * 31.0));
	float n111 = hash(i.xy + vec2(1.0, 1.0) + vec2((i.z + 1.0) * 17.0, (i.z + 1.0) * 31.0));
	
	float xy0 = mix(mix(n000, n100, u.x), mix(n010, n110, u.x), u.y);
	float xy1 = mix(mix(n001, n101, u.x), mix(n011, n111, u.x), u.y);
	return mix(xy0, xy1, uz);
}

float fbm_cylinder(float angle, float z, float freq_angle, float freq_z) {
	vec3 p = vec3(cos(angle) * freq_angle, sin(angle) * freq_angle, z * freq_z);
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * noise3d(p);
		p = p * 2.02 + vec3(1.3, 2.7, 5.1);
		a *= 0.5;
	}
	return v;
}

// Volcanic Planet Impostor Evaluation (Analytical sphere + halo, zero quad boundaries)
vec4 evaluate_planet(vec2 uv, float time_val) {
	if (!planet_enabled || planet_radius_uv <= 0.0001 || planet_opacity <= 0.001) {
		return vec4(0.0);
	}
	
	const float DISC_SCALE = 0.55;
	vec2 p = (uv - planet_center_uv) / planet_radius_uv;
	float r = length(p) / DISC_SCALE;
	
	float breath_mod = 1.0 + sin(time_val * planet_breath_speed * 6.28318) * planet_breath_amount;
	float effective_halo_intensity = halo_intensity * breath_mod;
	float effective_glow_intensity = planet_glow_intensity * (1.0 + sin(time_val * planet_breath_speed * 6.28318) * (planet_breath_amount * 0.5));
	
	if (r > 1.0) {
		// Outer atmospheric halo
		float max_halo = halo_radius;
		if (r > max_halo) {
			return vec4(0.0);
		}
		float halo_factor = smoothstep(max_halo, 1.0, r);
		halo_factor = pow(halo_factor, 1.0 / max(halo_softness, 0.01));
		vec3 halo_rgb = halo_color.rgb * halo_factor * effective_halo_intensity * rim_intensity * planet_atmosphere_emissive_factor;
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
		
		// Selective Baked-Lava Heat Suppression (RAY-FAN Optical Filter)
		// When planet_lava_albedo_heat_factor = 1.00: exact sampled albedo.
		// When < 1.00: hot baked lava regions selectively cool toward dark solidified crust.
		float lava_luma = dot(tex_color.rgb, vec3(0.299, 0.587, 0.114));
		vec3 cooled_lava_rgb = vec3(lava_luma * 0.22); // Solidified volcanic crust/basalt
		vec3 base_albedo = mix(tex_color.rgb, mix(cooled_lava_rgb, tex_color.rgb, planet_lava_albedo_heat_factor), lava_mask);
		
		float disc_edge = smoothstep(1.0, 1.0 - max(0.005, edge_fade), r);
		float final_alpha = disc_edge * tex_color.a * planet_opacity;
		
		float NdotL = dot(norm, l_dir);
		float day_factor = smoothstep(-0.2, 0.3, NdotL);
		float illumination = mix(night_ambient, 1.0, day_factor);
		
		float fresnel = pow(1.0 - norm.z, rim_power);
		vec3 atmo_rim = atmo_rim_color.rgb * fresnel * rim_intensity * (0.3 + 0.7 * day_factor) * planet_atmosphere_emissive_factor;
		
		float lava_osc1 = sin(time_val * lava_pulse_speed * 6.28318 + 1.8);
		float lava_osc2 = sin(time_val * lava_pulse_speed * 13.1947 + disc_p.x * 2.5) * 0.25;
		float lava_pulse = 1.0 + (lava_osc1 + lava_osc2) * lava_pulse_amount;
		
		float total_lava_boost = lava_emission_base * effective_glow_intensity * lava_pulse * planet_lava_emissive_factor;
		vec3 lava_emission = lava_glow_color.rgb * lava_mask * total_lava_boost;
		
		vec3 surface_rgb = base_albedo * illumination + lava_emission + atmo_rim;
		return vec4(surface_rgb, final_alpha);
	}
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 uv = (FRAGCOORD.xy - 0.5 * res) / res.y; // Centered aspect-corrected coordinates
	float time_val = (u_time > 0.0 ? u_time : TIME);
	float t = time_val * speed;

	float r = length(uv);
	float a = atan(uv.y, uv.x);

	// ---- 3D Tunnel Coordinates with Curvature ----
	// Nonlinear depth: compresses vanishing point, curves outer edges like tunnel walls
	float depth = 1.0 / pow(r + 0.10, 1.15);
	float sp = a + swirl * log(r + 0.15) - t * 0.9;

	// ---- 1. Purple Swirling Marble Tunnel Body ----
	// Seamless cylindrical angular representation prevents atan branch cut seams
	float marble = fbm_cylinder(sp, r * 3.5 - t * 0.4, 1.5, 1.0);
	float marble_fine = fbm_cylinder(sp * 2.0, depth * 0.4 - t * 0.8, 2.5, 1.2);
	float body_mask = smoothstep(0.85, 0.12, r);
	
	vec3 body_col = purple_col.rgb * (0.22 + 1.20 * marble + 0.40 * marble_fine) * body_mask;
	float spiral_arms = smoothstep(0.30, 0.88, sin(sp * 3.0 + marble * 3.5) * 0.5 + 0.5);
	body_col += purple_col.rgb * spiral_arms * 0.65 * body_mask;
	body_col += purple_col.rgb * 0.45 * exp(-r * 4.5);

	// ---- 2. Tunnel Walls (Receding Depth Perspective) ----
	float wall_mask = smoothstep(0.18, 0.65, r) * smoothstep(1.10, 0.55, r);
	float wall_bands = sin(depth * 3.5 - t * 2.4) * 0.5 + 0.5;
	vec3 wall_col = mix(purple_col.rgb, cyan_col.rgb, 0.45) * wall_mask * 0.28 * wall_bands;

	// ---- 3. Cyan Electric Ring (Intentional Overexposure / Brightness) ----
	float ring_ripple = sin(a * 6.0 + t * 1.8) * 0.04 + cos(a * 10.0 - t * 2.2) * 0.025;
	float rr = ring_radius + ring_ripple;
	float ring_dist = abs(r - rr);
	float ring_core = exp(-ring_dist * 22.0);
	float ring_flicker = 0.75 + 0.35 * sin(a * 12.0 - t * 4.0) + 0.20 * sin(t * 8.0);
	
	vec3 ring_col = cyan_col.rgb * ring_core * ring_flicker * ring_intensity;
	ring_col += vec3(1.2, 1.4, 1.6) * pow(ring_core, 2.5) * ring_flicker * (ring_intensity * 0.85); // Ultra-bright core
	ring_col += cyan_col.rgb * exp(-abs(r - rr - 0.12) * 6.5) * 0.45 * ring_flicker; // Outer halo

	// ---- 4. Warm Orange/Yellow Speed Streaks (Forward Travel, Seamless) ----
	// Continuous radial speed lines driving towards viewer along cylinder z-depth
	float streak_pattern = sin(a * 24.0 + sin(depth * 2.0 - t * 3.5) * 2.0);
	float streak_noise = noise3d(vec3(cos(a) * 8.0, sin(a) * 8.0, depth * 1.8 - t * 3.8));
	float streaks = smoothstep(0.62, 0.94, streak_pattern * 0.5 + streak_noise * 0.6)
				  * smoothstep(0.18, 0.60, r)
				  * (1.0 - smoothstep(0.95, 1.40, r));
	
	vec3 spark_col = orange_col.rgb * streaks * 2.2;
	// Secondary warm golden edge glow
	spark_col += vec3(1.0, 0.75, 0.2) * pow(streaks, 2.0) * 1.5;
	spark_col += orange_col.rgb * 0.35 * exp(-abs(r - rr - 0.25) * 4.5) * (0.6 + 0.4 * sin(a * 8.0 + t * 2.0));

	// ---- 5. Particle Specks (Seamless High-Speed Dust) ----
	float dust_field = noise3d(vec3(uv * 18.0, depth * 0.8 - t * 2.5));
	float dust = smoothstep(0.82, 0.98, dust_field) * smoothstep(0.20, 0.80, r);
	vec3 dust_col = mix(cyan_col.rgb, orange_col.rgb, sin(a * 4.0 + t) * 0.5 + 0.5) * dust * 0.85;

	// ---- Structural Alpha Evaluation ----
	float alpha_body = clamp((0.20 + 0.80 * marble) * body_mask * body_opacity, 0.0, 1.0);
	float alpha_wall = clamp(wall_mask * 0.40 * body_opacity, 0.0, 1.0);
	float alpha_ring = clamp((ring_core * ring_flicker * 1.6 + pow(ring_core, 2.0)) * ring_opacity, 0.0, 1.0);
	float alpha_sparks = clamp(streaks * 1.5 * spark_opacity, 0.0, 1.0);
	float alpha_dust = clamp(dust * 0.7, 0.0, 1.0);

	float total_vortex_alpha = clamp((alpha_body + alpha_wall + alpha_ring + alpha_sparks + alpha_dust) * vortex_opacity, 0.0, 1.0);

	// ---- Energy-Based Lens Refraction / Distortion ----
	vec2 swirl_tangent = vec2(-sin(sp), cos(sp));
	vec2 radial_dir = (r > 0.001 ? uv / r : vec2(0.0));
	vec2 distortion_vector = (swirl_tangent * 0.6 + radial_dir * 0.4) * (alpha_body * 0.4 + alpha_wall * 0.3 + alpha_ring * 1.0);
	vec2 distorted_uv = uv + distortion_vector * lens_distortion_strength;

	// ---- Destination Planet Behind Vortex ----
	vec4 planet_raw = evaluate_planet(distorted_uv, time_val);

	// Spatial Aperture Occlusion:
	// Inside the vortex aperture / ring, the planet is partially obscured and attenuated by the vortex medium
	// Outside the aperture, the full normal planet is visible
	float aperture_mask = smoothstep(ring_radius - aperture_feather, ring_radius + aperture_feather, r);
	float planet_brightness_mod = mix(planet_inside_brightness, 1.0, aperture_mask);
	float planet_opacity_mod = mix(planet_inside_opacity, 1.0, aperture_mask);

	vec3 planet_attenuated_rgb = planet_raw.rgb * planet_brightness_mod;
	float planet_effective_alpha = planet_raw.a * planet_opacity_mod;

	// Deep Space Base
	vec3 deep_space = vec3(0.015, 0.010, 0.025);

	// Layer 1: Base space + Planet
	vec3 base_planet_layer = mix(deep_space, planet_attenuated_rgb, planet_effective_alpha);

	// Layer 2: Translucent Swirling Vortex Medium in front of Planet
	// In regions where the vortex is dense, it physically obscures and blends over the planet
	vec3 vortex_body_composite = body_col + wall_col;
	float vortex_body_occlusion = clamp(alpha_body * vortex_over_planet, 0.0, 1.0);
	vec3 obscured_composite = mix(base_planet_layer, base_planet_layer * 0.35 + vortex_body_composite, vortex_body_occlusion);

	// Layer 3: Emissive Vortex Highlights (Cyan Ring, Warm Streaks, Sparks, Dust)
	vec3 additive_highlights = (ring_col * ring_opacity + spark_col * spark_opacity + dust_col) * vortex_opacity;

	// Final compositing with smooth vignette
	float vignette = 1.0 - smoothstep(0.88, 1.50, r);
	vec3 final_color = (obscured_composite + additive_highlights) * vignette;

	// Subtle dynamic contrast preserving intentional HDR overexposure on ring/sparks
	final_color = max(vec3(0.0), final_color);

	float out_alpha = 1.0;
	if (transition_aperture_enabled) {
		// r is already the same centered/aspect-corrected radial distance
		// used throughout this shader -- the aperture is centered on the
		// same point the vortex itself is built around.
		out_alpha = 1.0 - smoothstep(transition_aperture_radius - transition_aperture_feather, transition_aperture_radius + transition_aperture_feather, r);
	}

	COLOR = vec4(final_color, out_alpha);
}

