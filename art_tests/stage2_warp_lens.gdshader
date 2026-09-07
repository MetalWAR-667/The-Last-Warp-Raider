shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

// ==============================================================================
// STAGE 2 — DISTORTED APPROACH BACKGROUND SHADER
// Gravitational space-time distortion ripples, chromatic dispersion waves,
// energetic approach bands.
// ==============================================================================

uniform float time_scale : hint_range(0.0, 3.0) = 0.6;
uniform float intensity : hint_range(0.0, 2.0) = 0.8;
uniform float distortion_strength : hint_range(0.0, 2.0) = 0.75;
uniform vec2 lens_center = vec2(0.65, 0.42); // Offset towards approaching planet
uniform vec4 color_core_wave : source_color = vec4(0.2, 0.1, 0.45, 1.0);     // Deep violet warp ripple
uniform vec4 color_energy_arc : source_color = vec4(0.15, 0.85, 1.2, 1.0);    // Electric cyan wave crest
uniform vec4 color_pulse_amber : source_color = vec4(0.85, 0.45, 0.1, 1.0);   // Approaching amber/orange tension

void fragment() {
	vec2 uv = UV;
	float t = TIME * time_scale;
	
	// Vector from lens center
	vec2 to_center = uv - lens_center;
	float dist = length(to_center);
	float angle = atan(to_center.y, to_center.x);
	
	// Gravitational wave ripples propagating inward/outward
	float wave1 = sin(dist * 24.0 - t * 4.5 + angle * 2.0);
	float wave2 = sin(dist * 48.0 + t * 2.5 - angle * 3.0);
	float combined_wave = wave1 * 0.65 + wave2 * 0.35;
	
	// Chromatic ripple split
	float crest = smoothstep(0.4, 0.95, combined_wave);
	float sharp_arc = pow(smoothstep(0.7, 0.98, sin(dist * 18.0 - t * 3.0)), 4.0);
	
	// Energy concentration around distorted destination horizon
	float horizon_glow = exp(-dist * 2.8) * 0.9;
	
	// Wave color synthesis
	vec3 col = color_core_wave.rgb * (crest * 0.8 + horizon_glow * 0.5);
	col += color_energy_arc.rgb * sharp_arc * distortion_strength * 0.9;
	col += color_pulse_amber.rgb * pow(crest, 3.0) * 0.35;
	
	// Center clear zone protection for reticle
	vec2 screen_center = (UV - vec2(0.5)) * 1.5;
	float center_mask = smoothstep(0.08, 0.65, length(screen_center));
	
	ALBEDO = col * intensity * center_mask;
}
