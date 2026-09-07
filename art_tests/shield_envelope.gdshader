shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

// ==============================================================================
// SHIELD VISUAL LAB 01 — ENERGY ENVELOPE SHADER
// Thin, reactive, semitransparent energy field.
// STRICTLY NO REFRACTION / NO SCENE TEXTURE DISTORTION.
// ==============================================================================

group_uniforms FieldColors;
uniform vec4 base_field_color : source_color = vec4(0.12, 0.65, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.3, 1.6, 3.0, 1.0);
uniform vec4 impact_color : source_color = vec4(2.8, 3.2, 4.0, 1.0);

group_uniforms IdleProperties;
uniform float idle_opacity : hint_range(0.0, 0.5, 0.01) = 0.05;
uniform float idle_emission : hint_range(0.0, 3.0, 0.05) = 0.6;
uniform float fresnel_power : hint_range(0.5, 8.0, 0.1) = 3.5;
uniform float fresnel_strength : hint_range(0.0, 5.0, 0.1) = 1.8;

group_uniforms StateAnimation;
uniform float impact_intensity : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float collapse_progress : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float recharge_progress : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float field_alpha : hint_range(0.0, 1.0, 0.01) = 1.0;

group_uniforms SubtleEnergyNoise;
uniform float noise_speed : hint_range(0.0, 5.0, 0.1) = 1.2;
uniform float scan_density : hint_range(0.0, 50.0, 1.0) = 18.0;

varying vec3 v_world_vertex;
varying vec3 v_local_vertex;

void vertex() {
	v_world_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local_vertex = VERTEX;
	
	// Subtle pulse expansion on impact
	if (impact_intensity > 0.001) {
		float pulse_scale = sin(impact_intensity * 3.14159) * 0.06;
		VERTEX += NORMAL * pulse_scale;
	}
}

void fragment() {
	if (field_alpha <= 0.001) {
		discard;
	}
	
	// 1. Fresnel / Rim calculation (emphasizes boundary edges, faint in center)
	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, fresnel_power) * fresnel_strength;
	
	// 2. Subtle energy scan bands along Z (depth axis)
	float z_coord = v_local_vertex.z + TIME * noise_speed * 0.3;
	float scan_wave = sin(z_coord * scan_density) * 0.5 + 0.5;
	float scan_accent = pow(scan_wave, 4.0) * 0.15;
	
	// 3. Recharge sweep along Z axis (-Z is front, +Z is rear)
	// Recharge sweeps from rear (+Z = 1.0) forward to nose (-Z = -1.0)
	float norm_z = (v_local_vertex.z + 1.2) / 2.4; // 0 (front) to 1 (rear)
	float recharge_mask = 1.0;
	if (recharge_progress < 0.999) {
		float sweep_front = 1.0 - recharge_progress; // Moves 1 -> 0
		float dist_from_wave = norm_z - sweep_front;
		if (dist_from_wave < 0.0) {
			recharge_mask = 0.0;
		} else if (dist_from_wave < 0.25) {
			// Bright energizing leading edge
			recharge_mask = (dist_from_wave / 0.25);
			fresnel += (1.0 - (dist_from_wave / 0.25)) * 3.5;
		}
	}
	
	// 4. Collapse breakup / dissolve
	float collapse_mask = 1.0;
	if (collapse_progress > 0.001) {
		float collapse_dissolve = sin(v_local_vertex.x * 12.0 + v_local_vertex.y * 14.0 + v_local_vertex.z * 10.0) * 0.5 + 0.5;
		if (collapse_dissolve < collapse_progress) {
			discard;
		}
		collapse_mask = 1.0 - collapse_progress;
	}
	
	// 5. Compose Emission & Opacity
	// Base idle glow
	vec3 base_color = mix(base_field_color.rgb, rim_color.rgb, fresnel);
	vec3 final_emission = base_color * (idle_emission + fresnel + scan_accent);
	
	// Impact flash contribution (super-bright blue-white bloom)
	if (impact_intensity > 0.001) {
		float hit_factor = sin(impact_intensity * 3.14159);
		final_emission = mix(final_emission, impact_color.rgb * 4.5, hit_factor * 0.85);
		fresnel += hit_factor * 3.0;
	}
	
	// Compute total alpha
	float total_alpha = (idle_opacity + fresnel * 0.6 + scan_accent * 0.3) * field_alpha * recharge_mask * collapse_mask;
	
	// Enhance opacity during impact
	if (impact_intensity > 0.001) {
		total_alpha += sin(impact_intensity * 3.14159) * 0.45;
	}
	
	ALBEDO = final_emission;
	ALPHA = clamp(total_alpha, 0.0, 1.0);
}