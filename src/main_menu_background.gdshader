shader_type canvas_item;

// Subtle 1980s Vector Arcade Grid & Star Drift Background
uniform vec4 bg_color : source_color = vec4(0.012, 0.015, 0.035, 1.0);
uniform vec4 grid_color : source_color = vec4(0.08, 0.35, 0.65, 0.30);
uniform vec4 horizon_glow : source_color = vec4(0.55, 0.12, 0.65, 0.25);
uniform float speed : hint_range(0.1, 2.0) = 0.45;
uniform float grid_density : hint_range(5.0, 40.0) = 22.0;

void fragment() {
    vec2 uv = UV;
    vec2 p = uv * 2.0 - 1.0;
    
    // Background base color
    vec3 col = bg_color.rgb;
    
    // Perspective Floor Grid (bottom half)
    if (p.y > 0.05) {
        float depth = 1.0 / (p.y + 0.01);
        vec2 grid_uv = vec2(p.x * depth * 0.75, depth + TIME * speed);
        vec2 grid_lines = abs(fract(grid_uv * (grid_density * 0.15)) - 0.5) / fwidth(grid_uv * (grid_density * 0.15));
        float line_val = 1.0 - min(min(grid_lines.x, grid_lines.y), 1.0);
        
        float fade = smoothstep(0.05, 0.95, p.y);
        col = mix(col, grid_color.rgb, line_val * grid_color.a * fade);
    }
    
    // Central horizon glow line
    float horizon = 1.0 - smoothstep(0.0, 0.22, abs(p.y - 0.05));
    col += horizon_glow.rgb * horizon_glow.a * horizon;
    
    // Subtle radial vignette
    float vig = 1.0 - dot(p * 0.65, p * 0.65);
    col *= clamp(vig, 0.35, 1.0);
    
    COLOR = vec4(col, 1.0);
}
