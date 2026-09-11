shader_type spatial;
render_mode cull_front; // estamos dentro del tubo (igual que el material original)

// =====================================================
//  FORTRESS TUNNEL SKIN — arteria / conducto energético
//  UV-locked: el patrón viaja con los segmentos (scroll,
//  reciclaje, falsas curvas y twist son transformaciones
//  de nodo; el shader es agnóstico a ellas).
//  Periódico por segmento: sin costuras en el reciclaje.
//  Sin raymarch, sin screen-space: Forward+ friendly.
// =====================================================

uniform vec4 color_base  : source_color = vec4(0.020, 0.016, 0.045, 1.0); // negro-violeta casi muerto
uniform vec4 color_seam  : source_color = vec4(0.85, 0.15, 1.00, 1.0);    // juntas estructurales magenta
uniform vec4 color_vein  : source_color = vec4(0.10, 0.75, 0.95, 1.0);    // cian muted (familia entorno)
uniform vec4 color_glyph : source_color = vec4(1.00, 0.25, 0.75, 1.0);    // glifos alien rosa-magenta
uniform vec4 color_core  : source_color = vec4(1.00, 0.60, 1.00, 1.0);    // WHOOM (dormido, para el director)

uniform float panels_x : hint_range(8.0, 48.0) = 24.0;  // columnas en circunferencia
uniform float panels_y : hint_range(1.0, 6.0)  = 2.0;   // filas POR SEGMENTO (entero => sin costuras)
uniform float vein_flow : hint_range(0.0, 8.0) = 2.2;   // slip interno = "fluido vivo"
uniform float glyph_rate : hint_range(0.0, 4.0) = 0.8;
uniform float hdr : hint_range(0.0, 8.0) = 2.2;         // por encima del glow_threshold 1.2
uniform float fade_start : hint_range(10.0, 200.0) = 60.0;  // anti-strobe a 120 u/s
uniform float fade_end   : hint_range(20.0, 300.0) = 140.0;

// Dormidos hoy, listos para el FortressDirector mañana (coste cero)
uniform float pulse : hint_range(0.0, 1.0) = 0.0;  // WHOOM al cruzarte un pulso
uniform float alarm : hint_range(0.0, 1.0) = 0.0;  // escape / core inestable

float hash21(vec2 p) {
	p = fract(p * vec2(127.137, 311.711));
	p += dot(p, p + 34.527);
	return fract(p.x * p.y);
}

void fragment() {
	float ang = UV.x;   // 0..1 alrededor
	float lon = UV.y;   // 0..1 longitudinal del segmento (periódico)

	// --- panelado procedural (rejilla entera => continuo en reciclaje y en circunferencia) ---
	vec2 g = vec2(ang * panels_x, lon * panels_y);
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float ed = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float seam  = 1.0 - smoothstep(0.0, 0.045, ed);                              // junta estructural
	float frame = smoothstep(0.10, 0.13, ed) * (1.0 - smoothstep(0.16, 0.19, ed)); // bisel interior

	// --- glifos alien parpadeantes (dispersos, prioridad baja) ---
	vec2 sg = floor(f * 5.0);
	vec2 sf = fract(f * 5.0) - 0.5;
	float on = step(0.82, hash21(cell * 7.13 + sg + floor(TIME * glyph_rate)));
	float glyph = smoothstep(0.38, 0.26, abs(sf.x) + abs(sf.y)) * on * step(0.45, hash21(cell.yx));

	// --- venas helicoidales de energía (ciclos enteros => sin costuras) ---
	float v1 = pow(0.5 + 0.5 * sin(TAU * (ang * 3.0 + lon * panels_y) - TIME * vein_flow), 6.0);
	float v2 = pow(0.5 + 0.5 * sin(TAU * (ang * -2.0 + lon * panels_y * 2.0) + TIME * vein_flow * 0.7), 8.0);

	// --- peristalsis: latido de arteria recorriendo el conducto ---
	float heart = pow(0.5 + 0.5 * sin(TAU * lon * panels_y - TIME * 2.4), 3.0);

	// --- profundidad: fresnel rasante (independiente de deformaciones) ---
	float fr = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);

	// --- anti-strobe: el detalle fino muere con la distancia ---
	float fade = 1.0 - smoothstep(fade_start, fade_end, length(VERTEX));

	vec3 seam_col = mix(color_seam.rgb, vec3(1.0, 0.10, 0.30), alarm);
	vec3 vein_col = mix(color_vein.rgb, vec3(1.0, 0.25, 0.45), alarm);

	vec3 emis = seam_col * (seam * 0.9 + frame * 0.35) * (0.65 + 0.7 * heart)
	          + color_glyph.rgb * glyph * 0.85 * fade
	          + vein_col * (v1 * 0.9 + v2 * 0.55) * fade
	          + vein_col * fr * 0.55;

	emis = mix(emis, color_core.rgb * 2.0, pulse);   // WHOOM futuro, sin reeditar shader

	ALBEDO = color_base.rgb * (0.7 + 0.6 * hash21(cell)); // variación sutil de panel bajo la luz
	EMISSION = emis * hdr;
	ROUGHNESS = 0.35;
	METALLIC = 0.55;
}


INTEGRACION:


func _init_materials() -> void:
	# HULL → skin alienígena (el render_mode cull_front ya vive en el shader)
	mat_hull_wall = ShaderMaterial.new()
	mat_hull_wall.shader = preload("res://art_tests/fortress_tunnel_skin.gdshader")

	# Re-color de emisivos ESTRUCTURALES (solo colores, mismo patrón de uso)
	mat_emissive_cyan.albedo_color = Color(0.10, 1.10, 1.70)   # cian muted HDR (antes 0, 2.2, 2.8)
	mat_emissive_green.albedo_color = Color(1.50, 0.22, 1.80)  # violeta-magenta (antes VERDE)

	# ...resto idéntico (mat_obstacle_body, hazards red/amber/yellow SIN TOCAR)
	
	Opcional: oscurece mat_obstacle_body.albedo_color a Color(0.03, 0.025, 0.05) para que torus/vigas sean "chitin negro" y el bloom lo dibuje todo.
	
	
	🎨 Por qué estos colores (Gameplay Contrast Contract)
Elemento
Antes
Ahora
Motivo
Hull
gris-azulado 0.04
negro-violeta + panelado
"base oscura", familia entorno
Ribs pares / trims
cian brillante
cian muted HDR
entorno permitido, por debajo de la prioridad del fuego del jugador
Ribs impares / trims ⅓
verde fósforo
violeta-magenta
el verde es familia de fuego del jugador → fuera del entorno
Juntas/venas/glifos
—
magenta / cian muted / rosa
familias de entorno autorizadas (violeta, cian restrained)
Strips de hazards
rojo/ámbar/amarillo
intactos
telegrafs de gameplay: no se tocan nunca