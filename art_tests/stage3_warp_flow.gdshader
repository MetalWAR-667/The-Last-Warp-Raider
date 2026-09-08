shader_type canvas_item;
render_mode blend_mix;

// ==============================================================================
// STAGE 3 WARP FLOW FOUNDATION SHADER (ORIGINAL IMPLEMENTATION)
// 3D Curved Raymarch / Virtual Depth Slicing with Analytical Spine Curvature
// ==============================================================================

// Motion & Depth
uniform float u_time = 0.0;
uniform float flow_speed : hint_range(0.1, 5.0) = 1.6;
uniform float depth_range : hint_range(10.0, 100.0) = 45.0;
uniform int layer_slices : hint_range(8, 48) = 24;
uniform float slice_depth_min : hint_range(0.0, 1.0) = 0.0;
uniform float slice_depth_max : hint_range(0.0, 1.0) = 1.0;

// Curvature & Torsion (Invisible 3D Path)
uniform float curvature_amount : hint_range(0.0, 3.0) = 1.0;
uniform float curvature_speed : hint_range(0.0, 3.0) = 0.8;
uniform float curve_scale : hint_range(0.1, 4.0) = 1.2;
uniform float horizontal_curvature : hint_range(-2.0, 2.0) = 0.8;
uniform float vertical_curvature : hint_range(-2.0, 2.0) = -0.4;
uniform float torsion : hint_range(-3.0, 3.0) = 0.75;

// Structural Character & Fragmentation
uniform float structure_density : hint_range(0.2, 3.0) = 1.2;
uniform float structure_scale : hint_range(0.5, 6.0) = 2.4;
uniform float ribbon_width : hint_range(0.05, 0.95) = 0.45;
uniform float fragmentation : hint_range(0.0, 2.0) = 0.85;
uniform float faceting : hint_range(0.0, 1.0) = 0.65;
uniform float tunnel_radius : hint_range(0.8, 5.0) = 2.2;
uniform float tunnel_asymmetry : hint_range(0.0, 1.5) = 0.45;

// Readability & Retina Ring
uniform float calm_radius : hint_range(0.0, 1.5) = 0.42;
uniform float calm_softness : hint_range(0.01, 1.0) = 0.45;
uniform float peripheral_intensity : hint_range(0.5, 3.0) = 1.6;

// Intensity & Colors
uniform float emission : hint_range(0.5, 6.0) = 2.8;
uniform float master_intensity : hint_range(0.0, 3.0) = 1.15;
uniform float energy_bias : hint_range(-1.0, 1.0) = 0.0;

uniform vec4 base_dark_color : source_color = vec4(0.02, 0.01, 0.06, 1.0);
uniform vec4 energy_color_a : source_color = vec4(0.12, 0.75, 1.0, 1.0);    // Electric Cyan
uniform vec4 energy_color_b : source_color = vec4(0.55, 0.15, 0.95, 1.0);   // Violet / Electric Purple
uniform vec4 hot_core_color : source_color = vec4(0.95, 0.98, 1.4, 1.0);    // White-Hot Energy Highlight

// Curve Spine Center Calculation through virtual depth z
vec2 get_spine_center(float z, float t) {
	float z_scaled = z * curve_scale * 0.05;
	float wave_t = t * curvature_speed * 0.6;
	
	// Smooth multi-frequency continuous 3D path
	float h = sin(z_scaled * 1.7 + wave_t) * horizontal_curvature + cos(z_scaled * 0.9 - wave_t * 0.7) * 0.5 * horizontal_curvature;
	float v = cos(z_scaled * 1.4 + wave_t * 0.8) * vertical_curvature + sin(z_scaled * 0.7 + wave_t * 0.5) * 0.4 * vertical_curvature;
	
	return vec2(h, v) * curvature_amount * (1.0 + z * 0.035);
}

// 2D Rotation Helper
vec2 rot2(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	uv.x *= aspect;
	
	float t = u_time * flow_speed;
	vec3 accum_rgb = vec3(0.0);
	float accum_alpha = 0.0;
	
	int slices = layer_slices;
	float total_depth = depth_range;
	
	for (int i = 0; i < slices; i++) {
		// Layer normalized depth from 1.0 (far) down to 0.0 (near)
		float layer_u = float(i) / float(slices);
		
		// Map continuous forward recycling offset
		float depth_cycle = fract(layer_u - t * 0.12);
		
		// Depth range gating for compositing (far vs near slices)
		if (depth_cycle < slice_depth_min || depth_cycle > slice_depth_max) {
			continue;
		}
		
		// Non-linear depth distribution (more density in mid-near)
		float z = mix(1.2, total_depth, pow(depth_cycle, 1.35));
		
		// Sample curved spine offset at depth z
		vec2 spine_offset = get_spine_center(z, t);
		
		// Project view ray to virtual depth plane z
		vec2 p = uv * (z * 0.52) - spine_offset;
		
		// Apply depth torsion (twisting along curve)
		float torsion_angle = z * torsion * 0.08 + t * 0.3;
		p = rot2(p, torsion_angle);
		
		// Elliptical / asymmetric deformation
		p.x *= 1.0 + tunnel_asymmetry * sin(z * 0.15 + t * 0.2);
		p.y *= 1.0 - tunnel_asymmetry * 0.5 * cos(z * 0.12);
		
		float r = length(p);
		float angle = atan(p.y, p.x);
		
		// Structural Ribbons / Faceted Arcs
		float ribbon_count = 6.0 * structure_density;
		float ribbon_phase = angle * ribbon_count + z * 0.35 * fragmentation;
		
		// Faceting quantization
		if (faceting > 0.01) {
			float facet_step = 0.5;
			ribbon_phase = mix(ribbon_phase, floor(ribbon_phase / facet_step) * facet_step, faceting * 0.85);
		}
		
		float ribbon_wave = sin(ribbon_phase);
		float ribbon_mask = smoothstep(1.0 - ribbon_width * 2.0, 1.0, ribbon_wave);
		
		// Broken longitudinal segments / filaments
		float z_segment = sin(z * structure_scale * 0.4 + angle * 2.0 - t * 1.5);
		float segment_mask = smoothstep(0.1 - fragmentation * 0.3, 0.8, z_segment);
		
		// Radial envelope (tubular boundary shell with open gaps)
		float dist_from_wall = abs(r - tunnel_radius);
		float wall_thickness = 0.55 * (1.0 + z * 0.02);
		float wall_profile = smoothstep(wall_thickness, 0.02, dist_from_wall);
		
		// Combined geometric structure density
		float struct_val = wall_profile * ribbon_mask * segment_mask;
		
		// Longitudinal energy streaks / sparks
		float spark = pow(max(0.0, sin(angle * 12.0 - z * 0.8 + t * 4.0)), 8.0) * smoothstep(1.2, 0.0, dist_from_wall);
		struct_val += spark * 0.65;
		
		// Depth attenuation & perspective scaling
		float depth_fade = smoothstep(total_depth, total_depth * 0.2, z) * smoothstep(1.0, 3.5, z);
		
		if (struct_val > 0.005 && depth_fade > 0.005) {
			// Energy color gradient
			float color_shift = sin(angle * 3.0 + z * 0.1 + energy_bias * 2.0) * 0.5 + 0.5;
			vec3 energy_col = mix(energy_color_a.rgb, energy_color_b.rgb, color_shift);
			
			// Hot core highlights on highest density peaks
			float hot_peak = smoothstep(0.65, 1.2, struct_val + spark);
			vec3 slice_col = mix(energy_col, hot_core_color.rgb, hot_peak * 0.85);
			
			// Luminance emission
			slice_col *= emission * (0.8 + 0.6 * sin(z * 0.2 + t));
			
			// Alpha weighting per slice
			float slice_alpha = clamp(struct_val * depth_fade * 0.45, 0.0, 0.85);
			
			// Front-to-back accumulation
			accum_rgb += slice_col * slice_alpha * (1.0 - accum_alpha);
			accum_alpha += slice_alpha * (1.0 - accum_alpha);
			
			if (accum_alpha >= 0.96) {
				break;
			}
		}
	}
	
	// Apply Retina Ring / Central Readability Attenuation
	float screen_r = length(uv);
	float calm_mask = smoothstep(calm_radius, calm_radius + max(calm_softness, 0.01), screen_r);
	float center_attenuation = mix(0.2, 1.0, calm_mask);
	
	// Peripheral intensity boost
	float periph_boost = mix(1.0, peripheral_intensity, smoothstep(0.5, 1.4, screen_r));
	
	// Final composition with base dark background
	vec3 final_color = mix(base_dark_color.rgb, accum_rgb, accum_alpha);
	final_color *= center_attenuation * periph_boost * master_intensity;
	
	COLOR = vec4(final_color, accum_alpha);
}
