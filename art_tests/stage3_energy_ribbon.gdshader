shader_type spatial;
render_mode blend_add, depth_draw_opaque, cull_disabled, unshaded;

// ==============================================================================
// STAGE 3 ENERGY RIBBON SHADER (Adapted from genshaderForStage3.shader V1/V2)
// High-performance spatial HDR energy profile on real 3D meshes.
// UV.x = longitudinal flow, UV.y = transverse profile (0.0 to 1.0, center at 0.5)
// ==============================================================================

// Flow & Timing
uniform float speed : hint_range(0.0, 10.0) = 2.4;
uniform float flow_density : hint_range(0.2, 10.0) = 2.5;
uniform float flow_pulse : hint_range(0.0, 3.0) = 0.8;
uniform float u_time = 0.0;

// Geometry / Transverse Shape
uniform float core_width : hint_range(0.01, 0.5) = 0.06;
uniform float halo_width : hint_range(0.05, 0.9) = 0.42;

// Energy Intensities (Real Forward+ HDR)
uniform float core_intensity : hint_range(0.5, 25.0) = 8.5;
uniform float halo_intensity : hint_range(0.1, 10.0) = 2.2;
uniform float near_boost : hint_range(0.0, 4.0) = 1.6;
uniform float fresnel_boost : hint_range(0.0, 3.0) = 1.2;

// Color Palette
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.4, 1.0);       // White-hot core highlight
uniform vec4 energy_color_a : source_color = vec4(0.15, 0.85, 1.0, 1.0);  // Electric Cyan
uniform vec4 energy_color_b : source_color = vec4(0.65, 0.15, 0.95, 1.0);  // Violet / Magenta
uniform float energy_mix : hint_range(0.0, 1.0) = 0.5;

// Lab Diagnostic: Geometry Only Mode
uniform bool geometry_only = false;

varying float v_camera_dist;

void vertex() {
	// Sample world-space camera distance for genuine 3D Near-Camera Boost
	v_camera_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	// UV coordinates: U = longitudinal, V = transverse
	float u = UV.x * flow_density;
	float v = UV.y - 0.5; // Centered at 0.0, range -0.5 to +0.5
	float dist_center = abs(v);
	
	if (geometry_only) {
		// Diagnostic view: Dark geometric body with crisp neon wire edges
		float edge_wire = smoothstep(0.48, 0.42, dist_center) - smoothstep(0.42, 0.36, dist_center);
		float center_line = smoothstep(0.04, 0.0, dist_center);
		vec3 diag_col = vec3(0.04, 0.06, 0.1) + energy_color_a.rgb * (edge_wire * 1.5 + center_line * 2.0);
		ALBEDO = diag_col;
		EMISSION = diag_col;
		ALPHA = 0.9;
	} else {
		// Longitudinal flow animation
		float t = u_time * speed;
		float flow_u = u + t;
		
		// Longitudinal energy pulse & wave modulation
		float pulse = 0.75 + flow_pulse * 0.35 * sin(flow_u * 3.0 - t * 0.5);
		
		// Transverse Gaussian Core (narrow high-energy peak)
		float core_falloff = exp(-(dist_center * dist_center) / (core_width * core_width * 0.5));
		
		// Transverse Smoothstep Halo (broad soft energy envelope)
		float halo_falloff = smoothstep(halo_width, core_width * 0.8, dist_center);
		
		// Color interpolation along ribbon
		float color_phase = sin(flow_u * 1.5 + UV.x * 2.0) * 0.5 + 0.5;
		vec3 base_energy = mix(energy_color_a.rgb, energy_color_b.rgb, mix(energy_mix, color_phase, 0.6));
		
		// Core & Halo HDR emission components
		vec3 core_emit = core_color.rgb * core_falloff * core_intensity;
		vec3 halo_emit = base_energy * halo_falloff * halo_intensity;
		
		vec3 total_emission = (core_emit + halo_emit) * pulse;
		
		// Edge Fresnel reinforcement (V1 principle: increases glow when ribbon is viewed edge-on)
		float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
		total_emission *= (1.0 + fresnel_boost * fresnel);
		
		// Near-Camera Boost (structure becomes brilliantly radiant as it approaches and sweeps past camera)
		// Camera depth typically reaches ~2 to 20 units
		float near_factor = clamp(1.0 / max(v_camera_dist * 0.08, 0.25), 1.0, 3.5);
		total_emission *= mix(1.0, near_factor, near_boost * 0.5);
		
		// Transverse Alpha envelope (transparent outside halo boundary)
		float alpha_edge = smoothstep(halo_width * 1.1, halo_width * 0.7, dist_center);
		
		ALBEDO = vec3(0.01);
		EMISSION = total_emission;
		ALPHA = alpha_edge * clamp(core_falloff + halo_falloff * 0.8, 0.0, 1.0);
	}
}
