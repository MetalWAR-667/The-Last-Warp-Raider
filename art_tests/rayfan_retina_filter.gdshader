shader_type canvas_item;

// Screen-space texture of the scene behind this CanvasItem
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

// Filter controls
uniform bool filter_enabled = true;
uniform float exposure : hint_range(0.1, 2.0) = 0.65;
uniform float highlight_compression : hint_range(0.0, 1.0) = 0.55;
uniform vec4 tint_color : source_color = vec4(0.12, 0.22, 0.32, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.35;
uniform float glow_attenuation : hint_range(0.0, 1.0) = 0.45;

// RAY-FAN MICRO-CUT: TARGET_VISION sensor-mode branch. Reuses the same
// exposure/highlight/glow pass above (fed different profile values from
// GDScript) and only adds this extra cheap monochrome/scanline/interference
// layer -- no second rendering pipeline.
uniform bool target_vision_enabled = false;
uniform float target_mono_strength : hint_range(0.0, 1.0) = 0.85;
uniform float target_scanline_intensity : hint_range(0.0, 1.0) = 0.35;
uniform float target_noise_strength : hint_range(0.0, 0.2) = 0.04;

void fragment() {
	vec4 scene_sample = texture(screen_texture, SCREEN_UV);
	vec3 rgb = scene_sample.rgb;

	if (filter_enabled) {
		// 1. Exposure / Darkening
		rgb *= exposure;

		// 2. Highlight Compression (Reinhard-style soft rolloff on hot regions)
		float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
		if (luma > 0.001) {
			float compressed_luma = mix(luma, luma / (1.0 + luma * 0.8), highlight_compression);
			rgb *= (compressed_luma / luma);
		}

		// 3. Emissive / Glow Attenuation
		float excess = max(0.0, luma - 0.7);
		rgb -= excess * glow_attenuation * (rgb / max(luma, 0.001));
		rgb = max(vec3(0.0), rgb);

		// 4. Lens Tint (Neutral/Cool/Smoke sunglasses tint)
		vec3 tinted_rgb = mix(rgb, rgb * tint_color.rgb * 2.2, tint_strength);
		rgb = mix(rgb, tinted_rgb, tint_strength);

		// 5. TARGET_VISION: synthetic combat sensor overlay -- monochrome
		// cyan/blue shift, screen-space scanlines, tiny interference noise,
		// restrained vignette. Layered on top of steps 1-4 above.
		if (target_vision_enabled) {
			float t_luma = dot(rgb, vec3(0.299, 0.587, 0.114));
			vec3 sensor_tint = vec3(0.25, 0.85, 1.0);
			vec3 mono = t_luma * sensor_tint;
			rgb = mix(rgb, mono, target_mono_strength);

			float scan = sin(SCREEN_UV.y * 1080.0 * PI) * 0.5 + 0.5;
			rgb *= mix(1.0, scan, target_scanline_intensity);

			float noise = fract(sin(dot(SCREEN_UV * vec2(1920.0, 1080.0) + TIME * 60.0, vec2(12.9898, 78.233))) * 43758.5453);
			rgb += (noise - 0.5) * target_noise_strength;

			vec2 vp = (SCREEN_UV - 0.5) * 2.0;
			float vig = 1.0 - dot(vp * 0.5, vp * 0.5);
			rgb *= clamp(vig, 0.75, 1.0);

			rgb = max(vec3(0.0), rgb);
		}
	}

	COLOR = vec4(rgb, 1.0);
}
