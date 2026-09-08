shader_type canvas_item;

// =====================================================
//  VORTEX TUNNEL — túnel espiral con colores vívidos
//  Núcleo púrpura marmoleado + anillo eléctrico cian
//  + chispas naranjas. 100% procedural por píxel.
//  Godot 4 (en Godot 3 cambia source_color por hint_color)
// =====================================================

uniform float speed : hint_range(0.0, 3.0) = 0.6;
uniform float swirl : hint_range(0.0, 8.0) = 2.6;
uniform float ring_radius : hint_range(0.1, 1.2) = 0.62;
uniform vec4 purple_col : source_color = vec4(0.42, 0.16, 0.85, 1.0);
uniform vec4 cyan_col   : source_color = vec4(0.15, 0.85, 1.00, 1.0);
uniform vec4 orange_col : source_color = vec4(1.00, 0.55, 0.15, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
			   u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 uv  = (FRAGCOORD.xy - 0.5 * res) / res.y;  // coords centradas
	float t  = TIME * speed;

	float r = length(uv);
	float a = atan(uv.y, uv.x);

	// ---- mapeo de túnel: profundidad = 1/r ----
	float depth = 1.0 / (r + 0.12);
	// espiral logarítmica que gira con el tiempo
	float sp = a + swirl * log(r + 0.15) - t * 0.9;

	// ---- núcleo: mármol púrpura arremolinado ----
	vec2 mp = vec2(sp * 1.3, r * 4.0 - t * 0.35);
	float warp = fbm(mp * 1.7 + t * 0.12);          // domain warping
	float marble = fbm(mp * 2.2 + warp * 1.6);
	float body = smoothstep(0.75, 0.15, r);         // máscara del núcleo
	vec3 col = purple_col.rgb * (0.18 + 1.15 * marble) * body;
	// brazos espirales brillantes
	float arms = smoothstep(0.35, 0.9, sin(sp * 2.0 + marble * 4.0) * 0.5 + 0.5);
	col += purple_col.rgb * arms * 0.55 * body;
	col += purple_col.rgb * 0.35 * exp(-r * 5.0);   // brillo central

	// ---- paredes del túnel (pulso de profundidad) ----
	float wall = smoothstep(0.15, 0.6, r) * smoothstep(0.95, 0.6, r);
	col += mix(purple_col.rgb, cyan_col.rgb, 0.6) * wall * 0.18
		 * (0.5 + 0.5 * sin(depth * 3.0 - t * 2.0));

	// ---- anillo eléctrico cian ----
	float rr = ring_radius
			 + 0.05 * sin(a * 5.0 + t * 1.6)
			 + 0.06 * (fbm(vec2(a * 2.5, t * 0.7)) - 0.5);
	float ring = exp(-abs(r - rr) * 20.0);
	float flick = 0.65 + 0.7 * noise(vec2(a * 9.0 - t * 3.5, t * 2.0));
	col += cyan_col.rgb * ring * flick * 2.4;        // halo cian
	col += vec3(1.0) * pow(ring, 3.0) * flick * 1.2; // filamento blanco
	col += cyan_col.rgb * exp(-abs(r - rr - 0.14) * 7.0) * 0.30 * flick;

	// ---- chispas naranjas en el borde ----
	float sf = noise(vec2(a * 16.0, depth * 2.5 - t * 2.2));
	float sparks = smoothstep(0.70, 0.95, sf)
				 * smoothstep(0.55, 0.80, r)
				 * (1.0 - smoothstep(0.95, 1.35, r));
	col += orange_col.rgb * sparks * 1.8;
	// brasas difusas
	col += orange_col.rgb * 0.25 * exp(-abs(r - rr - 0.28) * 5.0)
		 * smoothstep(0.4, 0.9, noise(vec2(a * 6.0 + t, t * 0.5)));

	// ---- polvo de partículas ----
	float dust = smoothstep(0.88, 0.99, noise(uv * 55.0 + t * 0.8));
	vec3 dust_col = mix(cyan_col.rgb, orange_col.rgb, step(0.5, noise(uv * 6.0)));
	col += dust_col * dust * 0.7 * smoothstep(0.35, 0.9, r);

	// ---- viñeta a negro ----
	col *= 1.0 - smoothstep(0.85, 1.45, r);

	// ---- realce vívido (tonemap suave + gamma) ----
	col = col / (1.0 + col * 0.35);
	col = pow(col, vec3(0.85));

	COLOR = vec4(col, 1.0);
}