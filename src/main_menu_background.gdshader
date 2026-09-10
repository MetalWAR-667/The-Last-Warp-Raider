shader_type canvas_item;

// Subtle 1980s Vector Arcade Grid & Star Drift Background
uniform vec4 bg_color : source_color = vec4(0.012, 0.015, 0.035, 1.0);
uniform vec4 grid_color : source_color = vec4(0.08, 0.35, 0.65, 0.30);
uniform vec4 horizon_glow : source_color = vec4(0.55, 0.12, 0.65, 0.25);
uniform float speed : hint_range(0.1, 2.0) = 0.45;
uniform float grid_density : hint_range(5.0, 40.0) = 22.0;

// HIGH SCORE / CREDITS RECOMPOSITION: opt-in horizontal edge fade (fraction
// of local UV width faded at each side). 0.0 = fully opaque edges, the exact
// existing behavior -- every other user of this shader (Main Menu) leaves
// this at its default and is completely unaffected.
uniform float edge_fade_width : hint_range(0.0, 0.5) = 0.0;

// MAIN MENU BACKGROUND II: scrolling vector mountains near the horizon.
uniform vec4 mountain_color : source_color = vec4(0.15, 0.55, 0.95, 0.85);
uniform float mountain_intensity : hint_range(0.0, 2.0) = 1.0;
uniform float mountain_scroll_speed : hint_range(0.0, 0.3) = 0.04;

// MAIN MENU BACKGROUND II: large distant wireframe planet (foreshadowing the
// Geometric Bastards' world). Cheap analytical wire-ellipse "globe", no mesh.
uniform vec4 planet_color : source_color = vec4(0.35, 0.65, 1.0, 0.8);
uniform vec4 planet_accent_color : source_color = vec4(0.65, 0.35, 0.95, 0.6);
uniform float planet_intensity : hint_range(0.0, 2.0) = 0.85;
uniform vec2 planet_position = vec2(0.55, -0.55);
uniform float planet_scale : hint_range(0.05, 1.0) = 0.34;
uniform float planet_drift_speed : hint_range(0.0, 0.5) = 0.05;

// MAIN MENU BACKGROUND II: discreet twinkling starfield filling the black
// sky above the horizon, plus a rare cheap wireframe comet with a trail.
uniform vec4 star_color : source_color = vec4(0.75, 0.85, 1.0, 0.9);
uniform float star_intensity : hint_range(0.0, 2.0) = 0.8;
uniform float star_twinkle_speed : hint_range(0.0, 5.0) = 1.4;

uniform vec4 comet_color : source_color = vec4(0.85, 0.95, 1.0, 0.9);
uniform float comet_interval : hint_range(3.0, 30.0) = 11.0; // seconds per spawn attempt
uniform float comet_speed : hint_range(0.3, 2.5) = 1.0;

// Cheap deterministic hash, no texture lookups.
float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

// Thin analytical ridge line for one mountain layer (triangle-wave peaks
// scrolling horizontally). Deliberately simple/abstract, never filled.
float mountain_line(vec2 p, float horizon_y, float freq, float amp, float scroll_offset) {
    float scroll = p.x * freq + scroll_offset;
    float tri_a = abs(fract(scroll) - 0.5) * 2.0;
    float tri_b = abs(fract(scroll * 1.9 + 4.1) - 0.5) * 2.0;
    float peak = mix(tri_a, tri_b, 0.35);
    float ridge_y = horizon_y - peak * amp;
    float d = abs(p.y - ridge_y);
    float w = fwidth(p.y) * 1.5 + 0.0015;
    return 1.0 - smoothstep(0.0, w * 3.0, d);
}

// Thin wire outline of an implicit ellipse (x/a)^2 + (y/b)^2 = 1. Cheap
// analytical line, not a true uniform-width SDF -- fine for decorative wire art.
float wire_ellipse(vec2 q, float a, float b, float thickness) {
    a = max(a, 0.04);
    b = max(b, 0.04);
    float d = (q.x * q.x) / (a * a) + (q.y * q.y) / (b * b) - 1.0;
    return 1.0 - smoothstep(0.0, thickness, abs(d));
}

// Sparse, discreet twinkling starfield. Most cells hold no star at all; a
// rare few flare brighter/faster to feel alive without cluttering the sky.
float starfield(vec2 uv) {
    vec2 grid_uv = uv * vec2(46.0, 30.0);
    vec2 cell = floor(grid_uv);
    vec2 f = fract(grid_uv);

    float h = hash21(cell);
    if (h < 0.90) {
        return 0.0; // ~90% of cells stay empty -- keeps it discreet
    }

    vec2 star_pos = vec2(hash21(cell + 11.1), hash21(cell + 47.7));
    float d = length(f - star_pos);

    bool is_flare = h > 0.965; // rare stars that pulse brighter/faster
    float phase = hash21(cell + 91.3) * 6.2831;
    float tw_speed = star_twinkle_speed * (is_flare ? 2.4 : 1.0);
    float twinkle = 0.5 + 0.5 * sin(TIME * tw_speed + phase);
    float brightness = mix(0.3, 1.0, twinkle) * (is_flare ? 1.9 : 0.55);

    float dot_size = is_flare ? 0.022 : 0.011;
    return (1.0 - smoothstep(0.0, dot_size, d)) * brightness;
}

// Cheap random wireframe comet: a bright head + a short fading trail line,
// crossing the sky only during a brief window of an occasional random cycle.
float comet_trail(vec2 p) {
    float cycle = floor(TIME / max(comet_interval, 0.1));
    float seed = hash21(vec2(cycle * 1.7, cycle * 5.3 + 1.0));
    if (seed > 0.55) {
        return 0.0; // most cycles spawn nothing -- appearance stays random/rare
    }

    float local_t = fract(TIME / max(comet_interval, 0.1));
    float travel_fraction = 0.35;
    if (local_t > travel_fraction) {
        return 0.0;
    }
    float t = local_t / travel_fraction;

    vec2 start = vec2(mix(-1.3, -0.5, hash21(vec2(seed, 1.0))), mix(-0.95, -0.30, hash21(vec2(seed, 2.0))));
    vec2 dir = normalize(vec2(1.0, mix(0.15, 0.55, hash21(vec2(seed, 3.0)))));
    vec2 head = start + dir * t * (comet_speed * 1.8);

    float d_head = length(p - head);
    float head_glow = (1.0 - smoothstep(0.0, 0.015, d_head)) * 1.4;

    vec2 to_p = p - head;
    float along = dot(to_p, -dir);
    float perp = length(to_p + dir * along);
    float trail_len = 0.22;
    float trail_mask = clamp(1.0 - along / trail_len, 0.0, 1.0) * step(0.0, along);
    float trail_line = (1.0 - smoothstep(0.0, 0.004, perp)) * trail_mask * 0.8;

    return head_glow + trail_line;
}

void fragment() {
    vec2 uv = UV;
    vec2 p = uv * 2.0 - 1.0;
    float horizon_y = 0.05;

    // Background base color
    vec3 col = bg_color.rgb;

    // Discreet twinkling starfield + rare wireframe comet, confined to the
    // black sky above the horizon (behind the mountains/planet).
    float sky_mask = 1.0 - smoothstep(horizon_y - 0.03, horizon_y + 0.05, p.y);
    float stars = starfield(uv) * star_intensity * sky_mask;
    col += star_color.rgb * star_color.a * stars;
    float comet = comet_trail(p) * sky_mask;
    col += comet_color.rgb * comet_color.a * comet;

    // Vector mountains: two cheap depth layers (far/near) just above the
    // horizon, scrolling slowly. Far layer is dimmer and drifts slower.
    float far_ridge = mountain_line(p, horizon_y - 0.03, 2.2, 0.10, TIME * mountain_scroll_speed * 0.5);
    float near_ridge = mountain_line(p, horizon_y, 3.4, 0.17, TIME * mountain_scroll_speed + 10.0);
    float mountains = (far_ridge * 0.45 + near_ridge * 0.85) * mountain_intensity;
    col += mountain_color.rgb * mountain_color.a * mountains;

    // Wireframe planet: rim + a few "meridians" whose x-radius drifts with
    // TIME to fake a very slow rotation, plus static latitude rings.
    vec2 pq = (p - planet_position) / max(planet_scale, 0.01);
    float p_r = length(pq);
    float p_fade = 1.0 - smoothstep(0.97, 1.05, p_r);

    float p_base = wire_ellipse(pq, 1.0, 1.0, 0.05); // outer rim
    for (int i = 0; i < 3; i++) {
        float ph = planet_drift_speed * TIME + float(i) * 1.05;
        float merid_a = abs(cos(ph)) * 0.98;
        p_base += wire_ellipse(pq, merid_a, 1.0, 0.035) * 0.55;
    }
    p_base += wire_ellipse(pq, 1.0, 0.22, 0.03) * 0.4; // one latitude ring
    float p_accent = wire_ellipse(pq, 1.0, 0.55, 0.03) * 0.5; // restrained purple equator

    col += planet_color.rgb * planet_color.a * (p_base * p_fade * planet_intensity);
    col += planet_accent_color.rgb * planet_accent_color.a * (p_accent * p_fade * planet_intensity);

    // Perspective Floor Grid (bottom half)
    if (p.y > horizon_y) {
        float depth = 1.0 / (p.y + 0.01);
        vec2 grid_uv = vec2(p.x * depth * 0.75, depth + TIME * speed);
        vec2 grid_lines = abs(fract(grid_uv * (grid_density * 0.15)) - 0.5) / fwidth(grid_uv * (grid_density * 0.15));
        float line_val = 1.0 - min(min(grid_lines.x, grid_lines.y), 1.0);

        float fade = smoothstep(0.05, 0.95, p.y);
        col = mix(col, grid_color.rgb, line_val * grid_color.a * fade);
    }

    // Central horizon glow line
    float horizon = 1.0 - smoothstep(0.0, 0.22, abs(p.y - horizon_y));
    col += horizon_glow.rgb * horizon_glow.a * horizon;

    // Subtle radial vignette
    float vig = 1.0 - dot(p * 0.65, p * 0.65);
    col *= clamp(vig, 0.35, 1.0);

    // Optional horizontal edge fade -- opt-in only (default 0.0 preserves the
    // exact existing fully-opaque behavior everywhere this shader is already
    // used, e.g. Main Menu). High Score/Credits uses a nonzero value on its
    // own ShaderMaterial instance so its widened background can fade to
    // transparent at the outer edges instead of hard-cutting, letting the
    // decorative showcase ships remain visible there.
    float edge_alpha = 1.0;
    if (edge_fade_width > 0.0) {
        edge_alpha = smoothstep(0.0, edge_fade_width, uv.x) * smoothstep(0.0, edge_fade_width, 1.0 - uv.x);
    }

    COLOR = vec4(col, edge_alpha);
}
