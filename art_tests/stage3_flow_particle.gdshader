shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// ==============================================================================
// STAGE 3 FLOW PARTICLE SHADER (Lab IV)
// Unshaded additive HDR micro-filaments & depth-oriented flow particles
// ==============================================================================

uniform float base_intensity : hint_range(0.1, 10.0) = 2.2;
uniform float near_particle_boost : hint_range(0.0, 5.0) = 2.4;
uniform bool debug_visibility = false;

uniform vec4 particle_color_a : source_color = vec4(0.08, 0.1, 0.79, 1.0);  // Deep Blue (#1518c9)
uniform vec4 particle_color_b : source_color = vec4(0.48, 0.08, 0.93, 1.0); // Violet (#7b14ed)
uniform vec4 particle_accent : source_color = vec4(0.27, 0.98, 1.0, 1.0);  // Cyan Accent (#46f9ff)

instance uniform vec4 custom_data = vec4(0.5, 1.0, 0.5, 0.0);

varying vec4 v_custom;

void vertex() {
	v_custom = custom_data;
}

void fragment() {
	// UV.y = longitudinal along forward direction (0.0 tail -> 1.0 head)
	// UV.x = transverse along width (0.0 left -> 1.0 right, center at 0.5)
	float v = abs(UV.x - 0.5) * 2.0; // 0.0 center -> 1.0 edge
	float u = UV.y;
	
	// Transverse Gaussian core
	float core = exp(-(v * v) / 0.15);
	// Longitudinal head/tail taper (corrected smoothstep formulation)
	float taper = smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.75, 1.0, u));
	float shape = core * taper;
	
	// Read custom instance attributes
	float depth_ratio = v_custom.x; // 0.0 (far) to 1.0 (near)
	float type_seed = v_custom.z;
	float near_boost = v_custom.w;
	
	// Color distribution: mostly blue/violet, rare bright cyan accents
	vec3 base_col = mix(particle_color_a.rgb, particle_color_b.rgb, type_seed);
	if (type_seed > 0.82) {
		base_col = mix(base_col, particle_accent.rgb, (type_seed - 0.82) / 0.18);
	}
	
	// Depth intensity: Far is dim point, Near is intense filament
	float depth_intensity = mix(0.35, 1.0, depth_ratio);
	float hdr_scale = base_intensity * depth_intensity * (1.0 + near_boost * near_particle_boost * depth_ratio);
	
	vec3 emit = base_col * shape * hdr_scale;
	
	// Rare white-hot core on intense near passes
	if (depth_ratio > 0.85 && type_seed > 0.85) {
		emit += vec3(0.9, 1.0, 1.4) * shape * (hdr_scale * 0.8);
	}
	
	ALBEDO = emit;
	EMISSION = emit;
	ALPHA = clamp(shape * depth_intensity, 0.0, 1.0);
}
