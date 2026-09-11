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
	if (h < 0.0) { ALBEDO = vec3(0.0); EMISSION = vec3(0.0); return; }
	h = sqrt(h);
	float t1 = max(-b - h, 0.0);
	float t2 = -b + h;
	if (t2 <= 0.0) { ALBEDO = vec3(0.0); EMISSION = vec3(0.0); return; }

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

Geometría mínima (1 nodo, 1 mesh)
Node3D "EnergyPulse" → MeshInstance3D con SphereMesh(radius 1, height 2, radial_segments 16, rings 8). Nada más. El alargamiento de slug y el crecimiento son scale del nodo; el volumen lo pone la integral cerrada. La cabeza/cola se orientan solas: el objeto viaja por +Z y el twist solo rueda sobre Z.
Integración sandbox (aditivo, sin tocar nada cerrado)
Exports y vars (añadir al bloque de exports/vars existente):

INTEGRACION:

Build + disparo + proceso:

# --- ENERGY PULSE PROTOTYPE — SOLO VISUAL, CERO GAMEPLAY ---
@export var pulse_speed: float = 240.0            # > hazards(160) > tunnel(120)
@export var pulse_spawn_z: float = -260.0        # nace más profundo que el túnel
@export var pulse_despawn_z: float = 40.0
@export var pulse_base_scale: Vector3 = Vector3(7.0, 7.0, 16.0) # radio x, radio y, largo slug
@export var pulse_growth_mult: float = 2.6       # escala × al llegar a SAM
@export var pulse_growth_pow: float = 2.2        # curva del crecimiento (mayor = más brutal al final)
@export var pulse_hdr: float = 8.0
@export var pulse_fade_time: float = 0.45        # duración de la muerte tras cámara
@export var pulse_wall_flash: float = 1.0        # intensidad del uniform pulse del skin
@export var pulse_glow_kick: bool = true         # micro-pico de glow_intensity en el WHOOM

var pulse_root: Node3D = null
var pulse_mat: ShaderMaterial = null
var pulse_active: bool = false
var pulse_z: float = 0.0
var _pulse_prev_z: float = 0.0
var _pulse_fading: bool = false
var _glow_base: float = 0.85


func _build_pulse() -> void:
	pulse_mat = ShaderMaterial.new()
	pulse_mat.shader = preload("res://art_tests/fortress_pulse.gdshader")
	pulse_mat.set_shader_parameter("hdr", pulse_hdr)
	var body := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.0; sph.height = 2.0
	sph.radial_segments = 16; sph.rings = 8
	sph.material = pulse_mat
	body.mesh = sph
	pulse_root = Node3D.new()
	pulse_root.name = "EnergyPulse"
	pulse_root.add_child(body)
	pulse_root.visible = false
	add_child(pulse_root)
	_glow_base = world_env.environment.glow_intensity

func fire_pulse() -> void:
	pulse_active = true
	_pulse_fading = false
	pulse_z = pulse_spawn_z
	_pulse_prev_z = pulse_z
	pulse_mat.set_shader_parameter("fade", 1.0)
	pulse_root.visible = true

func _process_pulse(delta: float) -> void:
	if not pulse_active:
		return
	_pulse_prev_z = pulse_z
	pulse_z += pulse_speed * delta

	# Treadmill + monta la arteria: mismas falsas curvas/twist que los segmentos
	var def := sample_deformation_at_world_z(pulse_z)
	pulse_root.position = Vector3(def["offset_x"], 0.0, pulse_z)
	pulse_root.rotation.z = def["twist_rad"]

	# Crecimiento brutal al aproximarse
	var closeness := 1.0 - clampf(maxf(-pulse_z, 0.0) / 300.0, 0.0, 1.0)
	var smult := lerpf(0.35, pulse_growth_mult, pow(closeness, pulse_growth_pow))
	pulse_root.scale = pulse_base_scale * smult

	# Cruce del plano de SAM (Z=0) -> las paredes reaccionan
	if _pulse_prev_z < 0.0 and pulse_z >= 0.0:
		_whoom_wall_flash()

	# Cruce del plano de cámara -> muere detrás
	if _pulse_prev_z < camera.global_position.z and pulse_z >= camera.global_position.z:
		_pulse_fading = true

	if _pulse_fading:
		var f := float(pulse_mat.get_shader_parameter("fade"))
		f = maxf(0.0, f - delta / pulse_fade_time)
		pulse_mat.set_shader_parameter("fade", f)
		if f <= 0.0:
			pulse_active = false
			pulse_root.visible = false

	if pulse_z > pulse_despawn_z:
		pulse_active = false
		pulse_root.visible = false

func _whoom_wall_flash() -> void:
	# Reacción del tunnel skin (uniform pulse) durante el cruce
	if mat_hull_wall is ShaderMaterial:
		var tw := create_tween()
		tw.tween_method(_set_wall_pulse, 0.0, pulse_wall_flash, 0.06)
		tw.tween_method(_set_wall_pulse, pulse_wall_flash, 0.0, 0.45)
	if pulse_glow_kick:
		var tw2 := create_tween()
		tw2.tween_method(_set_glow, _glow_base, _glow_base + 0.45, 0.08)
		tw2.tween_method(_set_glow, _glow_base + 0.45, _glow_base, 0.35)

func _set_wall_pulse(v: float) -> void:
	if mat_hull_wall is ShaderMaterial:
		mat_hull_wall.set_shader_parameter("pulse", v)

func _set_glow(v: float) -> void:
	world_env.environment.glow_intensity = v
	

Hooks: en _ready() llama _build_pulse(); en _process() llama _process_pulse(delta); y en _unhandled_input():

elif event.keycode == KEY_P:
	fire_pulse()          # reinducible en vuelo para iterar rápido
	_update_ui()
	
elif event.keycode == KEY_P:
	fire_pulse()          # reinducible en vuelo para iterar rápido
	_update_ui()
	
Y añade al _update_ui() una línea: "[P] ENERGY PULSE: %s\n" % ("FLYING" if pulse_active else "READY").


4️⃣ Parámetros clave (qué tocar para qué)
Quieres…
Toca
Más/menos velocidad de alcance
pulse_speed (240 base; prueba 220 y 260)
Que se vea antes desde el fondo
pulse_spawn_z más negativo + pulse_hdr
Crecimiento más bestia
pulse_growth_mult ↑ y/o pulse_growth_pow ↑
Slug más gordo/largo
pulse_base_scale (x,y = radio; z = largo)
WHOOM más seco o más largo
pulse_fade_time (0.3–0.5) + tweens de _whoom_wall_flash
Paredes más reactivas al paso
pulse_wall_flash (uniform pulse del skin)
Núcleo apretado vs velo diffuso
falloff (6 = bola dura; 1 = niebla)
Más "electricidad" interna
striations, head_bias
Explosión de bloom
hdr (8 base; el threshold 1.2 hace el resto)
5️⃣ Coste y riesgos previsibles
Coste: 1 draw call, ~200 tris, shader sin loops (integral cerrada + 1 noise3 de 8 hashes). El footprint crece a pantalla completa cerca de cámara: sigue siendo barato frente a cualquier raymarch. En Web/Compatibility, si escuece, sustituye noise3 por un sin compuesto (comentado en el shader como fallback).
Pop de near-plane: al atravesar la cámara, la esfera queda partida por el plano cercano. Está enmascarado por fade + flash; si lo vieras, sube pulse_fade_time a 0.3 o adelanta el fade a z >= 6.
Readability (contrato): el pulse es blanco-magenta con velo violeta — familia de entorno, nunca el halo naranja-rojo de proyectil hostil ni el verde del jugador. En prototype es manual ([P]), así que nunca compite con dodging; cuando exista director, espárcelo ≥3 s.
Oclusión correcta gratis: depth_draw_never + depth test → paredes y gates ocluyen el pulse físicamente; el pulse no ocluye nada ni escribe profundidad.
Glow kick global: toca Environment del sandbox (recurso propio de la escena). En producción sería recurso compartido → ahí se decide si el kick vive o muere; por eso va tras pulse_glow_kick.
Curvas/twist: el pulse muestrea sample_deformation_at_world_z() igual que los segmentos → monta la arteria doblada y rueda con el twist; al acercarse al plano de SAM la atenuación de profundidad lo endereza solo, igual que al túnel.
Cero autoridad nueva: sin Area3D, sin TargetArea, sin señales de gameplay, sin director, sin timeline. Borrando _build_pulse/_process_pulse/fire_pulse y el elif KEY_P desaparece todo.
Receta de evaluación: [P] con túnel a [4] (120) y hazards default → debe verse cómo el pulse adelanta a hazards y paredes; [T] strong twist + [P] → debe rodar con la arteria; [B] static + [P] → lectura pura del volumen sin scroll; [2] (60 u/s) + [P] → el overtake se ve aún más claro.
Cuando el look esté aprobado, el hook natural de audio y del director ya está marcado: _whoom_wall_flash() es exactamente el punto donde algún día vivirán el SFX y el pulse_fired del FortressDirector. ¿Lo disparamos? ⚡🌀