ver 1:
shader_type spatial;
render_mode unshaded, cull_disabled, diffuse_buried_disabled;

// =====================================================
// ENERGY RIBBON — spatial HDR
// Núcleo luminoso + halo energético + chispas
// Fluye a lo largo de la U del mesh (longitudinal).
// Pensado para ribbons/cintas/tubos deformados.
// Salida HDR real para el bloom de WorldEnvironment.
// Godot 4.x (Forward+ o Forward Mobile)
// =====================================================

// --- paleta ---
uniform vec4 color_core : source_color = vec4(1.20, 0.55, 2.20, 1.0); // núcleo (permite >1 HDR)
uniform vec4 color_halo : source_color = vec4(0.25, 1.40, 2.00, 1.0); // halo cian
uniform vec4 color_sparks: source_color = vec4(3.00, 1.20, 0.35, 1.0); // chispas naranjas HDR

// --- flujo ---
uniform float speed : hint_range(0.0, 5.0) = 1.2; // velocidad del flujo longitudinal
uniform float flow_density : hint_range(0.5, 8.0) = 3.0; // cuántos "ciclos" caben en la U
uniform float pulse : hint_range(0.0, 3.0) = 0.8; // modulación de brillo en el tiempo
uniform float turbulence : hint_range(0.0, 2.0) = 0.6; // caos interno del plasma

// --- forma transversal (ancho del efecto sobre V) ---
uniform float core_width : hint_range(0.001, 0.5) = 0.06; // grosor del núcleo
uniform float halo_width : hint_range(0.01, 0.9) = 0.45; // grosor del halo (hasta aquí se desvanece)

// --- intensidad HDR ---
uniform float glow_power : hint_range(0.1, 6.0) = 1.8; // multiplicador del raymarch
uniform float hdr_intensity : hint_range(0.1, 20.0) = 6.0; // pico máximo del núcleo (>1 = bloom)
uniform float fresnel_boost : hint_range(0.0, 2.0) = 1.0; // refuerza halo visto de canto

const int STEPS = 48; // 48 pasos es un buen compromiso para spatial

float hash13(vec3 p) {
p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
p *= 17.0;
return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
vec3 i = floor(p);
vec3 f = fract(p);
f = ff(3.0 - 2.0*f);
float n000 = hash13(i + vec3(0,0,0));
float n100 = hash13(i + vec3(1,0,0));
float n010 = hash13(i + vec3(0,1,0));
float n110 = hash13(i + vec3(1,1,0));
float n001 = hash13(i + vec3(0,0,1));
float n101 = hash13(i + vec3(1,0,1));
float n011 = hash13(i + vec3(0,1,1));
float n111 = hash13(i + vec3(1,1,1));
return mix(
mix(mix(n000,n100,f.x), mix(n010,n110,f.x), f.y),
mix(mix(n001,n101,f.x), mix(n011,n111,f.x), f.y),
f.z
);
}

void fragment() {
// --- coordenadas locales del mesh ---
// U = eje longitudinal (fluye con el tiempo)
// V = eje transversal (centrado en 0)
float u = UV.x * flow_density;
float v = UV.y - 0.5;

float t = TIME * speed;
float pulse_t = 0.75 + pulse * 0.35 * sin(t * 1.7 + u * 0.8);

// --- máscara transversal: el efecto vive dentro del ribbon ---
float edge = abs(v);
// halo suave que cae a 0 fuera de halo_width
float halo_mask = smoothstep(halo_width, core_width * 0.5, edge);
// gaussiano estrecho para el núcleo brillante
float core_mask = exp(-(edge * edge) / (core_width * core_width * 0.5));

// --- raymarch volumétrico "aplastado" sobre la superficie ---
// tercera dimensión (w) = profundidad ficticia del plasma sobre la cinta
vec3 O = vec3(0.0);

for (int i = 0; i < STEPS; i++) {
    float fi = float(i) / float(STEPS);
    float w = fi * 1.6;  // profundidad 0..1.6

    // punto muestreado: U avanza con el tiempo y con la profundidad (perspectiva)
    vec3 p = vec3(
        u + t + w * 0.6,
        v * (1.0 + w * 0.8),
        w
    );

    // fold fractal (equivalente a tus round/ceil/abs)
    vec3 q = abs(fract(p * 0.5) - 0.5);
    // perturbación turbulenta para que no sea un patrón repetitivo
    float turb = turbulence * (noise3(p * 1.7 + t * 0.3) - 0.5);
    float m = length(q.xy) - 0.18 + 0.10 * sin(p.z * 4.0 + t * 1.3) + turb;

    // paleta dependiente de la profundidad: núcleo->halo, con chispas dispersas
    vec3 pal = mix(color_core.rgb, color_halo.rgb, smoothstep(0.10, 0.75, fi));
    float id = hash13(floor(p * 1.2));
    pal = mix(pal, color_sparks.rgb, step(0.94, id) * smoothstep(0.3, 0.9, fi));

    // contribución: brillo de superficie + halo volumétrico
    float surf = 0.015 / (0.008 + m * m * 35.0);
    float vol  = 0.025 / (0.1 + abs(m));
    O += pal * (surf + vol) * glow_power * 0.12;
}

// --- composición final ---
// el núcleo gaussiano inyecta el pico HDR que dispara el bloom
vec3 core_line = color_core.rgb * core_mask * hdr_intensity;
// el cuerpo del halo es lo acumulado por el raymarch
vec3 body = O * halo_mask * pulse_t;

vec3 col = core_line + body;

// --- fresnel: más brillo visto de canto, como plasma real ---
float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
col *= (1.0 + fresnel_boost * fres);

// NO aplicamos tonemap: queremos valores >1 para el bloom del WorldEnvironment.
// Solo recortamos negativos por seguridad.
col = max(col, vec3(0.0));

// albedo tenue para no competir con el emission (el objeto "es" luz)
ALBEDO   = col * 0.08;
EMISSION = col;           // <-- HDR real, el bloom hace el resto
ROUGHNESS = 0.4;

}

Cómo aplicarlo

Opción A — ShaderMaterial directo:

Crea un ShaderMaterial con este código.
Asígnalo al Material de tu MeshInstance3D (o al Material Override para mayor prioridad).
Funciona sobre cualquier mesh: PlaneMesh muy subdividido, QuadMesh, CSGPolygon3D a lo largo de un Path3D, ImmediateMesh construido como ribbon, o una tira de triángulos generada por código.

Opción B — NextPass en partícula de GPU: Para trails de GPUParticles3D usa el material de proceso + este shader como material_override del draw pass.

Ajuste del WorldEnvironment para que el HDR "explote" bien

Este shader entrega valores entre 0 y ~hdr_intensity (6–12) en el núcleo. Para que el bloom de Forward+ lo trate correctamente:

svg

Parámetro WorldEnvironment	Valor sugerido
environment.glow_enabled	true
environment.glow_intensity	0.8 – 1.2
environment.glow_strength	1.0
environment.glow_hdr_threshold	1.0
environment.glow_hdr_scale	2.0
environment.glow_hdr_luminance_cap	12.0
environment.glow_blend_mode	Add o SoftLight
environment.tonemap_mode	ACES (preserva bien los picos)
environment.tonemap_exposure	1.0
camera.attributes.dof_blur	opcional, para dreamy look

El truco está en hdr_threshold = 1.0 y color_core con componentes > 1.0 (por ejemplo vec4(1.2, 0.55, 2.2, 1.0)): todo lo que supere 1.0 entra al bloom, el resto queda nítido. Así el núcleo se "derrama" en halo luminoso y los bordes del ribbon permanecen definidos.

Guía rápida de parámetros
flow_density alto = muchas celdas de plasma a lo largo del ribbon (look "circuito"). Bajo = una sola onda larga (look "río de energía").
core_width muy pequeño (0.02–0.04) = hilo láser. Grande (0.12) = cinta ancha de plasma.
halo_width define hasta dónde llega el bloom geométrico antes de que el bloom real de WorldEnvironment lo amplíe.
turbulence rompe la regularidad del patrón: 0 = geométrico puro, 1.5 = plasma caótico.
fresnel_boost es clave en ribbons que giran sobre sí mismos: hace que cuando la cinta se ve de canto el halo se intensifique, reforzando la sensación volumétrica sin geometría real.
Geometrías que le sacan el mejor partido
Path3D + CSGPolygon3D con sección rectangular delgada: genera ribbons curvos perfectos con UVs limpias.
PlaneMesh de 2×N subdivisiones deformado en un vertex shader complementario o por código: ideal para cintas ondulantes.
ImmediateMesh reconstruido cada frame siguiendo un spline: cables de energía entre puntos.
Torus / hélice: la U se envuelve sola y obtienes anillos de energía infinitos.

Si luego quieres añadir chromatic aberration en post (vía CompositorEffect de Godot 4.3+) o un pase de distorsión de normales tipo "calor", dímelo y lo encadenamos sin tocar este shader. 🔥

VER 2:

shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx, unshaded;

// =====================================================
// ENERGY RIBBON - Spatial shader para Godot 4
// Efecto longitudinal con núcleo HDR, halo energético
// y pliegues fractales. Funciona sobre cualquier mesh
// curvado/deformado. Usa UVs del mesh, no SCREEN_UV.
// Compatible con bloom real de WorldEnvironment.
// =====================================================

uniform float speed : hint_range(0.0, 5.0) = 1.2;
uniform float flow_direction : hint_range(-1.0, 1.0) = 1.0; // 1 = +U, -1 = -U
uniform float core_width : hint_range(0.01, 0.5) = 0.12;
uniform float halo_width : hint_range(0.1, 1.0) = 0.35;
uniform float fractal_intensity : hint_range(0.0, 3.0) = 1.4;
uniform float energy_power : hint_range(0.5, 5.0) = 2.2;

uniform vec4 core_color : source_color = vec4(0.3, 0.9, 1.0, 1.0); // cian eléctrico
uniform vec4 halo_color : source_color = vec4(0.8, 0.2, 0.9, 1.0); // púrpura neón
uniform vec4 spark_color : source_color = vec4(1.0, 0.6, 0.1, 1.0); // naranja/brasas

const int FRACTAL_LAYERS = 8;

float hash11(float p) {
p = fract(p * 0.1031);
p *= p + 33.33;
p *= p + p;
return fract(p);
}

float noise1D(float x) {
float i = floor(x);
float f = fract(x);
float u = f * f * (3.0 - 2.0 * f);
return mix(hash11(i), hash11(i + 1.0), u);
}

// Pliegue fractal: similar a abs/fract del original, pero en 1D longitudinal
float fractal_fold(float x, float t) {
float v = 0.0;
float amp = 0.5;
float freq = 1.0;

for (int i = 0; i < FRACTAL_LAYERS; i++) {
	x = abs(x * freq + t * 0.3 * float(i + 1));
	x = fract(x) * 2.0 - 1.0;  // fold y reescalado
	v += amp * abs(x);
	amp *= 0.55;
	freq *= 1.8;
}
return v;

}

void fragment() {
// Coordenadas UV del mesh: U = longitudinal, V = transversal
vec2 uv = UV;
float t = TIME * speed * flow_direction;

// Desplazamiento longitudinal (flujo de energía)
float flow_u = uv.x + t * 0.5;

// Distancia al centro transversal (V = 0.5 es el centro del ribbon)
float dist_center = abs(uv.y - 0.5);

// ============================================
// NÚCLEO HDR: línea brillante en el centro
// ============================================
float core_falloff = exp(-dist_center * dist_center / (core_width * core_width * 0.1));

// Pliegues fractales a lo largo del flujo
float fold_noise = fractal_fold(flow_u * 3.0, t);
float core_intensity = core_falloff * (0.6 + 0.8 * fold_noise * fractal_intensity);

// Variación temporal pulsante
float pulse = 0.7 + 0.5 * sin(t * 2.0 + flow_u * 4.0);
core_intensity *= pulse;

vec3 core_emission = core_color.rgb * core_intensity * energy_power;

// ============================================
// HALO ENERGÉTICO: glow suave alrededor del núcleo
// ============================================
float halo_falloff = exp(-dist_center * dist_center / (halo_width * halo_width * 0.3));
halo_falloff = max(halo_falloff - core_falloff * 0.7, 0.0);  // evitar solapamiento

// Ruido celular en el halo (chispas/destellos)
float cell_noise = noise1D(flow_u * 12.0 + t * 1.5);
cell_noise = smoothstep(0.6, 0.95, cell_noise);  // umbral para chispas dispersas

float halo_intensity = halo_falloff * (0.4 + 0.6 * cell_noise);
vec3 halo_emission = halo_color.rgb * halo_intensity * energy_power * 0.6;

// ============================================
// CHISPAS/BRASAS: puntos brillantes dispersos
// ============================================
float spark_hash = hash11(floor(flow_u * 20.0) + floor(t * 3.0));
float spark_mask = step(0.85, spark_hash) * step(dist_center, 0.35);
float spark_blink = 0.5 + 0.5 * sin(t * 8.0 + spark_hash * 20.0);
spark_mask *= spark_blink;

vec3 spark_emission = spark_color.rgb * spark_mask * energy_power * 1.5;

// ============================================
// ACUMULACIÓN Y TONEMAP (estilo shader original)
// ============================================
vec3 total_emission = core_emission + halo_emission + spark_emission;

// Tonemap tanh para colores vívidos sin clipping feo
total_emission = tanh(total_emission * 0.8 + total_emission * total_emission * 0.3);

// ============================================
// SALIDA DEL SHADER
// ============================================
// Albedo oscuro para que el bloom real de Godot destaque la emission
ALBEDO = vec3(0.02, 0.02, 0.03);

// Emisión HDR: valores > 1.0 activan el bloom de WorldEnvironment
EMISSION = total_emission * 2.5;  // multiplicador HDR

// Superficie suave para reflejos sutiles
ROUGHNESS = 0.25;
SPECULAR = 0.4;

// Alpha basado en distancia al centro (bordes transparentes)
float alpha = smoothstep(0.5, 0.35, dist_center);
ALPHA = alpha;

}

Características clave:

Longitudinal por UVs: usa UV.x como dirección de flujo y UV.y para el perfil transversal. Funciona en cualquier mesh curvado (PlaneMesh, ribbon, tubo, etc.).
Núcleo HDR: emisión alta en el centro (UV.y ≈ 0.5) con pliegues fractales que se desplazan en el tiempo.
Halo energético: glow suave alrededor del núcleo con chispas celulares dispersas.
Fractal fold: implementación 1D del abs/fract del shader original, aplicada longitudinalmente.
Tonemap tanh: mantiene colores vívidos sin saturación fea, igual que tu shader original.
Bloom real compatible: EMISSION con valores > 1.0 para que el bloom de WorldEnvironment (Forward+) haga su trabajo.
Alpha en bordes: los bordes del ribbon se vuelven transparentes para un look más limpio.

Uso:

Aplica el shader a un MeshInstance3D con geometría tipo ribbon (ej: PlaneMesh con subdivisión alta en X, o un mesh personalizado curvado).
En el WorldEnvironment, activa Glow/Bloom con umbral ~0.8 y fuerza 1.0-1.5 para que el HDR brille.
Ajusta core_width, halo_width, energy_power y los tres colores en el inspector.
flow_direction controla si la energía fluye en +U o -U.
fractal_intensity aumenta la complejidad de los pliegues fractales.

El shader no depende de SCREEN_UV ni de coordenadas de pantalla, así que funciona correctamente sobre geometría deformada, curvada o animada.