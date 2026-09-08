shader_type sky;

// ==============================================================================
// STAGE 1 FORWARD DEPTH STARFIELD SHADER (PRODUCTION SKY SHADER)
// Reference Authority: "Interstellar" by Hazel Quantock (CC0 / Public Domain)
// Ported and adapted for Godot 4.7.1 Forward+ Environment Sky Background
// Profile 1 / DEF Authoritative Visual Frozen State
// ==============================================================================

// Tunable Artistic Controls (Authored Profile 1 / DEF)
uniform float u_time = 0.0;
uniform float speed : hint_range(0.05, 5.0) = 1.05;
uniform float density : hint_range(0.2, 3.0) = 1.0;
uniform float streak_length : hint_range(0.1, 5.0) = 1.30;
uniform float depth_range : hint_range(10.0, 100.0) = 49.0;
uniform float brightness : hint_range(0.1, 5.0) = 2.65;
uniform float chromatic_separation : hint_range(0.0, 3.0) = 1.55;

// Combat Core / Retina Ring Readability
uniform float center_calm_radius : hint_range(0.0, 1.0) = 0.87;
uniform float center_calm_softness : hint_range(0.05, 1.0) = 0.75;
uniform float center_calm_attenuation : hint_range(0.0, 1.0) = 0.20; // 0 = empty center, 1 = uniform
uniform float peripheral_intensity : hint_range(0.0, 3.0) = 1.55;
uniform float master_intensity : hint_range(0.0, 2.0) = 0.90;

// Color Language: White + Cool White + Cyan Bias
uniform vec4 base_star_color : source_color = vec4(0.92, 0.96, 1.0, 1.0);
uniform vec4 tint_color : source_color = vec4(0.25, 0.85, 1.0, 1.0);

// Inexpensive robust PRNG Hash (Dave Hoskins hash without sine, CC0)
vec4 hash42(vec2 p) {
	vec4 p4 = fract(vec4(p.xyxy) * vec4(443.897, 441.423, 437.195, 444.129));
	p4 += dot(p4, p4.wzxy + 19.19);
	return fract((p4.xxyz + p4.yzzw) * p4.zywx);
}

void sky() {
	// In Godot 4 sky shaders:
	// EYEDIR is the 3D ray direction vector from the camera into the sky sphere
	// SCREEN_UV is the normalized screen space coordinate [0.0, 1.0]
	vec2 uv = (SCREEN_UV - 0.5) * 2.0;
	if (abs(EYEDIR.z) > 0.0001) {
		uv = vec2(EYEDIR.x, -EYEDIR.y) / abs(EYEDIR.z);
	}
	
	// 2. Radial ray projection
	vec3 ray = vec3(uv, 1.0);
	
	// Step along grid-aligned ray (Hazel Quantock voxel step normalization)
	vec3 stp = ray / max(abs(ray.x), max(abs(ray.y), 0.0001));
	
	// 3. Time & Speed calculations
	float offset = u_time * 0.5 * speed;
	float speed_mod = (cos(offset * 0.5) + 1.0) * streak_length;
	float effective_speed = max(speed_mod + 0.12, 0.05);
	float chromatic_offset = speed_mod * 0.5 * chromatic_separation;
	
	// 4. Center Calm / Combat Core Mask & Peripheral Energy
	float dist_from_center = length(uv);
	float calm_mask = smoothstep(center_calm_radius, center_calm_radius + center_calm_softness, dist_from_center);
	float center_factor = mix(center_calm_attenuation, 1.0, calm_mask);
	float peripheral_factor = 1.0 + peripheral_intensity * smoothstep(center_calm_radius, 1.6, dist_from_center);
	
	// 5. Multi-step Starfield accumulation along ray
	vec3 col = vec3(0.0);
	vec3 pos = 2.0 * stp + 0.5;
	
	// Density grid scaling
	float grid_scale = density * 1.0;
	
	// 22 depth steps along ray
	for (int i = 0; i < 22; i++) {
		vec2 cell = floor(pos.xy * grid_scale);
		vec4 rnd = hash42(cell);
		
		// Star population probability based on density
		if (rnd.w < 0.78) {
			float z = fract(rnd.x - offset);
			float d = depth_range * z - pos.z;
			
			// Radial star kernel within grid cell
			vec2 fract_pos = fract(pos.xy * grid_scale) - 0.5;
			float star_kernel = pow(max(0.0, 1.0 - 7.5 * length(fract_pos)), 2.2);
			
			// Chromatic separation along streak vector
			vec3 c = max(vec3(0.0), vec3(
				1.0 - abs(d + chromatic_offset) / effective_speed,
				1.0 - abs(d) / effective_speed,
				1.0 - abs(d - chromatic_offset) / effective_speed
			));
			
			// Tone with base cool white and cyan accent
			vec3 star_rgb = mix(c, c * base_star_color.rgb * mix(vec3(1.0), tint_color.rgb, 0.35), 0.75);
			
			// Near/far depth attenuation: brighter when close, fade near camera plane
			float depth_fade = (1.0 - z) * smoothstep(0.02, 0.12, z);
			
			col += 1.8 * depth_fade * star_rgb * star_kernel;
		}
		
		pos += stp;
	}
	
	// 6. Apply brightness, center calm mask, peripheral intensity & master multiplier
	vec3 final_color = col * brightness * center_factor * peripheral_factor * master_intensity;
	
	// Base deep space ambient darkness
	final_color = max(vec3(0.015, 0.02, 0.05), final_color);
	
	COLOR = final_color;
}