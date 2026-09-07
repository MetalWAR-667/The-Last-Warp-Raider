shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

// ==============================================================================
// STAGE 3 — HYPERSPACE / WARP FIELD SHADER (RETINA MELT)
// Multi-scale procedural polar tunnel:
//   1. Large Structure: Dominant hyper-tunnel rings & longitudinal torsion ribs
//   2. Fine Structure: High-speed photon streak cascades & hyper-speedlines
//   3. Mid Structure: Harmonic geometric energy pulses & phase waves
// Dynamic deforming center with preserved dark negative space for gameplay.
// ==============================================================================

uniform float time_scale : hint_range(0.0, 5.0) = 1.4;
uniform float intensity : hint_range(0.0, 2.5) = 1.0;
uniform float warp_speed : hint_range(1.0, 30.0) = 14.0;
uniform float tunnel_twist : hint_range(-5.0, 5.0) = 1.8;
uniform float rib_count : hint_range(2.0, 24.0) = 10.0;
uniform vec2 center_offset = vec2(0.0, 0.0);

// Vivid Synthetic Palette (Vector Arcade Cyberpunk)
uniform vec4 color_rib_cyan : source_color = vec4(0.0, 1.8, 2.8, 1.0);       // Electric Cyan HDR
uniform vec4 color_rib_magenta : source_color = vec4(2.2, 0.1, 1.8, 1.0);    // Neon Magenta HDR
uniform vec4 color_deep_void : source_color = vec4(0.005, 0.01, 0.03, 1.0);   // Dark Negative Space
uniform vec4 color_gold_accent : source_color = vec4(2.5, 1.6, 0.2, 1.0);    // Searing Gold Highlights
uniform vec4 color_streak : source_color = vec4(1.0, 2.2, 3.5, 1.0);         // Ultra-bright light needle

// Pseudo-random 1D hash
float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

// Pseudo-random 2D hash
float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV - vec2(0.5) - center_offset;
	float t = TIME * time_scale;
	
	// Dynamic deforming center: subtle Lissajous wander to keep tunnel alive
	vec2 dynamic_center = vec2(
		sin(t * 0.8) * 0.05 + sin(t * 1.7) * 0.02,
		cos(t * 1.1) * 0.04 + sin(t * 2.3) * 0.02
	);
	vec2 p = uv - dynamic_center;
	
	float r = length(p);
	// Safeguard against singularity at r=0
	r = max(r, 0.001);
	float angle = atan(p.y, p.x);
	
	// Logarithmic polar mapping
	// u = angular with depth torsion twist
	// v = logarithmic depth rushing forward along -Z
	float log_r = log(r);
	float u = (angle / 6.2831853) + tunnel_twist * (1.0 / (r + 0.18)) * 0.08 + t * 0.15;
	float v = log_r * 2.5 - t * warp_speed * 0.4;
	
	// --------------------------------------------------------------------------
	// 1. LARGE STRUCTURE: Dominant Longitudinal Ribs & Depth Rings
	// --------------------------------------------------------------------------
	float rib_angle = fract(u * rib_count);
	float rib_profile = smoothstep(0.18, 0.5, rib_angle) * smoothstep(0.82, 0.5, rib_angle);
	rib_profile = pow(rib_profile, 2.2);
	
	// Depth rings pulsing outward
	float ring_phase = fract(v * 1.5);
	float ring_profile = smoothstep(0.05, 0.35, ring_phase) * smoothstep(0.95, 0.65, ring_phase);
	ring_profile = pow(ring_profile, 1.8);
	
	float large_structure = (rib_profile * 0.75 + ring_profile * 0.6) * smoothstep(0.03, 0.3, r);
	
	// --------------------------------------------------------------------------
	// 2. FINE STRUCTURE: High-Speed Light Needles & Photon Streaks
	// --------------------------------------------------------------------------
	float streak_u = fract(u * rib_count * 4.0);
	float streak_cell = floor(u * rib_count * 4.0);
	float streak_rnd = hash11(streak_cell);
	
	// Speed-accelerated streak segments
	float streak_v = fract(v * 6.0 + streak_rnd * 10.0 + t * warp_speed * 0.8);
	float streak_mask = smoothstep(0.02, 0.1, streak_v) * smoothstep(0.95, 0.4, streak_v);
	float streak_line = smoothstep(0.08, 0.5, streak_u) * smoothstep(0.92, 0.5, streak_u);
	float fine_streaks = pow(streak_line * streak_mask, 3.0) * 1.8 * smoothstep(0.05, 0.4, r);
	
	// --------------------------------------------------------------------------
	// 3. MID STRUCTURE: Harmonic Geometric Waves / Hexagonal Pulses
	// --------------------------------------------------------------------------
	float hex_wave = sin(angle * 6.0 + v * 3.0 + t * 4.0);
	float mid_pulse = pow(smoothstep(0.6, 0.98, hex_wave), 3.0) * smoothstep(0.1, 0.5, r);
	
	// --------------------------------------------------------------------------
	// COLOR SYNTHESIS & GLOW DISCIPLINE
	// --------------------------------------------------------------------------
	// Alternate ribs between electric cyan and neon magenta
	float color_phase = sin(u * 3.14159 * 2.0 + t * 0.5);
	vec3 rib_color = mix(color_rib_cyan.rgb, color_rib_magenta.rgb, smoothstep(-0.4, 0.4, color_phase));
	
	vec3 final_color = color_deep_void.rgb;
	// Large ribs + rings
	final_color += rib_color * large_structure * 1.4;
	// Searing gold accents on ring crests
	final_color += color_gold_accent.rgb * pow(ring_profile, 4.0) * 1.2;
	// Fine high-speed streaks (burn bright into bloom threshold > 1.2)
	final_color += color_streak.rgb * fine_streaks * 2.2;
	// Mid harmonic pulses
	final_color += color_rib_cyan.rgb * mid_pulse * 0.85;
	
	// Vanishing point center depth glow
	float center_depth_glow = exp(-r * 6.0) * 0.85;
	final_color += mix(color_rib_magenta.rgb, color_rib_cyan.rgb, sin(t * 2.0) * 0.5 + 0.5) * center_depth_glow;
	
	// Radial attenuation at outer perimeter to keep screen borders crisp
	float border_vignette = smoothstep(0.95, 0.65, r);
	
	ALBEDO = final_color * intensity * border_vignette;
}
