shader_type spatial;
render_mode unshaded, cull_disabled;

// ═══════════════════════════════════════════════════════════
//  TÚNEL INDUSTRIAL — SDF RAYMARCHING 
// ═══════════════════════════════════════════════════════════

uniform int curve_mode : hint_range(0, 2) = 0;
uniform int twist_mode : hint_range(0, 2) = 0;

uniform float curve_amount : hint_range(-1.0, 1.0) = 0.0;
uniform float twist_amount : hint_range(0.0, 2.0) = 0.0;
uniform float travel_z_offset = 0.0;
uniform bool compound_curve_enabled = false;

// --- Conduits ---
uniform float tube_magenta_angle : hint_range(-3.14159, 3.14159) = -1.65;
uniform float tube_orange_angle : hint_range(-3.14159, 3.14159) = -0.55;
uniform float tube_cyan_angle : hint_range(-3.14159, 3.14159) = 0.55;
uniform float tube_green_angle : hint_range(-3.14159, 3.14159) = 2.65;
uniform float tube_magenta_width : hint_range(0.02, 0.3) = 0.095;
uniform float tube_orange_width : hint_range(0.02, 0.3) = 0.095;
uniform float tube_cyan_width : hint_range(0.02, 0.3) = 0.095;
uniform float tube_green_width : hint_range(0.02, 0.3) = 0.095;
uniform bool industrial_pass_enabled = true;

// --- Beat / pulse / chrome / ribs / bounces ---
uniform float beat_phase = 0.0;
uniform float pulse_intensity : hint_range(0.0, 3.0) = 1.6;
uniform float pulse_width : hint_range(0.5, 12.0) = 3.0;
uniform float pulse_span : hint_range(10.0, 200.0) = 90.0;
uniform vec3 pulse_color = vec3(0.25, 0.72, 1.0);
uniform int pulse_beat_divisor : hint_range(1, 4) = 1;
uniform float chrome_reflectivity : hint_range(0.0, 1.0) = 0.75;
uniform float chrome_streak_sharpness : hint_range(4.0, 64.0) = 16.0;
uniform float rib_intensity : hint_range(0.0, 2.0) = 1.0;
uniform int bounce_count : hint_range(0, 2) = 2;
uniform float bounce_falloff : hint_range(0.1, 0.8) = 0.45;
uniform int max_steps : hint_range(16, 96) = 64;

// --- detalles casco ---
uniform float grime_amount : hint_range(0.0, 1.0) = 0.55;
uniform float oil_amount : hint_range(0.0, 1.0) = 0.4;
uniform float bolt_size : hint_range(0.015, 0.06) = 0.032;
uniform bool warn_stripe_enabled = true;
uniform float led_density : hint_range(0.0, 1.0) = 0.3;
uniform float brushed_amount : hint_range(0.0, 1.0) = 0.5;
uniform bool  grating_enabled = true;
uniform bool  cable_secondary_enabled = true;
uniform float vapor_amount : hint_range(0.0, 1.0) = 0.35;
uniform float sdf_rib_bump : hint_range(0.0, 0.5) = 0.15;

// --- Paleta ---
const vec3 TUBE_MAGENTA = vec3(2.4, 0.10, 3.0);
const vec3 TUBE_ORANGE  = vec3(3.2, 1.3, 0.05);
const vec3 TUBE_CYAN    = vec3(0.05, 2.4, 3.2);
const vec3 TUBE_GREEN   = vec3(0.15, 3.2, 0.35);

// --- Espacio virtual ---
const float OVAL_RX = 14.0;
const float OVAL_RY = 8.0;
const float FOCAL = 0.30;
const float TRAVEL_SCALE = 2.0;
const float Z_FAR = 666.0;

const float CURVE_AMP = 16.0;
const float TWIST_RATE = 0.0625;

// Production elbow: straight lead-in, then a signed circular arc in a
// rotating local tunnel frame. These are the retained geometry sensitivities;
// travel scrolls surface patterns and never moves the centerline.
const float CURVE_ELBOW_START = 15.0;
const float CURVE_ELBOW_CURVATURE = 0.34;
const float COMPOUND_ARC1_LENGTH = 24.0;
const float COMPOUND_ARC2_CURVATURE_FACTOR = -1.0;

// Marching
const float HIT_EPS = 0.43;
const float BOUNCE_EPS = 0.96;
const float BOUNCE_ORIGIN_OFFSET = 0.15;
const float BOUNCE_MAX_DIST = 90.0;
const float STEP_SAFETY = 0.9;

// Densities
const float PANEL_DENSITY = 0.669;
const float COUPLER_DENSITY = 0.1525;
const float SEAM_RING_DENSITY = 0.1625;
const float CRAWL_DENSITY = 0.1275;

const float PULSE_SPAWN_Z = 150.0;
const float PULSE_CEILING = 2.5;
const float FOG_START = 80.0;
const float FOG_END = 250.0;
const float HULL_CEIL = 0.55;

const float GRATING_PERIOD = 800.0;
const float GRATING_SPAN = 530.0;

// ═══════════════════════════════════════════════════
//  HELPERS
// ═══════════════════════════════════════════════════

float wrap_pi(float a) {
    return atan(sin(a), cos(a));
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.71, 287.13));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float hash11(float n) {
    return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

// Cheap 2D value noise (for vapor)
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Geometric deformation is evaluated in stable tunnel space. The categorical
// modes remain useful to GDScript/HUD diagnostics, but twist_mode no longer
// selects a different equation: twist_amount is one continuous family.
float twist_angle(float local_z) {
    return twist_amount * TWIST_RATE * local_z;
}

// Inverse map for one canonical horizontal arc beginning at the origin with
// forward +Z. Returns signed cross-section offset and distance along the arc.
void arc_local_space(vec2 p_xz, float curvature, out float local_x, out float arc_s) {
    float turn_sign = sign(curvature);
    float radius = 1.0 / abs(curvature);
    vec2 center = vec2(turn_sign * radius, 0.0);
    vec2 from_center = p_xz - center;
    float arc_angle = atan(from_center.y, -turn_sign * from_center.x);
    local_x = turn_sign * (radius - length(from_center));
    arc_s = max(arc_angle, 0.0) * radius;
}

// Convert a world-space sample into the tunnel's horizontal local frame.
// Production mode 1 is a straight lead-in followed by one constant-curvature
// circular arc. local_z is distance travelled along that centerline, while
// local_cross is the section-space offset from it. Positive curve_amount bends
// toward +X; negative values mirror the same construction toward -X.
void tunnel_local_space(vec3 p, out vec2 local_cross, out float local_z) {
    local_cross = p.xy;
    local_z = p.z;

    if (curve_mode == 1 && abs(curve_amount) > 0.0001 && p.z > CURVE_ELBOW_START) {
        float arc1_k = curve_amount * CURVE_ELBOW_CURVATURE;
        vec2 arc1_p = p.xz - vec2(0.0, CURVE_ELBOW_START);
        float arc1_x = 0.0;
        float arc1_s = 0.0;
        arc_local_space(arc1_p, arc1_k, arc1_x, arc1_s);

        local_cross.x = arc1_x;
        local_cross.y = p.y;
        local_z = CURVE_ELBOW_START + arc1_s;

        if (compound_curve_enabled) {
            float arc1_angle = arc1_k * COMPOUND_ARC1_LENGTH;
            vec2 arc1_end = vec2(
                (1.0 - cos(arc1_angle)) / arc1_k,
                sin(arc1_angle) / arc1_k
            );
            vec2 arc1_tangent = vec2(sin(arc1_angle), cos(arc1_angle));
            vec2 arc1_right = vec2(arc1_tangent.y, -arc1_tangent.x);
            vec2 from_arc1_end = arc1_p - arc1_end;

            // The plane normal to ARC 1's final tangent partitions its domain
            // from ARC 2 without evaluating an unrelated global-Z bend.
            if (dot(from_arc1_end, arc1_tangent) > 0.0) {
                vec2 arc2_p = vec2(
                    dot(from_arc1_end, arc1_right),
                    dot(from_arc1_end, arc1_tangent)
                );
                float arc2_x = 0.0;
                float arc2_s = 0.0;
                float arc2_k = arc1_k * COMPOUND_ARC2_CURVATURE_FACTOR;
                arc_local_space(arc2_p, arc2_k, arc2_x, arc2_s);
                local_cross.x = arc2_x;
                local_z = CURVE_ELBOW_START + COMPOUND_ARC1_LENGTH + arc2_s;
            }
        }
    } else if (curve_mode == 2) {
        // Experimental/non-production shape; production always requests mode 1.
        local_cross.x += curve_amount * CURVE_AMP * 0.5 * sin(p.z * 0.025);
    }
}

// ═══════════════════════════════════════════════════
//  SDF
// ═══════════════════════════════════════════════════

float map(vec3 p) {
    vec2 local_cross = vec2(0.0);
    float local_z = 0.0;
    tunnel_local_space(p, local_cross, local_z);

    // --- Twist around the curved tunnel's local forward axis ---
    float tw = twist_angle(local_z);
    float cs = cos(tw);
    float sn = sin(tw);
    vec2 q = vec2(cs * local_cross.x - sn * local_cross.y, sn * local_cross.x + cs * local_cross.y);

    float oval = length(vec2(q.x / OVAL_RX, q.y / OVAL_RY));
    float d = OVAL_RX * (1.0 - oval);

    // --- SDF rib bumps ---
    if (sdf_rib_bump > 0.001) {
        float rib_period = 1.0 / SEAM_RING_DENSITY;
        float rib_local = mod(local_z, rib_period);
        float rib_dist = abs(rib_local - rib_period * 0.5);
        float rib_shape = smoothstep(rib_period * 0.18, 0.0, rib_dist);
        d += rib_shape * sdf_rib_bump * rib_intensity;
    }

    return d;
}

float step_scale() {
    return STEP_SAFETY / (1.0 + 0.9 * twist_amount + 1.17 * abs(curve_amount));
}

// ═══════════════════════════════════════════════════
//  MARCHING
// ═══════════════════════════════════════════════════

bool march_primary(vec3 ro, vec3 rd, out vec3 hit_p) {
    hit_p = vec3(0.0);
    float t = 0.0;
    float sc = step_scale();
    for (int i = 0; i < 96; i++) {
        if (i >= max_steps) { break; }
        vec3 p = ro + rd * t;
        float d = map(p);
        if (d < HIT_EPS) { hit_p = p; return true; }
        t += d * sc;
        if (t > Z_FAR) { break; }
    }
    return false;
}

bool march_bounce(vec3 ro, vec3 rd, out vec3 hit_p) {
    hit_p = vec3(0.0);
    float t = 0.0;
    float sc = step_scale();
    for (int i = 0; i < 32; i++) {
        vec3 p = ro + rd * t;
        float d = map(p);
        if (d < BOUNCE_EPS) { hit_p = p; return true; }
        t += d * sc;
        if (t > BOUNCE_MAX_DIST) { break; }
    }
    return false;
}

vec3 calc_normal(vec3 p) {
    const float e = 0.05;
    const vec2 k = vec2(1.0, -1.0);
    return normalize(
        k.xyy * map(p + k.xyy * e) +
        k.yyx * map(p + k.yyx * e) +
        k.yxy * map(p + k.yxy * e) +
        k.xxx * map(p + k.xxx * e));
}

// ═══════════════════════════════════════════════════
//  COORDINATES & MATERIALS
// ═══════════════════════════════════════════════════

void surface_coords(vec3 p, out float wall_angle, out float z_pat) {
    vec2 local_cross = vec2(0.0);
    float local_z = 0.0;
    tunnel_local_space(p, local_cross, local_z);
    z_pat = local_z - travel_z_offset * TRAVEL_SCALE;

    float tw = twist_angle(local_z);
    float cs = cos(tw);
    float sn = sin(tw);
    vec2 q = vec2(cs * local_cross.x - sn * local_cross.y, sn * local_cross.x + cs * local_cross.y);

    wall_angle = atan(q.y / OVAL_RY, q.x / OVAL_RX);
}

// --- [1.1 + 2.4] Alloy variety + brushed metal ---
vec3 metal_albedo(float wall_angle, float z_pat, vec2 cell_id, vec2 cell_fr, out float cell_rough, out float brushed) {
    float h = hash21(cell_id);
    float edge = max(abs(cell_fr.x), abs(cell_fr.y));

    // 1.1: 4 alloy tints
    float pick = h * 4.0;
    vec3 alloy;
    if (pick < 1.0)       alloy = vec3(0.034, 0.036, 0.044);
    else if (pick < 2.0)  alloy = vec3(0.042, 0.039, 0.035);
    else if (pick < 3.0)  alloy = vec3(0.030, 0.042, 0.048);
    else                  alloy = vec3(0.044, 0.032, 0.026);

    float variation = 0.7 + 0.5 * fract(h * 7.31);
    vec3 base = alloy * variation;

    // Bevel
    float bevel = smoothstep(0.44, 0.5, edge);
    base += vec3(0.05, 0.06, 0.08) * bevel;

    // 2.4: Brushed metal micro-lines
    float buv = wall_angle * 800.0 + h * 100.0;
    brushed = (0.5 + 0.5 * sin(buv * 3.7 + sin(buv * 0.3) * 2.0)) * brushed_amount;
    base *= (0.92 + 0.08 * brushed);

    cell_rough = h;
    return base;
}

// --- [1.3] Oil / grease streaks ---
float oil_streaks(float wall_angle, float z_pat, vec2 cell_id, vec2 cell_fr) {
    float s = 0.0;
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float px = hash21(cell_id + fi * 7.1);
        float len = 0.3 + 0.7 * hash21(cell_id + fi * 13.3);
        float dx = abs(cell_fr.x - (px - 0.5));
        float dz_local = z_pat * PANEL_DENSITY - float(cell_id.y);
        float fade = smoothstep(len, 0.0, abs(dz_local + 0.5));
        s += smoothstep(0.012, 0.0, dx) * fade;
    }
    return s;
}

// --- [2.1] Bolt / rivet highlight at cell corners ---
float bolt_highlight(vec2 cell_fr) {
    float b = 0.0;
    // 4 corners
    b += smoothstep(bolt_size + 0.008, bolt_size * 0.5, length(cell_fr - vec2(-0.46, -0.46)));
    b += smoothstep(bolt_size + 0.008, bolt_size * 0.5, length(cell_fr - vec2( 0.46, -0.46)));
    b += smoothstep(bolt_size + 0.008, bolt_size * 0.5, length(cell_fr - vec2(-0.46,  0.46)));
    b += smoothstep(bolt_size + 0.008, bolt_size * 0.5, length(cell_fr - vec2( 0.46,  0.46)));
    return min(b, 1.0);
}

// --- [2.2] Grating / mesh zone ---
float grating_zone(float wall_angle, float z_pat) {
    if (!grating_enabled) { return 0.0; }
    float gz = mod(z_pat, GRATING_PERIOD);
    float in_zone = smoothstep(0.0, 4.0, gz) * smoothstep(GRATING_SPAN, GRATING_SPAN - 4.0, gz);
    if (in_zone < 0.01) { return 0.0; }
    vec2 grid_uv = vec2(wall_angle * 40.0, z_pat * 1.2);
    vec2 gf = fract(grid_uv) - 0.5;
    float bar = (abs(gf.x) > 0.38 || abs(gf.y) > 0.38) ? 1.0 : 0.0;
    return in_zone * bar;
}

// --- [2.3] Secondary cables ---
float cable_secondary(float wall_angle, float pipe_angle, float radius) {
    float da = abs(wrap_pi(wall_angle - pipe_angle));
    float body = smoothstep(radius, radius * 0.5, da);
    float lat = clamp(da / max(radius, 0.0001), 0.0, 1.0);
    float shade = 0.25 + 0.75 * sqrt(max(0.0, 1.0 - lat * lat));
    return body * shade;
}

// --- Environment (unchanged) ---
vec3 environment(vec3 dir, float sharp) {
    vec3 col = vec3(0.012, 0.014, 0.018);
    col += vec3(0.10, 0.16, 0.22) * pow(max(dot(dir, normalize(vec3(0.35, 0.75, 0.55))), 0.0), sharp * 0.75);
    col += vec3(0.20, 0.07, 0.04) * pow(max(dot(dir, normalize(vec3(-0.65, 0.30, 0.60))), 0.0), sharp);
    col += vec3(0.05, 0.18, 0.07) * pow(max(dot(dir, normalize(vec3(0.10, -0.85, 0.45))), 0.0), sharp * 1.5);
    col += vec3(0.16, 0.20, 0.28) * pow(max(dot(dir, normalize(vec3(0.20, 0.55, 0.80))), 0.0), 64.0);
    col += vec3(0.015, 0.017, 0.022) * smoothstep(-0.3, 1.0, dir.y);
    return col;
}

// --- Conduit (unchanged) ---
vec3 conduit(float wall_angle, float pipe_angle, float width, vec3 color, float z_pat) {
    float da = abs(wrap_pi(wall_angle - pipe_angle));
    float body = smoothstep(width, width * 0.82, da);
    float lat = clamp(da / max(width, 0.0001), 0.0, 1.0);
    float shade = 0.28 + 0.72 * sqrt(max(0.0, 1.0 - lat * lat));
    float rim = smoothstep(width * 0.16, 0.0, abs(da - width * 0.86)) * 0.6;
    float band = abs(fract(z_pat * COUPLER_DENSITY) - 0.5) * 2.0;
    float coupler = smoothstep(0.12, 0.0, band) * 0.85;
    float halo = smoothstep(width * 2.0, width, da) * 0.30;
    return color * (body * shade * (1.0 - coupler) + halo) + vec3(1.0) * (rim * body);
}

float angular_band(float a, float w) {
    return smoothstep(w, w * 0.5, abs(wrap_pi(a)));
}

vec3 conduit_chrome_tint(vec3 refl_dir) {
    float a = atan(refl_dir.y * (OVAL_RX / OVAL_RY), refl_dir.x);
    float axial = smoothstep(0.0, 0.7, refl_dir.z);
    vec3 tint = TUBE_MAGENTA * angular_band(a - tube_magenta_angle, tube_magenta_width * 2.2);
    tint += TUBE_ORANGE * angular_band(a - tube_orange_angle, tube_orange_width * 2.2);
    tint += TUBE_CYAN * angular_band(a - tube_cyan_angle, tube_cyan_width * 2.2);
    tint += TUBE_GREEN * angular_band(a - tube_green_angle, tube_green_width * 2.2);
    return tint * axial * 0.5;
}

// --- Pulse (unchanged) ---
vec3 pulse_emission(float world_z) {
    if (pulse_intensity <= 0.0) { return vec3(0.0); }
    float cycle = max(float(pulse_beat_divisor), 1.0);
    float age = mod(beat_phase, cycle);
    float spacing = cycle * pulse_span;
    vec3 col = vec3(0.0);
    for (int k = 0; k < 3; k++) {
        float zk = PULSE_SPAWN_Z - age * pulse_span - float(k) * spacing;
        float d = abs(world_z - zk);
        float b = smoothstep(pulse_width, pulse_width * 0.35, d);
        if (b > 0.0) {
            float env = clamp(zk / 55.0, 0.0, 1.0) * smoothstep(PULSE_SPAWN_Z, PULSE_SPAWN_Z - 70.0, zk);
            float core = smoothstep(pulse_width * 0.4, 0.0, d);
            col += (pulse_color * (0.75 + 0.25 * core) + vec3(core) * 0.9) * b * env;
            if (k == 0 && bounce_count == 0) {
                float de = abs(world_z - (zk + pulse_span * 0.30));
                float be = smoothstep(pulse_width * 1.6, pulse_width * 0.6, de);
                col += mix(pulse_color, vec3(0.10, 0.90, 1.00), 0.30) * be * 0.45 * env;
            }
        }
    }
    return min(col * pulse_intensity, vec3(PULSE_CEILING));
}

float depth_fog(float world_z) {
    return 1.0 - smoothstep(FOG_START, FOG_END, world_z);
}

vec3 emission_at(vec3 p) {
    float wall_angle = 0.0;
    float z_pat = 0.0;
    surface_coords(p, wall_angle, z_pat);
    vec3 e = vec3(0.0);
    if (industrial_pass_enabled) {
        e += conduit(wall_angle, tube_magenta_angle, tube_magenta_width, TUBE_MAGENTA, z_pat);
        e += conduit(wall_angle, tube_orange_angle, tube_orange_width, TUBE_ORANGE, z_pat);
        e += conduit(wall_angle, tube_cyan_angle, tube_cyan_width, TUBE_CYAN, z_pat);
        e += conduit(wall_angle, tube_green_angle, tube_green_width, TUBE_GREEN, z_pat);
    }
    e += pulse_emission(p.z);
    return e * depth_fog(p.z);
}

// --- [3.x] Vapor / shimmer perturbation ---
vec3 vapor_perturb(vec3 rd, float t) {
    if (vapor_amount < 0.001) { return rd; }
    float n1 = noise2(rd.xy * 3.0 + vec2(t * 0.4, t * 0.2));
    float n2 = noise2(rd.xy * 5.0 + vec2(t * 0.6, -t * 0.3) + 17.0);
    vec2 offset = vec2(n1 - 0.5, n2 - 0.5) * vapor_amount * 0.04;
    rd.xy += offset;
    return normalize(rd);
}

// ═══════════════════════════════════════════════════
//  VERTEX / FRAGMENT
// ═══════════════════════════════════════════════════

void vertex() {
    POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
    vec2 iRes = VIEWPORT_SIZE;
    vec2 uv = (FRAGCOORD.xy - 0.5 * iRes) / iRes.y;
    float t = TIME * 0.8;

    vec3 ro = vec3(0.0, 0.0, 0.0);
    vec3 rd = normalize(vec3(uv, FOCAL));

    // [3.x] Vapor: perturb ray before marching
    rd = vapor_perturb(rd, t);

    vec3 col = vec3(0.0);
    vec3 p = vec3(0.0);

    if (march_primary(ro, rd, p)) {
        vec3 n = calc_normal(p);
        float wall_angle = 0.0;
        float z_pat = 0.0;
        surface_coords(p, wall_angle, z_pat);

        // Cell coordinates (shared)
        vec2 cell = vec2(wall_angle * 10.0 / TAU, z_pat * PANEL_DENSITY);
        vec2 cell_id = floor(cell);
        vec2 cell_fr = fract(cell) - 0.5;
        float edge = max(abs(cell_fr.x), abs(cell_fr.y));

        // --- Fresnel / mirror ---
        float fres = pow(clamp(1.0 - max(dot(-rd, n), 0.0), 0.0, 1.0), 5.0);
        float mirror_w = mix(0.25, 0.75, fres) * chrome_reflectivity;
        vec3 refl = reflect(rd, n);

        // --- Bounce ---
        vec3 indirect = vec3(0.0);
        if (bounce_count > 0) {
            vec3 bpos = p + n * BOUNCE_ORIGIN_OFFSET;
            vec3 brd = refl;
            float w = mirror_w * bounce_falloff;
            for (int b = 0; b < 2; b++) {
                if (b >= bounce_count) { break; }
                vec3 p2 = vec3(0.0);
                if (march_bounce(bpos, brd, p2)) {
                    vec3 n2 = calc_normal(p2);
                    indirect += emission_at(p2) * w;
                    indirect += environment(reflect(brd, n2), chrome_streak_sharpness) * w * 0.35;
                    bpos = p2 + n2 * BOUNCE_ORIGIN_OFFSET;
                    brd = reflect(brd, n2);
                    w *= bounce_falloff;
                } else { break; }
            }
        }

        // ══════════════════════════════════════════════
        //  HULL
        // ══════════════════════════════════════════════

        //  metal rallado
        float cell_rough = 0.0;
        float brushed = 0.0;
        vec3 hull = metal_albedo(wall_angle, z_pat, cell_id, cell_fr, cell_rough, brushed);

        // [1.2] Fake AO in panel recesses
        float ao = 1.0 - 0.45 * smoothstep(0.25, 0.48, edge);
        hull *= ao;

        // Suciedad en costuras
        float seam = min(
            abs(fract(wall_angle / (TAU / 12.0) + 0.5) - 0.5) * 2.0,
            abs(fract(z_pat * SEAM_RING_DENSITY) - 0.5) * 2.0
        );
        float seam_line = smoothstep(0.12, 0.0, seam);
        float grime_mask = smoothstep(0.30, 0.0, seam);
        float grime_vert = smoothstep(0.0, -1.0, p.y * 0.1);
        float grime = grime_mask * (0.4 + 0.6 * grime_vert) * (0.5 + 0.5 * hash21(cell_id + 13.7));
        hull -= vec3(0.018, 0.014, 0.010) * grime * grime_amount;

        // Aceite
        float oil = oil_streaks(wall_angle, z_pat, cell_id, cell_fr);
        hull -= vec3(0.010, 0.008, 0.006) * oil * oil_amount;
        hull += vec3(0.006, 0.005, 0.004) * oil * oil_amount * 0.5; // faint sheen

        // rivetes
        float bolt = bolt_highlight(cell_fr);
        hull += vec3(0.040, 0.044, 0.054) * bolt;
        hull += environment(refl, 32.0) * bolt * mirror_w * 0.6;
        float bolt_dist = min(min(
    length(cell_fr - vec2(-0.46, -0.46)),
    length(cell_fr - vec2( 0.46, -0.46))
), min(
    length(cell_fr - vec2(-0.46,  0.46)),
    length(cell_fr - vec2( 0.46,  0.46))
));
hull -= vec3(0.012, 0.010, 0.008) * smoothstep(bolt_size * 2.5, bolt_size * 1.4, bolt_dist) * 0.3;


        // Grating zone
        float grat = grating_zone(wall_angle, z_pat);
        hull = mix(hull, vec3(0.008, 0.009, 0.012), grat * 0.75);
        hull += vec3(0.055, 0.060, 0.070) * grat;
        hull += environment(refl, chrome_streak_sharpness * 0.8) * grat * mirror_w * 0.4;


        // Cables secundarios
        if (cable_secondary_enabled) {
            float c1 = cable_secondary(wall_angle, tube_magenta_angle + 0.18, 0.014);
            float c2 = cable_secondary(wall_angle, tube_cyan_angle - 0.14, 0.011);
            float c3 = cable_secondary(wall_angle, tube_orange_angle + 0.10, 0.009);
            float cables = c1 + c2 + c3;
            hull += vec3(0.014, 0.014, 0.017) * cables;
            hull += environment(refl, 36.0) * cables * mirror_w * 0.5;
        }

        // tiras de aviso
        if (warn_stripe_enabled) {
            float sector_idx = floor(wall_angle / (TAU / 12.0));
            float warn_zone = (sector_idx == 4.0 || sector_idx == 8.0) ? 1.0 : 0.0;
            float stripe = fract(wall_angle * 8.0 + z_pat * 0.3);
            float warn = warn_zone * smoothstep(0.15, 0.85, stripe);
            vec3 warn_col = mix(vec3(0.012, 0.012, 0.012), vec3(0.10, 0.08, 0.008), warn);
            hull = mix(hull, warn_col, warn_zone * 0.55);
        }

        // --- Ribs ---
        float rib_local_z = z_pat + travel_z_offset * TRAVEL_SCALE;
        float rib_ph = fract(rib_local_z * SEAM_RING_DENSITY);
        float rib_edge = smoothstep(0.08, 0.0, abs(rib_ph - 0.44));
        float rib_groove = smoothstep(0.20, 0.05, abs(rib_ph - 0.62));
        hull += vec3(0.09, 0.12, 0.17) * rib_edge * 0.85 * rib_intensity;
        hull -= vec3(0.05, 0.06, 0.08) * rib_groove * 0.55 * rib_intensity;

        // --- Arañazos ---
        float crawl = 0.5 + 0.5 * sin(z_pat * CRAWL_DENSITY + t * 0.6);
        hull += vec3(0.020, 0.024, 0.034) * crawl;

        // --- Costuras  ---
        hull += vec3(0.07, 0.09, 0.12) * seam_line * 0.24;

        // --- Chrome / environment ---
        float polish = mix(1.0, 0.28, cell_rough);
        float sharp_eff = mix(chrome_streak_sharpness * 1.6, chrome_streak_sharpness * 0.55, cell_rough);
        hull += environment(refl, sharp_eff) * mirror_w * polish;
        hull += conduit_chrome_tint(refl) * (0.35 + 0.65 * fres) * polish;

        // --- Near-field ambient lift ---
        hull += vec3(0.018, 0.023, 0.033) * (1.0 - smoothstep(8.0, 45.0, p.z));

        // --- Ceiling clamp ---
        hull = min(hull + indirect, vec3(HULL_CEIL));
		
		//add 15-09-2026
		

        // ══════════════════════════════════════════════
        //  EMISSIVE LAYER (conduits + pulse + LEDs)
        // ══════════════════════════════════════════════
        vec3 emis = emission_at(p);

        // [1.4] Status LEDs
        float led_pick = hash21(cell_id + 99.1);
        if (led_pick > (1.0 - led_density)) {
            vec2 led_center = vec2(0.38, 0.38);  // esquina sup-dcha de la celda
            float d_led = length(cell_fr - led_center);
            float flicker = step(0.5, fract(led_pick * 27.1 + t * (0.3 + led_pick)));
            vec3 led_col = mix(vec3(0.0, 1.0, 0.3), vec3(1.0, 0.15, 0.0),
                               step(0.5, fract(led_pick * 17.3)));
            emis += led_col * smoothstep(0.035, 0.0, d_led) * flicker * 0.7;
            // Tiny glow halo
            emis += led_col * smoothstep(0.12, 0.0, d_led) * flicker * 0.15;
        }

        // --- Breath + fog ---
        float breath = 0.92 + 0.08 * sin(t);
        col = (hull * breath + emis) * depth_fog(p.z);

    } else {
        col = vec3(0.004, 0.005, 0.010);
    }
	
	

    ALBEDO = clamp(col, vec3(0.0), vec3(4.0));
}
