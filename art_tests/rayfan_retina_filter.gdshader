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
	}

	COLOR = vec4(rgb, 1.0);
}
