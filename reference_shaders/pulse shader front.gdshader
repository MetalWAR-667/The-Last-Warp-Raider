shader_type spatial;
render_mode blend_add, cull_disabled, depth_draw_never;

// =====================================================
// FORTRESS PULSE RING - Energy Front
// Una descarga que recorre la infraestructura del túnel.
// =====================================================

uniform vec4 color_core : source_color = vec4(1.0, 0.85, 1.0, 1.0);
uniform vec4 color_trail : source_color = vec4(0.45, 0.10, 0.90, 1.0);
uniform float pulse_z : hint_range(-300.0, 300.0) = -100.0;
uniform float pulse_width : hint_range(5.0, 30.0) = 15.0;
uniform float pulse_thickness : hint_range(0.5, 5.0) = 2.0;
uniform float hdr : hint_range(0.1, 30.0) = 8.0;

void fragment() {
    vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    
    // Distance to pulse plane
    float dist_to_pulse = world_pos.z - pulse_z;
    
    // Only emit if within pulse width
    if (abs(dist_to_pulse) > pulse_width) {
        discard;
    }
    
    // Intensity falloff from center
    float center_dist = abs(dist_to_pulse);
    float intensity = 1.0 - (center_dist / pulse_width);
    intensity = pow(intensity, 2.0);
    
    // Ring thickness (only emit near tunnel wall)
    float radius = length(world_pos.xy);
    float ring_dist = abs(radius - 15.5); // approximate tunnel wall
    float ring_intensity = exp(-ring_dist / pulse_thickness);
    
    intensity *= ring_intensity;
    
    // Color gradient from core to trail
    vec3 color = mix(color_trail.rgb, color_core.rgb, intensity);
    
    // Pulse leading edge is brighter
    if (dist_to_pulse > 0.0) {
        float lead_edge = exp(-dist_to_pulse * 0.5);
        color += vec3(0.3, 0.2, 0.4) * lead_edge;
    }
    
    ALBEDO = vec3(0.0);
    EMISSION = color * intensity * hdr;
}