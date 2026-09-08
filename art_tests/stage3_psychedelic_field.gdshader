shader_type sky;

// ==============================================================================
// STAGE 3 PSYCHEDELIC ENERGY FIELD SHADER (Lab V)
// Translucent Large-Scale Psychedelic Deep-Space Energy Field
// ==============================================================================

uniform bool field_enabled = true;
uniform float background_opacity : hint_range(0.0, 1.0) = 0.55;
uniform float pocket_strength : hint_range(0.0, 2.0) = 0.65;

uniform float large_scale : hint_range(0.2, 5.0) = 1.25;
uniform float medium_scale : hint_range(0.5, 8.0) = 2.50;

uniform float field_drift_speed : hint_range(0.0, 3.0) = 0.35;
uniform float deformation_speed : hint_range(0.0, 3.0) = 0.45;
uniform float deformation_amount : hint_range(0.0, 2.5) = 0.75;

uniform float depth_parallax : hint_range(0.0, 2.0) = 0.55;
uniform float curve_influence : hint_range(0.0, 1.0) = 0.45;

uniform float color_saturation : hint_range(0.0, 2.5) = 1.30;
uniform float field_brightness : hint_range(0.0, 2.5) = 1.05;
uniform float sparse_hdr_accent : hint_range(0.0, 3.0) = 0.65;
uniform float color_phase_speed : hint_range(0.0, 2.0) = 0.25;
uniform float layer_separation : hint_range(0.0, 2.0) = 1.00;

// Color Palette
uniform vec4 deep_base_color : source_color = vec4(0.02, 0.01, 0.05, 1.0);  // Near-black indigo (#05030d)
uniform vec4 violet_color : source_color = vec4(0.42, 0.05, 0.78, 1.0);     // Rich violet (#6b0dc7)
uniform vec4 magenta_color : source_color = vec4(0.85, 0.08, 0.55, 1.0);    // Saturated magenta (#d9158c)
uniform vec4 blue_color : source_color = vec4(0.08, 0.22, 0.88, 1.0);       // Deep electric blue (#1438e0)
uniform vec4 cyan_accent : source_color = vec4(0.20, 0.90, 0.95, 1.0);      // Restrained cyan (#33e6f2)

uniform float u_time = 0.0;
uniform vec2 curve_offset = vec2(0.0, 0.0);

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
	
	return f * 0.57; // Normalised approximately -1.0 to 1.0
}

void sky() {
	if (!field_enabled || background_opacity <= 0.001) {
		COLOR = deep_base_color.rgb * 0.4;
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
		float val_far = m_far * 0.5 + 0.5; // 0.0 to 1.0
		
		// --- 2. MID-FAR DEPTH BAND (Medium masses & folding currents) ---
		vec2 p_midfar = dir_proj * medium_scale + c_offset * 0.6;
		p_midfar += vec2(-t * field_drift_speed * 0.12 * depth_parallax, t * field_drift_speed * 0.09 * depth_parallax);
		// Apply Far-layer domain influence
		p_midfar += vec2(cos(p_far.y * 2.0), sin(p_far.x * 2.0)) * (deformation_amount * 0.35);
		float m_midfar = smooth_flow_mass(p_midfar, t * 1.2, deformation_amount * 0.8, deformation_speed * 0.7);
		float val_midfar = m_midfar * 0.5 + 0.5;
		
		// --- 3. MID DEPTH BAND (Translucent filaments & subtle localized veils) ---
		vec2 p_mid = dir_proj * (medium_scale * 2.2) + c_offset;
		p_mid += vec2(t * field_drift_speed * 0.22 * depth_parallax, -t * field_drift_speed * 0.16 * depth_parallax);
		float m_mid = smooth_flow_mass(p_mid, t * 1.5, deformation_amount * 1.0, deformation_speed * 1.0);
		float val_mid = m_mid * 0.5 + 0.5;
		
		// --- 4. DARK / TRANSPARENT POCKETS CALCULATION ---
		// Pockets carve out negative space where opacity drops to zero / near-black
		vec2 p_pocket = rot2d(dir_proj * (large_scale * 0.85) + c_offset * 0.4, 0.45);
		p_pocket += vec2(t * field_drift_speed * 0.04, -t * field_drift_speed * 0.06);
		float pocket_noise = sin(p_pocket.x * 1.2 + 0.5) * cos(p_pocket.y * 1.0 - 0.3)
		                   + sin(p_pocket.y * 2.1 - p_pocket.x * 1.4) * 0.45;
		
		// pocket_factor: 1.0 = opaque color mass, 0.0 = deep black transparent pocket
		float pocket_threshold = mix(0.1, 0.7, clamp(pocket_strength * 0.65, 0.0, 1.0));
		float pocket_factor = smoothstep(-0.8 + pocket_threshold, 0.6 + pocket_threshold, pocket_noise);
		
		// --- 5. COLOR COMPOSITION & PSYCHEDELIC MAPPING ---
		float color_phase = sin(t * color_phase_speed + val_far * 2.0) * 0.5 + 0.5;
		
		// Base layer: transition from deep indigo to electric blue & violet
		vec3 col_layer1 = mix(deep_base_color.rgb, blue_color.rgb, smoothstep(0.15, 0.65, val_far));
		col_layer1 = mix(col_layer1, violet_color.rgb, smoothstep(0.40, 0.85, val_far));
		
		// Mid-far layer: vibrant magenta & violet folding
		vec3 col_layer2 = mix(violet_color.rgb, magenta_color.rgb, smoothstep(0.30, 0.80, val_midfar));
		if (color_phase > 0.5) {
			col_layer2 = mix(col_layer2, blue_color.rgb * 1.1, (color_phase - 0.5) * 0.5 * smoothstep(0.4, 0.9, val_midfar));
		}
		
		// Composite layers with layer_separation
		vec3 field_col = mix(col_layer1, col_layer2, smoothstep(0.25, 0.75, val_midfar) * layer_separation);
		
		// Mid layer luminous accents
		float mid_accent_gate = smoothstep(0.65, 0.95, val_mid);
		field_col = mix(field_col, magenta_color.rgb * 1.2, mid_accent_gate * 0.45);
		
		// Sparse Cyan HDR accents on highest energy crests
		float cyan_gate = smoothstep(0.82, 0.98, val_mid * val_midfar);
		vec3 hdr_burst = cyan_accent.rgb * (sparse_hdr_accent * 2.5);
		field_col += hdr_burst * cyan_gate;
		
		// Saturation & Brightness adjustments
		float luma = dot(field_col, vec3(0.2126, 0.7152, 0.0722));
		field_col = mix(vec3(luma), field_col, color_saturation) * field_brightness;
		
		// Apply Pockets & Opacity
		float effective_alpha = clamp(background_opacity * pocket_factor, 0.0, 1.0);
		vec3 deep_space = deep_base_color.rgb * 0.3; // True deep dark void
		vec3 final_color = mix(deep_space, field_col, effective_alpha);
		
		COLOR = final_color;
	}
}
