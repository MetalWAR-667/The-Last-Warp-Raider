shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

// ==============================================================================
// STAGE 2 — SPACE-TIME DISTORTION & GRAVITATIONAL SHEAR SHADER
// Longitudinal space-time shear filaments, gravitational vortex tension,
// and distorted nebular energy streams passing through depth.
// ==============================================================================

uniform float time_scale : hint_range(0.0, 3.0) = 0.8;
uniform float intensity : hint_range(0.0, 2.5) = 0.85;
uniform float distortion_amount : hint_range(0.0, 2.0) = 1.0;
uniform vec2 vortex_center = vec2(0.55, 0.45); // Aligned toward looming planet
uniform vec4 color_shear_violet : source_color = vec4(0.35, 0.1, 0.75, 1.0);  // Deep gravitational violet
uniform vec4 color_stream_cyan : source_color = vec4(0.1, 1.2, 2.2, 1.0);     // Electric cyan shear line
uniform vec4 color_tension_amber : source_color = vec4(1.8, 0.7, 0.1, 1.0);   // Volcanic energy tension

// Fast noise
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * time_scale;
	
	vec2 to_vortex = uv - vortex_center;
	float dist = length(to_vortex);
	float angle = atan(to_vortex.y, to_vortex.x);
	
	// Gravitational spiral / vortex shear
	// Space twisting around the looming planetary mass
	float spiral_angle = angle + (1.2 / (dist + 0.15)) * distortion_amount * 0.45 - t * 1.5;
	float radial_stream = log(dist + 0.05) * 4.0 - t * 3.5;
	
	// Longitudinal energy shear filaments
	float filament_a = sin(spiral_angle * 8.0 + radial_stream * 0.5);
	float filament_b = cos(spiral_angle * 14.0 - radial_stream * 1.2 + t * 2.0);
	
	float shear_lines = pow(smoothstep(0.45, 0.95, filament_a), 3.0);
	float fine_strands = pow(smoothstep(0.55, 0.98, filament_b), 4.0);
	
	// Gravitational horizon pulse
	float horizon_corona = exp(-dist * 3.2) * smoothstep(0.05, 0.25, dist);
	
	// Color synthesis
	vec3 col = color_shear_violet.rgb * (shear_lines * 0.9 + horizon_corona * 1.2);
	col += color_stream_cyan.rgb * fine_strands * 1.6 * distortion_amount;
	col += color_tension_amber.rgb * pow(shear_lines, 4.0) * 0.7;
	
	// Center combat core clearance (keeps player aim space readable)
	vec2 screen_center = (UV - vec2(0.5)) * 1.6;
	float combat_clearance = smoothstep(0.08, 0.6, length(screen_center));
	float border_vignette = smoothstep(1.05, 0.7, length(screen_center));
	
	ALBEDO = col * intensity * combat_clearance * border_vignette;
}
