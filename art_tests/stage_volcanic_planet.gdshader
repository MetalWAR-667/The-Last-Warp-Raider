shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, blend_mix;

// ==============================================================================
// VOLCANIC DESTINATION PLANET IMPOSTOR SHADER
// Uses authentic volcanic planet texture with analytical 3D sphere normals,
// day/night crescent terminator, lava fissure HDR boost, and atmospheric halo.
// ==============================================================================

uniform sampler2D planet_texture : source_color, filter_linear_mipmap;
uniform vec3 light_direction = vec3(-0.75, 0.45, 0.55);
uniform vec4 atmo_rim_color : source_color = vec4(0.2, 0.7, 1.4, 1.0);       // Cyan/ice atmospheric rim
uniform vec4 lava_glow_color : source_color = vec4(2.5, 0.9, 0.1, 1.0);       // Searing orange lava flare
uniform vec4 halo_color : source_color = vec4(0.1, 0.35, 0.8, 0.4);          // Outer corona
uniform float rim_power : hint_range(0.5, 6.0) = 2.5;
uniform float rim_intensity : hint_range(0.0, 4.0) = 2.2;
uniform float lava_boost : hint_range(0.0, 3.0) = 1.4;
uniform float halo_size : hint_range(1.0, 1.4) = 1.18;
uniform float night_ambient : hint_range(0.0, 0.5) = 0.08;

void fragment() {
	// Center coordinates [-1, 1]
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	
	if (r > 1.0) {
		// Outer atmosphere halo beyond the planet disc
		float halo_factor = smoothstep(halo_size, 1.0, r);
		vec3 halo = halo_color.rgb * halo_factor * halo_color.a * rim_intensity;
		ALBEDO = halo;
		ALPHA = halo_factor * halo_color.a;
	} else {
		// Analytical 3D sphere normal from 2D disc
		float z = sqrt(max(0.0, 1.0 - r * r));
		vec3 norm = normalize(vec3(p.x, -p.y, z));
		vec3 l_dir = normalize(light_direction);
		
		// Sample authored volcanic planet texture
		vec4 tex_color = texture(planet_texture, UV);
		
		// Day / Night terminator
		float NdotL = dot(norm, l_dir);
		float day_factor = smoothstep(-0.2, 0.3, NdotL);
		float illumination = mix(night_ambient, 1.0, day_factor);
		
		// Atmosphere limb rim (Fresnel)
		float fresnel = pow(1.0 - norm.z, rim_power);
		vec3 atmo_rim = atmo_rim_color.rgb * fresnel * rim_intensity * (0.3 + 0.7 * day_factor);
		
		// Detect and boost volcanic fissures / hotspots (warm orange/red hue)
		float lava_mask = clamp((tex_color.r * 1.5 - tex_color.b * 1.2), 0.0, 1.0) * tex_color.r;
		vec3 lava_emission = lava_glow_color.rgb * pow(lava_mask, 2.0) * lava_boost;
		
		// Combine surface illuminated by sunlight + lava flares + atmospheric limb
		vec3 final_color = tex_color.rgb * illumination + lava_emission + atmo_rim;
		
		// Edge antialiasing
		float edge_alpha = smoothstep(1.0, 0.985, r) * tex_color.a;
		
		ALBEDO = final_color;
		ALPHA = max(edge_alpha, fresnel * 0.5 * atmo_rim_color.a);
	}
}
