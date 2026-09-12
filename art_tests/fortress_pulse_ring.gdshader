shader_type spatial;
render_mode blend_add, cull_disabled, depth_draw_never;

// =====================================================
// FORTRESS PULSE RING - Annular Energy Wavefront
// Un frente anular que viaja por la sección del túnel
// =====================================================

uniform vec4 color_core : source_color = vec4(1.0, 0.85, 1.0, 1.0);
uniform vec4 color_trail : source_color = vec4(0.45, 0.10, 0.90, 1.0);
uniform float tunnel_radius : hint_range(8.0, 32.0) = 16.0;
uniform float pulse_z : hint_range(-300.0, 300.0) = -999.0;
uniform float pulse_width : hint_range(5.0, 40.0) = 20.0;
uniform float pulse_thickness : hint_range(0.5, 6.0) = 2.5;
uniform float hdr : hint_range(0.1, 30.0) = 8.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    
    // Distance to pulse plane
    float dist_to_pulse = world_pos.z - pulse_z;
    
    // Only emit if within pulse longitudinal width
    if (abs(dist_to_pulse) > pulse_width) {
        discard;
    }
    
    // Intensity falloff from pulse center
    float center_dist = abs(dist_to_pulse);
    float intensity = 1.0 - (center_dist / pulse_width);
    intensity = pow(intensity, 2.0);
    
    // Annular ring profile (concentrated around tunnel perimeter)
    float radius = length(world_pos.xy);
    float ring_dist = abs(radius - (tunnel_radius - 0.5));
    float ring_intensity = exp(-ring_dist / pulse_thickness);
    
    intensity *= ring_intensity;
    
    // Color gradient from trail to core
    vec3 color = mix(color_trail.rgb, color_core.rgb, intensity);
    
    // Leading edge forward brightness
    if (dist_to_pulse > 0.0) {
        float lead_edge = exp(-dist_to_pulse * 0.4);
        color += vec3(0.3, 0.2, 0.4) * lead_edge;
    }
    
    ALBEDO = vec3(0.0);
    EMISSION = color * intensity * hdr * fade;
}
