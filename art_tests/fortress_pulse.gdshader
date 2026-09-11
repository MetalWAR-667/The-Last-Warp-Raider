shader_type spatial;
render_mode blend_add, cull_front, depth_draw_never;
// additivo HDR, no escribe profundidad, oclusión correcta contra paredes/hazards.

varying vec3 v_obj;

uniform vec4 color_veil : source_color = vec4(0.45, 0.10, 0.90, 1.0); // velo violeta (familia entorno)
uniform vec4 color_mid  : source_color = vec4(1.00, 0.25, 0.80, 1.0); // cuerpo magenta
uniform vec4 color_core : source_color = vec4(1.00, 0.85, 1.00, 1.0); // núcleo blanco-magenta
uniform float hdr : hint_range(0.1, 30.0) = 8.0;          // pico HDR (bloom threshold 1.2)
uniform float fade : hint_range(0.0, 1.0) = 1.0;          // muerte tras cruzar cámara (script)
uniform float falloff : hint_range(0.5, 6.0) = 2.2;       // alto = núcleo apretado, velo apagado
uniform float striations : hint_range(0.0, 2.0) = 0.8;    // bandas eléctricas internas
uniform float head_bias : hint_range(0.0, 2.0) = 0.9;     // brillo cabeza vs cola

float hash13(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) { // 1 octava, sin loops
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash13(i), hash13(i+vec3(1,0,0)), f.x),
				   mix(hash13(i+vec3(0,1,0)), hash13(i+vec3(1,1,0)), f.x), f.y),
			   mix(mix(hash13(i+vec3(0,0,1)), hash13(i+vec3(1,0,1)), f.x),
				   mix(hash13(i+vec3(0,1,1)), hash13(i+vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() { v_obj = VERTEX; } // esfera unidad en espacio de objeto

void fragment() {
	vec3 cam_w = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 ro = (inverse(MODEL_MATRIX) * vec4(cam_w, 1.0)).xyz;
	vec3 rd = normalize(v_obj - ro);

	// cuerda analítica contra la esfera unidad (sin march)
	float b = dot(rd, ro);
	float c = dot(ro, ro) - 1.0;
	float h = b * b - c;
	if (h < 0.0) {
		ALBEDO = vec3(0.0);
		EMISSION = vec3(0.0);
	} else {
		h = sqrt(h);
		float t1 = max(-b - h, 0.0);
		float t2 = -b + h;
		if (t2 <= 0.0) {
			ALBEDO = vec3(0.0);
			EMISSION = vec3(0.0);
		} else {
			// integral cerrada de densidad homogénea (IQ): volumen gratis
			float i1 = -(c * t1 + b * t1 * t1 + t1 * t1 * t1 / 3.0);
			float i2 = -(c * t2 + b * t2 * t2 + t2 * t2 * t2 / 3.0);
			float dens = (i2 - i1) * 0.75;

			vec3 mid = ro + rd * (t1 + t2) * 0.5;

			// cabeza (+Z = dirección de viaje) más caliente que la cola
			float head = clamp(mid.z * 0.5 + 0.5, 0.0, 1.0);
			float hw = mix(1.0, 0.3 + 0.7 * head, head_bias);

			// striations barriendo hacia la cola = descarga fluyendo hacia delante
			float stri = 0.75 + striations * 0.5
					   * sin(mid.z * 9.0 + TIME * 26.0) * sin(mid.x * 5.0 - TIME * 11.0);
			float n = noise3(mid * 3.0 + vec3(0.0, 0.0, -TIME * 6.0));

			float d = clamp(dens * 0.55, 0.0, 1.0);
			float lum = pow(d, falloff * 0.5);

			vec3 col = mix(color_veil.rgb, color_mid.rgb, smoothstep(0.15, 0.60, lum));
			col = mix(col, color_core.rgb, smoothstep(0.60, 0.95, lum));
			col *= hw * stri * (0.7 + 0.6 * n);
			col *= hdr * fade;

			ALBEDO = vec3(0.0);
			EMISSION = col; // blend_add hace el resto
		}
	}
}
