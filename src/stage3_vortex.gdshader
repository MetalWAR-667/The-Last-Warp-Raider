shader_type sky;

// ==============================================================================
// STAGE 3 VORTEX APPROACH SKY SHADER (PRODUCTION)
// Primary visual authority for Stage 3 Hyperspace.
// Compositing Architecture:
// - Rendered natively in WorldEnvironment Sky background
// - Deep space background -> Analytical Volcanic Destination Planet -> Swirling Metal Vortex Medium
// - Energy-derived lens refraction / distortion mask bending planet light
// - Structural Alpha transparency allows planet to shine naturally through voids
// - Zero quad boundaries / zero billboard edge clipping
// ==============================================================================

// Vortex Kinematics & Evolution Controls
uniform float u_time = 0.0;
uniform float speed : hint_range(0.0, 3.0) = 0.55;
uniform float swirl : hint_range(0.0, 8.0) = 2.20;
uniform float ring_radius : hint_range(0.1, 1.2) = 0.65;
uniform float ring_intensity : hint_range(0.0, 5.0) = 2.50;

// Structural Opacity Multipliers
uniform float vortex_opacity : hint_range(0.0, 2.0) = 1.00;
uniform float body_opacity : hint_range(0.0, 2.0) = 0.85;
uniform float ring_opacity : hint_range(0.0, 2.0) = 0.95;
uniform float spark_opacity : hint_range(0.0, 2.0) = 1.00;

// Color Palette
uniform vec4 purple_col : source_color = vec4(0.42, 0.16, 0.85, 1.0);
uniform vec4 cyan_col   : source_color = vec4(0.15, 0.85, 1.00, 1.0);
uniform vec4 orange_col : source_color = vec4(1.00, 0.55, 0.15, 1.0);

// Refraction / Lens Distortion
uniform float lens_distortion_strength : hint_range(0.0, 0.35) = 0.030;

// Volcanic Destination Planet Behind Vortex
uniform bool planet_enabled = true;
uniform sampler2D planet_texture : source_color, filter_linear_mipmap;
uniform vec2 planet_center_uv = vec2(1.358025, -0.432099); // Continuous Stage 2 W4 handoff baseline (440px / 324, -140px / 324)
uniform float planet_radius_uv = 3.555556;                // Continuous Stage 2 W4 handoff baseline (3.2 * 360 / 324)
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
		
		float lava_osc1 = sin(time_val * lava_pulse_speed * 6.28318 + 1.8);
		float lava_osc2 = sin(time_val * lava_pulse_speed * 13.1947 + disc_p.x * 2.5) * 0.25;
		float lava_pulse = 1.0 + (lava_osc1 + lava_osc2) * lava_pulse_amount;
		
		float total_lava_boost = lava_emission_base * effective_glow_intensity * lava_pulse;
		vec3 lava_emission = lava_glow_color.rgb * lava_mask * total_lava_boost;
		
		vec3 surface_rgb = tex_color.rgb * illumination + lava_emission + atmo_rim;
		return vec4(surface_rgb, final_alpha);
	}
}

void sky() {
	// Canonical aspect-corrected centered UV coordinates [-1, 1] from Camera ray
	vec2 uv = (SCREEN_UV - 0.5) * 2.0;
	if (abs(EYEDIR.z) > 0.0001) {
		uv = vec2(EYEDIR.x, -EYEDIR.y) / abs(EYEDIR.z);
	}

	float time_val = (u_time > 0.0 ? u_time : TIME);
	float t = time_val * speed;

	float r = length(uv);
	float a = atan(uv.y, uv.x);

	// ---- Tunnel Coordinates ----
	float depth = 1.0 / (r + 0.12);
	float sp = a + swirl * log(r + 0.15) - t * 0.9;

	// ---- 1. Purple Marble Body ----
	vec2 mp = vec2(sp * 1.3, r * 4.0 - t * 0.35);
	float warp = fbm(mp * 1.7 + t * 0.12);
	float marble = fbm(mp * 2.2 + warp * 1.6);
	float body_mask = smoothstep(0.75, 0.15, r);
	vec3 body_col = purple_col.rgb * (0.18 + 1.15 * marble) * body_mask;
	float arms = smoothstep(0.35, 0.9, sin(sp * 2.0 + marble * 4.0) * 0.5 + 0.5);
	body_col += purple_col.rgb * arms * 0.55 * body_mask;
	body_col += purple_col.rgb * 0.35 * exp(-r * 5.0);

	// ---- 2. Tunnel Walls ----
	float wall_mask = smoothstep(0.15, 0.6, r) * smoothstep(0.95, 0.6, r);
	vec3 wall_col = mix(purple_col.rgb, cyan_col.rgb, 0.6) * wall_mask * 0.18
		 * (0.5 + 0.5 * sin(depth * 3.0 - t * 2.0));

	// ---- 3. Cyan Electric Ring ----
	float rr = ring_radius
			 + 0.05 * sin(a * 5.0 + t * 1.6)
			 + 0.06 * (fbm(vec2(a * 2.5, t * 0.7)) - 0.5);
	float ring = exp(-abs(r - rr) * 20.0);
	float flick = 0.65 + 0.7 * noise(vec2(a * 9.0 - t * 3.5, t * 2.0));
	vec3 ring_col = cyan_col.rgb * ring * flick * ring_intensity;
	ring_col += vec3(1.0) * pow(ring, 3.0) * flick * (ring_intensity * 0.5);
	ring_col += cyan_col.rgb * exp(-abs(r - rr - 0.14) * 7.0) * 0.30 * flick;

	// ---- 4. Orange Border Sparks ----
	float sf = noise(vec2(a * 16.0, depth * 2.5 - t * 2.2));
	float sparks = smoothstep(0.70, 0.95, sf)
				 * smoothstep(0.55, 0.80, r)
				 * (1.0 - smoothstep(0.95, 1.35, r));
	vec3 spark_col = orange_col.rgb * sparks * 1.8;
	spark_col += orange_col.rgb * 0.25 * exp(-abs(r - rr - 0.28) * 5.0)
		 * smoothstep(0.4, 0.9, noise(vec2(a * 6.0 + t, t * 0.5)));

	// ---- 5. Particle Dust ----
	float dust = smoothstep(0.88, 0.99, noise(uv * 55.0 + t * 0.8));
	vec3 dust_col = mix(cyan_col.rgb, orange_col.rgb, step(0.5, noise(uv * 6.0))) * dust * 0.7 * smoothstep(0.35, 0.9, r);

	// ---- Structural Alpha Evaluation ----
	// Pure dark / void regions remain transparent so the background planet shines through
	float alpha_body = clamp((0.15 + 0.85 * marble) * body_mask * body_opacity, 0.0, 1.0);
	float alpha_wall = clamp(wall_mask * 0.35 * body_opacity, 0.0, 1.0);
	float alpha_ring = clamp((ring * flick * 1.5 + pow(ring, 2.0)) * ring_opacity, 0.0, 1.0);
	float alpha_sparks = clamp(sparks * 1.4 * spark_opacity, 0.0, 1.0);
	float alpha_dust = clamp(dust * 0.6, 0.0, 1.0);

	float total_vortex_alpha = clamp((alpha_body + alpha_wall + alpha_ring + alpha_sparks + alpha_dust) * vortex_opacity, 0.0, 1.0);

	// ---- Energy-Based Lens Refraction / Distortion ----
	// Derive light-bending vector from swirling spiral gradient and ring intensity
	vec2 swirl_tangent = vec2(-sin(sp), cos(sp));
	vec2 radial_dir = (r > 0.001 ? uv / r : vec2(0.0));
	vec2 distortion_vector = (swirl_tangent * 0.6 + radial_dir * 0.4) * (alpha_body * 0.4 + alpha_wall * 0.3 + alpha_ring * 1.0);
	vec2 distorted_uv = uv + distortion_vector * lens_distortion_strength;

	// ---- Background Planet Evaluation ----
	vec4 planet_col = evaluate_planet(distorted_uv, time_val);

	// ---- Vignette & Tone ----
	float vignette = 1.0 - smoothstep(0.85, 1.45, r);
	vec3 vortex_rgb = (body_col + wall_col + ring_col + spark_col + dust_col) * vignette;

	// Soft tone curve
	vortex_rgb = vortex_rgb / (1.0 + vortex_rgb * 0.35);
	vortex_rgb = pow(vortex_rgb, vec3(0.85));

	// Deep Space Base
	vec3 deep_space = vec3(0.015, 0.01, 0.025);
	
	// Compositing Order: Deep Space -> Volcanic Planet -> Translucent Swirling Vortex Medium
	vec3 background_layer = mix(deep_space, planet_col.rgb, planet_col.a);
	vec3 final_color = mix(background_layer, background_layer + vortex_rgb, total_vortex_alpha);
	// In highly saturated additive areas (electric ring / hot sparks), allow additive HDR pop
	final_color += (ring_col * 0.5 + spark_col * 0.4) * vortex_opacity;

	COLOR = final_color;
}
