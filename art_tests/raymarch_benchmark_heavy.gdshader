shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;

// ==============================================================================
// BENCHMARK WORKLOAD B: HEAVY PROCEDURAL REFERENCE (~100 FIXED ITERATIONS)
// Port of reference_shaders/test_reference_heavy.gdshader
//
// EXPERIMENTAL PERFORMANCE BENCHMARK ONLY.
// NOT FOR PRODUCTION ASSETS OR LEVEL IMPLEMENTATION.
// ==============================================================================

uniform bool raymarch_enabled = true;
uniform float time_scale : hint_range(0.1, 3.0, 0.05) = 1.0;

void vertex() {
    POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
    if (!raymarch_enabled) {
        ALBEDO = vec3(0.015, 0.02, 0.04);
    } else {
        float t = TIME * 0.8 * time_scale;
        float d = 0.0;
        float s = 0.0;
        float m = 0.0;
        vec3 p = vec3(0.0);
        vec3 q = vec3(0.0);
        vec3 z = vec3(0.0);
        vec3 k = vec3(0.0);
        vec4 c = vec4(1.0, 2.0, 3.0, 0.0);
        vec4 O = vec4(0.0);

        for (float i = 0.0; i < 100.0; i += 1.0) {
            z = normalize(vec3(FRAGCOORD.xy * 2.0, 0.0) - vec3(VIEWPORT_SIZE.xy, VIEWPORT_SIZE.y));
            p = d * z;
            m = length(abs(z.xy) + sin(t + t) + 0.01 * length(p - z));
            
            q = abs(z);
            q /= max(q.x, q.y);
            k = q;
            q.z += t;
            p.z -= t;
            
            s = 0.012 + 0.07 * abs(mix(cos(dot(sin(round(p / 0.9)).yzx, cos(ceil(q / 0.3)))), length(k), 0.1) - i / 100.0);
            d += s;
            
            O += sin(0.1 * c + i * 0.4) / s + c * 0.05 / m;
        }
        
        O = tanh(O * O * abs(c / dot(cos(t + p), vec3(5.0))) / 80000.0);
        
        ALBEDO = clamp(O.rgb, vec3(0.0), vec3(1.0));
    }
}
