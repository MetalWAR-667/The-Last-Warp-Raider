shader_type canvas_item;

// ARCADE DISPLAY POLISH I
// Shared fullscreen display-character overlay: fine scanlines + a cheap
// phosphor/fluorescent emission response + near-subconscious flicker.
// Intended to sit as the topmost, mouse-transparent Control in a
// presentation scene (Main Menu / Story Intro), each with its own
// ShaderMaterial instance so parameters can be tuned independently.
//
// Uses Godot 4's screen-texture read (a single cheap backbuffer sample --
// no SubViewport, no multipass, no blur chain) purely to drive a restrained
// brightness-dependent phosphor boost. Everything else is analytical.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float scanline_strength : hint_range(0.0, 1.0) = 0.16;
uniform float scanline_density : hint_range(100.0, 1080.0) = 540.0; // scanline pairs across screen height

uniform float phosphor_strength : hint_range(0.0, 1.0) = 0.20;
uniform vec4 phosphor_tint : source_color = vec4(0.6, 0.8, 1.0, 1.0); // cyan/blue, tiny purple lean

uniform float flicker_strength : hint_range(0.0, 0.2) = 0.02;
uniform float flicker_speed : hint_range(0.0, 10.0) = 5.0;

void fragment() {
    vec4 scene = texture(screen_texture, SCREEN_UV);
    float luminance = dot(scene.rgb, vec3(0.299, 0.587, 0.114));

    // Fine, stable, screen-space scanlines. Multiplicative -- black stays
    // black regardless of strength.
    float scan = 0.5 + 0.5 * cos(SCREEN_UV.y * scanline_density * 2.0 * PI);
    float scanline_darken = mix(1.0, scan, scanline_strength);

    // Phosphor/fluorescent response: only already-bright pixels get a small
    // tinted emission boost, lightly modulated by the scanline pattern so it
    // reads as raster-driven glow rather than a flat color wash. This is a
    // deliberately cheap approximation, not a real bloom pass.
    float bright_mask = smoothstep(0.45, 1.0, luminance);
    vec3 phosphor_boost = phosphor_tint.rgb * bright_mask * phosphor_strength * mix(0.85, 1.15, scan);

    // Extremely subtle overall display flicker -- near-subconscious, no strobe.
    float flicker = 1.0 + sin(TIME * flicker_speed) * flicker_strength;

    vec3 result = scene.rgb * scanline_darken * flicker + phosphor_boost;
    COLOR = vec4(result, 1.0);
}
