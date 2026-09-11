shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;

// ==============================================================================
// PORTED REFERENCE: Shadertoy-style "tanh" kaleidoscopic mirror-box raymarch.
// Ported 1:1 from the GLSL mainImage() reference snippet (fixed 100-iteration
// accumulation, no distance-field break condition) into Godot's spatial
// fragment stage. iResolution -> SCREEN_PIXEL_SIZE, iTime -> TIME,
// fragCoord -> FRAGCOORD.xy.
// ==============================================================================

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 iRes = VIEWPORT_SIZE;
	vec2 I = FRAGCOORD.xy;
	float t = TIME * 0.8;

	vec4 O = vec4(0.0);
	float d = 0.0;
	float s = 0.0;
	float m = 0.0;
	vec3 p, q, z, k;
	vec4 c = vec4(1.0, 2.0, 3.0, 0.0);

	for (float i = 1.0; i <= 100.0; i += 1.0) {
		z = normalize(vec3(I + I, 0.0) - vec3(iRes.x, iRes.y, iRes.y));
		p = d * z;
		m = length(abs(z.xy) + sin(t + t) + 0.01 * length(p - z));

		q = abs(z);
		q /= max(q.x, q.y);
		k = q;

		q.z += t;
		p.z -= t;

		s = 0.012 + 0.07 * abs(mix(cos(dot(sin(round(p / 0.9)).yzx, cos(ceil(q / 0.3)))), length(k), 0.1) - i / 100.0);
		d += s;

		O += sin(0.1 * c + i * 0.4) / s + c * 0.05 / m;
	}

	O = tanh(O * O * abs(c / dot(cos(t + p), vec3(5.0))) / 80000.0);

	ALBEDO = clamp(O.rgb, vec3(0.0), vec3(4.0));
}
