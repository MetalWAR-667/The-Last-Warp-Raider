shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

// ==============================================================================
// STAGE 1 — DEEP SPACE NEBULA & COSMIC DUST
// Procedural multi-octave FBM noise with domain warping and dark negative space.
// ==============================================================================

uniform float time_scale : hint_range(0.0, 2.0) = 0.25;
uniform float intensity : hint_range(0.0, 2.0) = 0.65;
uniform vec4 color_deep : source_color = vec4(0.015, 0.03, 0.08, 1.0);     // Deep midnight navy
uniform vec4 color_indigo : source_color = vec4(0.08, 0.04, 0.22, 1.0);   // Dark cosmic indigo
uniform vec4 color_filament : source_color = vec4(0.12, 0.55, 0.95, 1.0); // Subtle glowing electric cyan
uniform vec4 color_accent : source_color = vec4(0.55, 0.15, 0.85, 1.0);   // Soft magenta accent
uniform float warp_strength : hint_range(0.0, 2.0) = 0.6;
uniform float dust_scale : hint_range(0.1, 10.0) = 1.8;

// Cheap 2D pseudo-random hash
vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

// Simplex/Gradient Noise 2D
float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(dot(hash2(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0)),
		    dot(hash2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x),
		mix(dot(hash2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)),
		    dot(hash2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u.x),
		u.y
	);
}

// 4-octave Fractional Brownian Motion
float fbm(vec2 p) {
	float val = 0.0;
	float amp = 0.5;
	float freq = 1.0;
	for (int i = 0; i < 4; i++) {
		val += amp * noise2d(p * freq);
		freq *= 2.1;
		amp *= 0.48;
	}
	return val;
}

void vertex() {
	// Fullscreen / Quad alignment
}

void fragment() {
	vec2 uv = UV * dust_scale;
	float t = TIME * time_scale;
	
	// Domain warping for fluid cosmic tendrils
	vec2 q = vec2(fbm(uv + vec2(0.0, t * 0.15)), fbm(uv + vec2(5.2, 1.3 - t * 0.1)));
	vec2 r = vec2(fbm(uv + 4.0 * q + vec2(1.7, 9.2 + t * 0.1)), fbm(uv + 4.0 * q + vec2(8.3, 2.8 - t * 0.12)));
	
	float f = fbm(uv + warp_strength * r);
	
	// Contrast curve preserving deep dark voids for gameplay readability
	float mask = smoothstep(-0.25, 0.65, f);
	float filament_mask = pow(smoothstep(0.2, 0.85, f), 2.5);
	float accent_mask = pow(smoothstep(0.35, 0.9, fbm(uv * 1.5 + r)), 3.0);
	
	vec3 col = mix(color_deep.rgb, color_indigo.rgb, mask * 0.8);
	col += color_filament.rgb * filament_mask * 0.7;
	col += color_accent.rgb * accent_mask * 0.45;
	
	// Soft vignette to keep center combat zone exceptionally clear
	vec2 center_dist = (UV - vec2(0.5)) * 1.8;
	float vignette = clamp(1.0 - dot(center_dist, center_dist) * 0.35, 0.0, 1.0);
	
	ALBEDO = col * intensity * vignette;
}
