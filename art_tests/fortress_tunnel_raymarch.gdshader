shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;

// ==============================================================================
// THE LAST WARP RAIDER — FORTRESS CUT 0F (CORRECTIVE 03: ENERGY BALANCE)
// ORIGINAL RAYMARCHED TUBULAR HULL — BLACK METAL & BALANCED NEON INFRASTRUCTURE
//
// 100% Independently Authored from First Principles.
//
// ENERGY PRESETS (Cycled via [C]):
// 0: SUBTLE   - Predominantly black obsidian metal, restrained glints (Dark boundary)
// 1: BALANCED - Production target: Deep black machine + vivid neon + selective bloom
// 2: NUCLEAR  - Exaggerated diagnostic upper bound
// ==============================================================================

uniform int max_steps : hint_range(16, 96) = 48; // DEFAULT: 48 STEPS
uniform float travel_speed : hint_range(0.0, 240.0) = 120.0;
uniform bool bend_enabled = false;
uniform bool twist_enabled = true;
uniform int energy_mode : hint_range(0, 2) = 1; // 0=SUBTLE, 1=BALANCED (DEFAULT), 2=NUCLEAR
uniform float time_scale : hint_range(0.1, 3.0) = 1.0;

// Palettes & Energy Infrastructure
const vec3 COLOR_VOID = vec3(0.004, 0.005, 0.010);
const vec3 COLOR_CHROME_BASE = vec3(0.005, 0.006, 0.010); // Deep Obsidian Black Metal
const vec3 COLOR_CHROME_HILIGHT = vec3(0.12, 0.15, 0.22);
const vec3 COLOR_RIB_METAL = vec3(0.008, 0.010, 0.015);

const vec3 COLOR_ENERGY_CYAN = vec3(0.05, 0.95, 1.00);
const vec3 COLOR_ENERGY_MAGENTA = vec3(1.00, 0.12, 0.85);
const vec3 COLOR_ACCENT_AMBER = vec3(1.00, 0.65, 0.05);

const float TUNNEL_RADIUS = 15.5;
const float HIT_EPSILON = 0.014;
const float MAX_DIST = 220.0;

// Surface IDs
const float MAT_HULL_CHROME = 1.0;
const float MAT_RING_MAGENTA = 2.0;
const float MAT_PILLAR_BEVEL = 3.0;
const float MAT_CAVITY_PANEL = 4.0;

struct MapResult {
    float dist;
    float mat_id;
    float local_theta;
    float sector_id;
    float z_scroll;
    vec2 glyph_uv;
    bool is_ring;
};

// 2D Rotation Helper
vec2 rotate2D(vec2 p, float a) {
    float c = cos(a);
    float s = sin(a);
    return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

// Visual Path Deformation (False curves & structural twist)
vec3 evaluate_deformation(vec3 p, float scroll_z) {
    vec3 q = p;
    
    if (bend_enabled) {
        float depth_weight = smoothstep(-5.0, -45.0, p.z);
        float bend_phase = (p.z - scroll_z * 0.25) * 0.018;
        vec2 bend_offset = vec2(
            sin(bend_phase) * 6.5,
            cos(bend_phase * 0.8) * 3.2
        ) * depth_weight;
        q.xy -= bend_offset;
    }
    
    if (twist_enabled) {
        float twist_phase = (p.z - scroll_z * 0.2) * 0.022;
        float twist_angle = sin(twist_phase) * 0.35;
        q.xy = rotate2D(q.xy, twist_angle);
    }
    
    return q;
}

// Master Fortress Hull SDF
MapResult map_tunnel(vec3 p, float scroll_z) {
    vec3 q = evaluate_deformation(p, scroll_z);
    float z_scroll = q.z + scroll_z;
    
    float r = length(q.xy);
    float theta = atan(q.y, q.x);
    
    // 12-Fold Radial Symmetry
    const float N = 12.0;
    float sector_span = TAU / N;
    float sector_id = floor((theta + sector_span * 0.5) / sector_span);
    float local_theta = mod(theta + sector_span * 0.5, sector_span) - sector_span * 0.5;
    
    // Polygonal Dodecagonal Morph Profile with beveled chamfers
    float r_dodec = r * cos(local_theta);
    float morph = 0.85 + 0.15 * sin(z_scroll * 0.035);
    float r_poly = mix(r, r_dodec, morph);
    
    // Layer 1: Base Chrome Hull Wall
    float d_wall = TUNNEL_RADIUS - r_poly;
    float mat_id = MAT_HULL_CHROME;
    float d_final = d_wall;
    bool is_ring = false;
    
    // Layer 2: Massive Magenta Neon Structural Rings (Every 18 units along Z)
    float ring_z = abs(mod(z_scroll + 9.0, 18.0) - 9.0);
    float d_ring = max(TUNNEL_RADIUS - 1.25 - r, ring_z - 0.45);
    if (d_ring < d_final) {
        d_final = d_ring;
        mat_id = MAT_RING_MAGENTA;
        if (ring_z < 0.28) {
            is_ring = true;
        }
    }
    
    // Layer 3: Longitudinal Beveled Pillars & Edge Chamfers
    float junction_dist = abs(local_theta) * r;
    float d_pillar = max(TUNNEL_RADIUS - 0.95 - r, junction_dist - 0.82);
    if (d_pillar < d_final) {
        d_final = d_pillar;
        mat_id = MAT_PILLAR_BEVEL;
    }
    
    // Layer 4: Recessed Machinery Cavity & '+' Glyphs
    float cavity_z = abs(mod(z_scroll + 18.0, 36.0) - 18.0);
    vec2 glyph_uv = vec2(local_theta / (sector_span * 0.4), (cavity_z - 2.5) / 2.5);
    if (cavity_z < 6.0 && abs(local_theta) < sector_span * 0.35) {
        float d_cavity_pocket = max(r - 17.8, cavity_z - 5.0);
        if (-d_cavity_pocket > d_final) {
            d_final = max(d_final, -d_cavity_pocket);
            mat_id = MAT_CAVITY_PANEL;
        }
    }
    
    MapResult res;
    res.dist = d_final;
    res.mat_id = mat_id;
    res.local_theta = local_theta;
    res.sector_id = sector_id;
    res.z_scroll = z_scroll;
    res.glyph_uv = glyph_uv;
    res.is_ring = is_ring;
    return res;
}

// Surface Normal Estimation via Central Differences
vec3 calc_normal(vec3 p, float scroll_z) {
    const float h = 0.02;
    const vec2 k = vec2(1.0, -1.0);
    return normalize(
        k.xyy * map_tunnel(p + k.xyy * h, scroll_z).dist +
        k.yyx * map_tunnel(p + k.yyx * h, scroll_z).dist +
        k.yxy * map_tunnel(p + k.yxy * h, scroll_z).dist +
        k.xxx * map_tunnel(p + k.xxx * h, scroll_z).dist
    );
}

// 2-Tap Ambient Occlusion Estimation
float calc_ao(vec3 p, vec3 n, float scroll_z) {
    float occ = 0.0;
    float sca = 1.0;
    for (int i = 1; i <= 2; i++) {
        float hr = 0.35 * float(i);
        float d = map_tunnel(p + n * hr, scroll_z).dist;
        occ += (hr - d) * sca;
        sca *= 0.55;
    }
    return clamp(1.0 - 1.8 * occ, 0.0, 1.0);
}

// Exact Analytical Reflection of Surrounding Neon Infrastructure on Chrome Hull
vec3 sample_chrome_reflection(vec3 hit_p, vec3 refl_dir, float scroll_z, float T) {
    // 1. Ray-Cylinder Intersection to find exact reflected tunnel coordinate
    vec3 q_hit = evaluate_deformation(hit_p, scroll_z);
    vec2 p_xy = q_hit.xy;
    vec2 d_xy = refl_dir.xy;
    
    float a = dot(d_xy, d_xy);
    float b = 2.0 * dot(p_xy, d_xy);
    float c = dot(p_xy, p_xy) - TUNNEL_RADIUS * TUNNEL_RADIUS;
    float discr = b * b - 4.0 * a * c;
    
    float t_hit = 6.0;
    if (discr > 0.0 && a > 0.0001) {
        float t_cand = (-b + sqrt(discr)) / (2.0 * a);
        if (t_cand > 0.2) {
            t_hit = t_cand;
        }
    }
    
    vec3 refl_pt = q_hit + refl_dir * t_hit;
    float theta_refl = atan(refl_pt.y, refl_pt.x);
    float z_refl = refl_pt.z + scroll_z;
    
    const float N = 12.0;
    float sector_span = TAU / N;
    float local_theta_refl = mod(theta_refl + sector_span * 0.5, sector_span) - sector_span * 0.5;
    
    // Per-Preset Reflection Lobe and Energy Parameters
    float cyan_lobe = 0.08;
    float ring_lobe = 1.2;
    float amber_lobe = 2.0;
    float refl_mult = 1.0;
    float cyan_refl_amp = 2.2;
    float mag_refl_amp = 2.6;
    float amb_refl_amp = 2.0;
    
    if (energy_mode == 0) { // SUBTLE
        cyan_lobe = 0.06;
        ring_lobe = 0.8;
        amber_lobe = 1.5;
        refl_mult = 0.65;
        cyan_refl_amp = 1.6;
        mag_refl_amp = 2.0;
        amb_refl_amp = 1.5;
    } else if (energy_mode == 1) { // BALANCED (DEFAULT)
        cyan_lobe = 0.035;
        ring_lobe = 0.6;
        amber_lobe = 1.4;
        refl_mult = 0.45;
        cyan_refl_amp = 1.5;
        mag_refl_amp = 1.8;
        amb_refl_amp = 1.3;
    } else { // NUCLEAR (2)
        cyan_lobe = 0.14;
        ring_lobe = 2.2;
        amber_lobe = 3.5;
        refl_mult = 3.8;
        cyan_refl_amp = 3.0;
        mag_refl_amp = 3.8;
        amb_refl_amp = 3.0;
    }
    
    // A) Reflected Dual Cyan Conduit Stripes
    float d_stripe1 = abs(local_theta_refl - 0.08);
    float d_stripe2 = abs(local_theta_refl + 0.08);
    float refl_cyan = smoothstep(cyan_lobe, 0.0, d_stripe1) + smoothstep(cyan_lobe, 0.0, d_stripe2);
    
    // B) Reflected Magenta Neon Rings
    float ring_dist_z = abs(mod(z_refl + 9.0, 18.0) - 9.0);
    float refl_magenta = smoothstep(ring_lobe, 0.0, ring_dist_z);
    
    // C) Reflected Amber '+' Glyphs in Machinery Cavities
    float cavity_dist_z = abs(mod(z_refl + 18.0, 36.0) - 18.0);
    float refl_amber = 0.0;
    if (cavity_dist_z < 6.0 && abs(local_theta_refl) < sector_span * 0.35) {
        refl_amber = smoothstep(amber_lobe, 0.0, cavity_dist_z) * smoothstep(sector_span * 0.35, 0.0, abs(local_theta_refl));
    }
    
    // Combine colored reflection channels
    vec3 refl_color = (COLOR_ENERGY_CYAN * (refl_cyan * cyan_refl_amp)
                     + COLOR_ENERGY_MAGENTA * (refl_magenta * mag_refl_amp)
                     + COLOR_ACCENT_AMBER * (refl_amber * amb_refl_amp)) * refl_mult;
                     
    // Subtle Grazing Shimmer
    float shimmer = pow(max(dot(refl_dir, vec3(0.0, 0.0, -1.0)), 0.0), 3.5);
    refl_color += COLOR_CHROME_HILIGHT * (shimmer * (energy_mode == 2 ? 0.6 : 0.25));
    
    return refl_color;
}

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
    float T = TIME * time_scale;
    float scroll_z = T * travel_speed;
    
    // Reconstruct world-space camera ray
    vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, 1.0, 1.0);
    vec4 view_pos = INV_PROJECTION_MATRIX * ndc;
    view_pos.xyz /= view_pos.w;
    vec3 rd = normalize((INV_VIEW_MATRIX * vec4(view_pos.xyz, 0.0)).xyz);
    vec3 ro = INV_VIEW_MATRIX[3].xyz;
    
    float t = 0.5;
    float hit_mat = 0.0;
    float hit_local_theta = 0.0;
    float hit_sector_id = 0.0;
    float hit_z_scroll = 0.0;
    vec2 hit_glyph_uv = vec2(0.0);
    bool hit_is_ring = false;
    bool hit = false;
    
    vec3 volumetric_glow = vec3(0.0);
    float glow_scale = (energy_mode == 0) ? 0.5 : ((energy_mode == 1) ? 1.0 : 2.5);
    
    for (int step = 0; step < max_steps; step++) {
        vec3 p = ro + rd * t;
        MapResult res = map_tunnel(p, scroll_z);
        
        // Volumetric energy radiance in deep depth
        float glow_falloff = exp(-t * 0.012);
        float ring_wave = smoothstep(0.8, 0.0, abs(mod(res.z_scroll + 9.0, 18.0) - 9.0));
        volumetric_glow += (COLOR_ENERGY_CYAN * 0.0003 + COLOR_ENERGY_MAGENTA * (0.0006 * ring_wave)) * (glow_falloff * glow_scale);
        
        if (res.dist < HIT_EPSILON) {
            hit = true;
            hit_mat = res.mat_id;
            hit_local_theta = res.local_theta;
            hit_sector_id = res.sector_id;
            hit_z_scroll = res.z_scroll;
            hit_glyph_uv = res.glyph_uv;
            hit_is_ring = res.is_ring;
            break;
        }
        
        t += res.dist * 0.85;
        if (t > MAX_DIST) {
            break;
        }
    }
    
    vec3 final_color = COLOR_VOID;
    
    if (hit) {
        vec3 hit_p = ro + rd * t;
        vec3 n = calc_normal(hit_p, scroll_z);
        float ao = calc_ao(hit_p, n, scroll_z);
        vec3 refl_dir = reflect(rd, n);
        
        // Deep Pitch Black Metal Base
        vec3 base_metal = COLOR_CHROME_BASE;
        if (hit_mat == MAT_RING_MAGENTA) {
            base_metal = COLOR_RIB_METAL;
        } else if (hit_mat == MAT_PILLAR_BEVEL) {
            base_metal = COLOR_CHROME_BASE * 1.3;
        } else if (hit_mat == MAT_CAVITY_PANEL) {
            base_metal = COLOR_CHROME_BASE * 0.5;
        }
        
        // Soft directional key light (keeps dark areas truly dark)
        vec3 light_dir = normalize(vec3(0.3, 0.8, -0.5));
        float diff = max(dot(n, light_dir), 0.0) * 0.4 + 0.3;
        
        // Fresnel Reflectivity Curve
        float fresnel_exp = (energy_mode == 0) ? 3.5 : ((energy_mode == 1) ? 3.0 : 2.0);
        float fresnel_weight = (energy_mode == 0) ? 0.4 : ((energy_mode == 1) ? 0.6 : 1.0);
        float fresnel = pow(clamp(1.0 + dot(rd, n), 0.0, 1.0), fresnel_exp);
        
        // Specular Mirror Reflection Calculation
        vec3 reflection_color = sample_chrome_reflection(hit_p, refl_dir, scroll_z, T);
        
        // Black Machine Chrome Composition: Dark Mass + Neon Reflections + Fresnel
        vec3 surface_lit = (base_metal * diff + reflection_color * (0.12 + fresnel_weight * fresnel * 0.6)) * ao;

        // ======================================================================
        // LUMINOUS EMISSION INFRASTRUCTURE (TUNED PER PRESET)
        // ======================================================================
        vec3 emission = vec3(0.0);

        float cyan_amp = (energy_mode == 0) ? 1.4 : ((energy_mode == 1) ? 1.5 : 3.8);
        float wave_amp = (energy_mode == 0) ? 0.8 : ((energy_mode == 1) ? 0.9 : 2.0);
        float mag_amp = (energy_mode == 0) ? 1.8 : ((energy_mode == 1) ? 2.0 : 4.5);
        float amb_amp = (energy_mode == 0) ? 2.0 : ((energy_mode == 1) ? 2.1 : 4.8);
        
        // 1. Dual Parallel Cyan Plasma Conduit Stripes per Sector
        float stripe1 = smoothstep(0.028, 0.008, abs(hit_local_theta - 0.08));
        float stripe2 = smoothstep(0.028, 0.008, abs(hit_local_theta + 0.08));
        float cyan_pattern = stripe1 + stripe2;
        if (cyan_pattern > 0.01) {
            float wave = sin(hit_z_scroll * 0.3 - T * 8.0) * 0.5 + 0.5;
            emission += COLOR_ENERGY_CYAN * (cyan_pattern * (cyan_amp + wave_amp * pow(wave, 3.0)));
        }
        
        // 2. Glowing Magenta Circular Neon Rings
        if (hit_is_ring || hit_mat == MAT_RING_MAGENTA) {
            float ring_local_z = abs(mod(hit_z_scroll + 9.0, 18.0) - 9.0);
            if (ring_local_z < 0.32) {
                float ring_core = smoothstep(0.32, 0.0, ring_local_z);
                emission += COLOR_ENERGY_MAGENTA * (mag_amp * ring_core);
            }
        }
        
        // 3. Amber '+' Cross Glyphs in Cavities
        if (hit_mat == MAT_CAVITY_PANEL) {
            vec2 p_glyph = hit_glyph_uv;
            bool is_cross = (abs(p_glyph.x) < 0.14 && abs(p_glyph.y) < 0.55) || (abs(p_glyph.x) < 0.55 && abs(p_glyph.y) < 0.14);
            if (is_cross) {
                emission += COLOR_ACCENT_AMBER * amb_amp;
            }
        }
        
        final_color = surface_lit + emission;
        
        // Atmospheric Void Fade
        float fog_factor = smoothstep(70.0, MAX_DIST, t);
        final_color = mix(final_color, COLOR_VOID, fog_factor);
    }
    
    final_color += volumetric_glow;
    
    ALBEDO = clamp(final_color, vec3(0.0), vec3(3.0));
}
