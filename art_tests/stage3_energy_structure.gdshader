shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

// ==============================================================================
// STAGE 3 FRACTURED ENERGY STRUCTURE SHADER (Lab III)
// Dark Graphite / Faceted 3D Body + Asymmetric Broken Neon + Localized Hot Surges
// ==============================================================================

// Flow & Timing
uniform float u_time = 0.0;
uniform float energy_travel_speed : hint_range(0.0, 10.0) = 2.8;
uniform float energy_segment_length : hint_range(0.2, 5.0) = 1.2;

// Body & Material Language
uniform float body_visibility : hint_range(0.0, 1.0) = 0.85;
uniform vec4 body_color : source_color = vec4(0.02, 0.025, 0.04, 1.0);
uniform float body_roughness : hint_range(0.0, 1.0) = 0.35;
uniform float body_metallic : hint_range(0.0, 1.0) = 0.6;

// Transverse Profile & Energy Activity
uniform float core_width : hint_range(0.01, 0.4) = 0.05;
uniform float halo_width : hint_range(0.05, 0.9) = 0.41;
uniform float edge_activity : hint_range(0.0, 2.0) = 1.25;
uniform float core_localization : hint_range(0.0, 2.0) = 1.4;
uniform float vein_strength : hint_range(0.0, 3.0) = 0.85;

// Intensities & Boosts
uniform float core_intensity : hint_range(0.5, 30.0) = 10.5;
uniform float halo_intensity : hint_range(0.1, 10.0) = 2.4;
uniform float near_boost : hint_range(0.0, 4.0) = 1.8;
uniform float fresnel_boost : hint_range(0.0, 3.0) = 1.2;

// Color Palette
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.4, 1.0);       // White-hot core highlight
uniform vec4 energy_color_a : source_color = vec4(0.15, 0.85, 1.0, 1.0);  // Electric Cyan
uniform vec4 energy_color_b : source_color = vec4(0.65, 0.15, 0.95, 1.0);  // Violet / Magenta

// Diagnostic Modes
uniform bool geometry_only = false;
uniform bool energy_only = false;

varying float v_camera_dist;
varying float v_structure_seed;

void vertex() {
	v_camera_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	v_structure_seed = COLOR.r;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float dist_center = abs(v - 0.5);
	
	if (geometry_only) {
		ALBEDO = body_color.rgb * 1.5;
		ROUGHNESS = 0.4;
		METALLIC = 0.8;
		EMISSION = vec3(0.0);
		ALPHA = 1.0;
	} else {
		// Longitudinal energy propagation
		float t = u_time * energy_travel_speed;
		float flow_pos = u * energy_segment_length * 2.5 - t;
		
		// Localized Traveling Energy Surge
		float surge_wave = sin(flow_pos * 1.4 + v_structure_seed * 6.28);
		float surge_packet = smoothstep(0.1 - core_localization * 0.3, 0.9, surge_wave);
		
		// Edge Asymmetry & Dynamic Activation
		float left_dist = abs(v - 0.08);
		float right_dist = abs(v - 0.92);
		
		float left_phase = sin(flow_pos * 1.8 + v_structure_seed * 3.14);
		float right_phase = cos(flow_pos * 1.8 + v_structure_seed * 4.71 + 1.2);
		
		float left_active = smoothstep(-0.2, 0.7, left_phase * edge_activity + 0.3);
		float right_active = smoothstep(-0.2, 0.7, right_phase * edge_activity + 0.3);
		
		// Edge Halo falloffs
		float left_halo = smoothstep(halo_width * 0.5, 0.01, left_dist) * left_active;
		float right_halo = smoothstep(halo_width * 0.5, 0.01, right_dist) * right_active;
		float edge_halo_total = max(left_halo, right_halo);
		
		// Localized Traveling White-Hot Core
		float left_core = exp(-(left_dist * left_dist) / (core_width * core_width * 0.4)) * left_active;
		float right_core = exp(-(right_dist * right_dist) / (core_width * core_width * 0.4)) * right_active;
		float localized_core = (left_core + right_core) * surge_packet;
		
		// Internal Energy Vein
		float vein_track = 0.5 + sin(flow_pos * 0.9 + v_structure_seed * 5.0) * 0.22;
		float vein_dist = abs(v - vein_track);
		float vein_pulse = smoothstep(0.2, 0.95, sin(flow_pos * 2.2 + v * 3.0));
		float vein_mask = exp(-(vein_dist * vein_dist) / (0.015 * 0.015)) * vein_pulse * vein_strength;
		
		// Color modulation
		float color_shift = sin(flow_pos * 0.8 + v_structure_seed * 4.0) * 0.5 + 0.5;
		vec3 base_energy = mix(energy_color_a.rgb, energy_color_b.rgb, color_shift);
		
		// HDR Emission Assembly
		vec3 emit_core = core_color.rgb * localized_core * core_intensity;
		vec3 emit_halo = base_energy * edge_halo_total * halo_intensity;
		vec3 emit_vein = mix(energy_color_b.rgb, core_color.rgb, 0.4) * vein_mask * (core_intensity * 0.6);
		
		vec3 total_emission = emit_core + emit_halo + emit_vein;
		
		// Fresnel boost
		float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
		total_emission *= (1.0 + fresnel_boost * fresnel);
		
		// Near-Camera Boost
		float near_factor = clamp(1.0 / max(v_camera_dist * 0.08, 0.25), 1.0, 3.5);
		total_emission *= mix(1.0, near_factor, near_boost * 0.5);
		
		if (energy_only) {
			ALBEDO = vec3(0.0);
			EMISSION = total_emission;
			ALPHA = clamp(localized_core + edge_halo_total + vein_mask, 0.0, 1.0);
		} else {
			vec3 surface_albedo = mix(vec3(0.0), body_color.rgb, body_visibility);
			ALBEDO = surface_albedo;
			ROUGHNESS = body_roughness;
			METALLIC = body_metallic;
			EMISSION = total_emission;
			ALPHA = 1.0;
		}
	}
}
