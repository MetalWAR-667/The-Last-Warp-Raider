shader_type spatial;
render_mode cull_front, depth_draw_opaque;

// =====================================================
// FORTRESS TUNNEL RAYMARCH - Background Infrastructure
// Raymarch dentro del volumen del cilindro para crear
// ilusión de infraestructura real con SDFs simples.
// =====================================================

uniform float tunnel_radius : hint_range(8.0, 32.0) = 16.0;
uniform int raymarch_steps : hint_range(8, 48) = 24;
uniform float step_size : hint_range(0.1, 2.0) = 0.8;
uniform float surface_threshold : hint_range(0.01, 0.5) = 0.15;

// Paleta
uniform vec4 color_panel : source_color = vec4(0.018, 0.014, 0.040, 1.0);
uniform vec4 color_vein : source_color = vec4(0.15, 0.85, 1.00, 1.0);
uniform vec4 color_glyph : source_color = vec4(1.00, 0.45, 0.15, 1.0);
uniform vec4 color_rib : source_color = vec4(0.85, 0.18, 1.00, 1.0);
uniform float hdr : hint_range(0.0, 8.0) = 2.4;

// Pulse reactivity
uniform float pulse_z : hint_range(-300.0, 300.0) = -100.0;
uniform float pulse_reactivity : hint_range(0.0, 5.0) = 2.0;
uniform float pulse_width : hint_range(5.0, 30.0) = 15.0;

// Quality toggle
uniform int quality_level : hint_range(0, 1) = 0; // 0=high, 1=low

// Time for animation
uniform float time_scale : hint_range(0.0, 2.0) = 0.5;

// Hash functions
float hash21(vec2 p) {
    p = fract(p * vec2(127.137, 311.711));
    p += dot(p, p + 34.527);
    return fract(p.x * p.y);
}

float hash31(vec3 p) {
    p = fract(p * vec3(443.897, 441.423, 437.195));
    p += dot(p, p.yzx + 19.19);
    return fract((p.x + p.y) * p.z);
}

// SDF Primitives
float sdCylinder(vec3 p, float radius) {
    return length(p.xy) - radius;
}

float sdBox(vec3 p, vec3 size) {
    vec3 d = abs(p) - size;
    return length(max(d, 0.0)) + min(max(d.x, max(d.y, d.z)), 0.0);
}

float sdRib(vec3 p, float width, float height) {
    return max(abs(p.x) - width, abs(p.y) - height);
}

float sdTube(vec3 p, float radius) {
    return length(p.xy) - radius;
}

// Infrastructure SDF evaluation
float evaluateInfrastructure(vec3 p, float angle, float z) {
    float sdf = 1.0;
    
    // 1. Main tunnel cylinder wall
    float cyl = sdCylinder(p, tunnel_radius);
    sdf = min(sdf, cyl);
    
    // 2. Panel recesses (periodic around circumference and Z)
    float panel_spacing_z = 8.0;
    float panel_spacing_angle = TAU / 12.0;
    
    vec3 panel_center = p;
    panel_center.z = fract(z / panel_spacing_z) * panel_spacing_z - panel_spacing_z * 0.5;
    float angle_cell = fract(angle / panel_spacing_angle) * panel_spacing_angle - panel_spacing_angle * 0.5;
    
    // Convert to local panel space
    float panel_depth = 0.8;
    float panel_width = 3.5;
    float panel_height = panel_spacing_z * 0.7;
    
    vec3 panel_p = vec3(
        (tunnel_radius - panel_depth) * cos(angle_cell) - tunnel_radius,
        (tunnel_radius - panel_depth) * sin(angle_cell),
        panel_center.z
    );
    
    float panel = sdBox(panel_p, vec3(panel_width, panel_depth, panel_height));
    sdf = min(sdf, panel);
    
    // 3. Structural ribs (longitudinal)
    float rib_spacing = TAU / 6.0;
    float rib_angle = fract(angle / rib_spacing) * rib_spacing - rib_spacing * 0.5;
    float rib_dist = abs(rib_angle) * tunnel_radius;
    float rib_width = 0.6;
    float rib_depth = 0.4;
    
    vec3 rib_p = vec3(
        rib_dist - (tunnel_radius - rib_depth),
        0.0,
        0.0
    );
    float rib = sdRib(rib_p, rib_width, rib_depth);
    sdf = min(sdf, rib);
    
    // 4. Tubes/channels (helical)
    float tube_radius = 0.25;
    float tube_helix = 2.0; // turns per unit Z
    float tube_angle = angle + z * tube_helix;
    float tube_dist = abs(fract(tube_angle / TAU) - 0.5) * 2.0 * tunnel_radius;
    
    vec3 tube_p = vec3(
        tube_dist - (tunnel_radius - 0.5),
        0.0,
        0.0
    );
    float tube = sdTube(tube_p, tube_radius);
    sdf = min(sdf, tube);
    
    // 5. Occasional cavities (quality dependent)
    if (quality_level == 0) {
        float cavity_spacing = 25.0;
        float cavity_z = fract(z / cavity_spacing) * cavity_spacing - cavity_spacing * 0.5;
        float cavity_angle = fract(angle / (TAU / 4.0)) * (TAU / 4.0) - (TAU / 8.0);
        
        float cavity_radius = 1.5;
        vec3 cavity_center = vec3(
            (tunnel_radius - 1.0) * cos(cavity_angle),
            (tunnel_radius - 1.0) * sin(cavity_angle),
            cavity_z
        );
        
        float cavity = length(p - cavity_center) - cavity_radius;
        sdf = min(sdf, cavity);
    }
    
    return sdf;
}

// Get emission color based on position
vec3 getEmissionColor(vec3 p, float angle, float z, float sdf) {
    vec3 emission = vec3(0.0);
    
    // Veins (flowing along Z)
    float vein_pattern = sin(z * 0.3 - TIME * time_scale * 3.0 + angle * 2.0);
    vein_pattern = pow(max(vein_pattern, 0.0), 4.0);
    emission += color_vein.rgb * vein_pattern * 1.2;
    
    // Glyphs (sparse, blinking)
    float glyph_spacing_z = 12.0;
    float glyph_spacing_angle = TAU / 8.0;
    
    vec2 glyph_cell = vec2(
        floor(z / glyph_spacing_z),
        floor(angle / glyph_spacing_angle)
    );
    
    float glyph_hash = hash21(glyph_cell);
    if (glyph_hash > 0.7) {
        vec2 glyph_uv = vec2(
            fract(z / glyph_spacing_z),
            fract(angle / glyph_spacing_angle)
        );
        
        float glyph_blink = step(0.5, fract(TIME * 0.8 + glyph_hash * 10.0));
        float glyph_intensity = smoothstep(0.4, 0.2, length(glyph_uv - 0.5)) * glyph_blink;
        emission += color_glyph.rgb * glyph_intensity * 0.8;
    }
    
    // Ribs glow
    float rib_spacing = TAU / 6.0;
    float rib_angle = fract(angle / rib_spacing) * rib_spacing - rib_spacing * 0.5;
    float rib_glow = exp(-abs(rib_angle) * 8.0);
    emission += color_rib.rgb * rib_glow * 0.5;
    
    // Pulse reactivity
    float dist_to_pulse = abs(p.z - pulse_z);
    if (dist_to_pulse < pulse_width) {
        float pulse_influence = 1.0 - (dist_to_pulse / pulse_width);
        pulse_influence = pow(pulse_influence, 2.0);
        emission *= (1.0 + pulse_reactivity * pulse_influence);
    }
    
    return emission;
}

void fragment() {
    // Get ray from camera
    vec3 ro = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
    vec3 rd = normalize(VIEW);
    
    // Intersect with tunnel cylinder
    float a = dot(rd.xy, rd.xy);
    float b = 2.0 * dot(ro.xy, rd.xy);
    float c = dot(ro.xy, ro.xy) - tunnel_radius * tunnel_radius;
    float discriminant = b * b - 4.0 * a * c;
    
    if (discriminant < 0.0) {
        discard;
    }
    
    float sqrt_disc = sqrt(discriminant);
    float t1 = (-b - sqrt_disc) / (2.0 * a);
    float t2 = (-b + sqrt_disc) / (2.0 * a);
    
    if (t2 < 0.0) {
        discard;
    }
    
    float t_enter = max(t1, 0.0);
    float t_exit = t2;
    
    // Raymarch inside cylinder
    float t = t_enter;
    float total_density = 0.0;
    vec3 total_emission = vec3(0.0);
    
    int steps = (quality_level == 0) ? raymarch_steps : (raymarch_steps / 2);
    
    for (int i = 0; i < 48; i++) {
        if (i >= steps) break;
        
        vec3 p = ro + rd * t;
        
        // Convert to cylindrical coordinates
        float angle = atan(p.y, p.x);
        float z = p.z;
        
        // Evaluate infrastructure SDF
        float sdf = evaluateInfrastructure(p, angle, z);
        
        // Accumulate density and emission
        if (sdf < surface_threshold) {
            float density = smoothstep(surface_threshold, 0.0, sdf);
            vec3 emission = getEmissionColor(p, angle, z, sdf);
            
            // Fake AO (darker deeper inside)
            float depth_factor = 1.0 - smoothstep(0.0, tunnel_radius * 0.8, length(p.xy));
            emission *= (0.5 + 0.5 * depth_factor);
            
            total_density += density * step_size * 0.1;
            total_emission += emission * density * step_size * 0.1;
        }
        
        t += step_size;
        
        if (t > t_exit || total_density > 0.95) {
            break;
        }
    }
    
    // Compose final color
    vec3 final_color = total_emission * hdr;
    
    ALBEDO = vec3(0.0);
    EMISSION = final_color;
    ROUGHNESS = 0.8;
}