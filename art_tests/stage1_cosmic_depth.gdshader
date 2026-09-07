shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

// ==============================================================================
// STAGE 1 — FORWARD COSMIC DEPTH VOLUMETRIC LAYER
// Multi-layer spatial dust/filament slices passing through depth
// ==============================================================================

uniform float time_scale : hint_range(0.0, 2.0) = 0.3;
uniform float intensity : hint_range(0.0, 2.0) = 0.55;
uniform float layer_depth : hint_range(10.0, 200.0) = 80.0;
uniform vec4 color_primary : source_color = vec4(0.05, 0.08, 0.22, 1.0);    // Deep indigo/navy
uniform vec4 color_filament : source_color = vec4(0.12, 0.55, 0.95, 1.0);   // Electric cyan filament
uniform vec4 color_warmth : source_color = vec4(0.45, 0.15, 0.35, 1.0);     // Subtle violet/magenta wisp
uniform vec2 drift_velocity = vec2(0.02, 0.01);

// Fast 2D hash
vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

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

float fbm3(vec2 p) {
	float val = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		val += amp * noise2d(p);
		p *= 2.15;
		amp *= 0.45;
	}
	return val;
}

void fragment() {
	vec2 uv = UV * 2.2;
	float t = TIME * time_scale;
	
	// Slow organic cosmic drift
	vec2 drift = drift_velocity * t;
	
	// Domain warp for fluid cosmic wisps
	vec2 q = vec2(fbm3(uv + drift), fbm3(uv + vec2(3.1, 1.7) - drift));
	float n = fbm3(uv + 1.6 * q + drift);
	
	// High threshold to preserve 70%+ pitch black negative space
	float cloud = smoothstep(0.12, 0.75, n);
	float filaments = pow(smoothstep(0.35, 0.85, n), 2.8);
	
	vec3 col = color_primary.rgb * cloud * 0.7;
	col += color_filament.rgb * filaments * 0.9;
	col += color_warmth.rgb * pow(cloud, 3.0) * 0.4;
	
	// Radial fade at edges & center combat clearance
	vec2 center_p = (UV - vec2(0.5)) * 1.8;
	float combat_clearance = smoothstep(0.05, 0.55, length(center_p));
	float border_vignette = smoothstep(1.0, 0.65, length(center_p));
	
	ALBEDO = col * intensity * combat_clearance * border_vignette;
}
