shader_type canvas_item;
render_mode blend_mix;

// ==============================================================================
// STAGE 2 VISUAL LAB - NEBULA DEPTH FOUNDATION SHADER (DUAL-PASS DEPTH SPLIT)
// Independent procedural formulation: Finite volumetric layer slices along depth
// Supports near/far slicing for depth compositing around astronomical bodies.
// ==============================================================================

// Tunable Artistic Controls
uniform float u_time = 0.0;
uniform float forward_speed : hint_range(0.05, 5.0) = 0.8;
uniform float cloud_density : hint_range(0.2, 3.0) = 1.0;
uniform float depth_range : hint_range(10.0, 100.0) = 45.0;
uniform int layer_slices : hint_range(4, 24) = 14;

// Depth Splitting for Planet Occlusion
// slice_depth_min/max define which range of z (0.0=near, 1.0=far) this pass renders.
uniform float slice_depth_min : hint_range(0.0, 1.0) = 0.0;
uniform float slice_depth_max : hint_range(0.0, 1.0) = 1.0;
uniform float foreground_occlusion : hint_range(0.0, 1.5) = 1.0;

// Geometry & Variation
uniform float cloud_scale : hint_range(0.2, 4.0) = 1.1;
uniform float scale_variation : hint_range(0.0, 2.0) = 0.6;
uniform float lateral_drift : hint_range(0.0, 2.0) = 0.4;
uniform float rotation_speed : hint_range(0.0, 2.0) = 0.25;

// Appearance & Optical Energy
uniform float cloud_opacity : hint_range(0.05, 1.5) = 0.75;
uniform float cloud_contrast : hint_range(0.5, 4.0) = 1.8;
uniform float cloud_emission : hint_range(0.0, 4.0) = 1.5;
uniform float detail_scale : hint_range(0.5, 6.0) = 2.4;
uniform float detail_strength : hint_range(0.0, 2.0) = 0.85;
uniform float deformation : hint_range(0.0, 2.0) = 0.5;

// Readability / Retina Ring Mask
uniform float center_calm_radius : hint_range(0.0, 1.0) = 0.32;
uniform float center_calm_softness : hint_range(0.05, 1.0) = 0.45;
uniform float center_calm_attenuation : hint_range(0.0, 1.0) = 0.15;
uniform float peripheral_intensity : hint_range(0.0, 3.0) = 1.3;
uniform float master_intensity : hint_range(0.0, 2.0) = 1.0;

// Color Palette Authoring Controls
uniform vec4 base_dark_color : source_color = vec4(0.012, 0.018, 0.045, 1.0);
uniform vec4 energy_color_a : source_color = vec4(0.45, 0.12, 0.75, 1.0);   // Energy Color A
uniform vec4 energy_color_b : source_color = vec4(0.15, 0.70, 0.95, 1.0);   // Energy Color B
uniform vec4 filament_color : source_color = vec4(0.85, 0.95, 1.0, 1.0);    // Core Filament / Highlight
uniform float energy_color_bias : hint_range(-1.0, 1.0) = 0.0;              // -1.0 = All A, +1.0 = All B

// Clean Dave Hoskins Hash 2D -> 4D (CC0)
vec4 hash42(vec2 p) {
	vec4 p4 = fract(vec4(p.xyxy) * vec4(443.897, 441.423, 437.195, 444.129));
	p4 += dot(p4, p4.wzxy + 19.19);
	return fract((p4.xxyz + p4.yzzw) * p4.zywx);
}

// 2D Rotation Helper
vec2 rotate2d(vec2 p, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// Smooth multi-octave gradient noise (Independent Godot implementation)
float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2d(vec2 p) {
	float val = 0.0;
	float amp = 0.55;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	
	for (int i = 0; i < 4; i++) {
		val += amp * smooth_noise(p);
		p = rot * p * 2.02;
		amp *= 0.48;
	}
	return val;
}

void fragment() {
	// 1. Aspect-corrected centered UV coordinates [-1, 1]
	vec2 resolution = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 uv = (UV - 0.5) * 2.0;
	uv.x *= resolution.x / max(resolution.y, 1.0);
	
	// 2. Readability Calm Mask (Suppresses cloud density and emission in center reticle area)
	float dist_from_center = length(uv);
	float calm_mask = smoothstep(center_calm_radius, center_calm_radius + center_calm_softness, dist_from_center);
	float center_factor = mix(center_calm_attenuation, 1.0, calm_mask);
	float peripheral_factor = 1.0 + peripheral_intensity * smoothstep(center_calm_radius, 1.5, dist_from_center);
	
	// 3. Accumulated Volumetric Layer Slices along Depth (Back-to-Front Compositing)
	// If this is the background pass (slice_depth_max >= 0.99), start with base_dark_color.
	// If this is the foreground pass, start with transparent black so it layers cleanly over the planet.
	vec3 accum_color = (slice_depth_max >= 0.99) ? base_dark_color.rgb : vec3(0.0);
	float accum_alpha = 0.0;
	
	float travel_offset = u_time * 0.25 * forward_speed;
	int slices = layer_slices;
	
	for (int i = slices - 1; i >= 0; i--) {
		float slice_fraction = float(i) / float(slices);
		
		// Continuous depth recycling with fractional phase
		float z = fract(slice_fraction - travel_offset); // 1.0 (far) -> 0.0 (near)
		
		// Filter slices outside of the current pass depth range
		if (z < slice_depth_min || z > slice_depth_max) {
			continue;
		}
		
		// Pseudorandom slice seed based on integer cycle index
		float cycle_id = floor(slice_fraction - travel_offset);
		vec4 slice_rnd = hash42(vec2(float(i) * 17.13, cycle_id * 31.41));
		
		// Spatial positioning: far clouds approach, drift laterally outwards
		vec2 drift_offset = (slice_rnd.xy - 0.5) * lateral_drift * 3.5;
		// Projection scaling: closer clouds appear larger and move outward radially
		float persp_scale = mix(3.8, 0.45, z); // Large when near (z=0), small when far (z=1)
		
		// Rotate slice over time
		float rot_angle = (slice_rnd.z * 6.28) + (u_time * rotation_speed * (slice_rnd.w - 0.5));
		vec2 sample_pos = rotate2d(uv * persp_scale + drift_offset, rot_angle);
		
		// Internal cloud distortion / deformation
		if (deformation > 0.001) {
			vec2 warp = vec2(
				smooth_noise(sample_pos * 1.2 + u_time * 0.1),
				smooth_noise(sample_pos * 1.2 + vec2(5.2, 1.3) - u_time * 0.1)
			) - 0.5;
			sample_pos += warp * deformation * 0.8;
		}
		
		// Multi-scale cloud noise evaluation
		float base_n = fbm2d(sample_pos * cloud_scale * (1.0 + (slice_rnd.x - 0.5) * scale_variation));
		float detail_n = smooth_noise(sample_pos * detail_scale * 3.0);
		float cloud_shape = mix(base_n, base_n * (0.6 + 0.8 * detail_n), detail_strength);
		
		// Contrast shaping & thresholding for matter density
		float density_threshold = 0.38 / max(cloud_density, 0.01);
		float density_val = smoothstep(density_threshold, density_threshold + 0.45, cloud_shape);
		density_val = pow(density_val, cloud_contrast);
		
		// Depth envelope: fade in at far distance, expand and fade smoothly as it approaches/passes camera
		float depth_fade = smoothstep(0.01, 0.16, z) * smoothstep(1.0, 0.82, z);
		float effective_opacity = cloud_opacity;
		if (slice_depth_max < 0.99) {
			// Foreground pass: modulate by foreground_occlusion control
			effective_opacity *= foreground_occlusion;
		}
		float slice_alpha = density_val * effective_opacity * depth_fade * center_factor;
		
		if (slice_alpha > 0.002) {
			// Energy A/B blend with user bias (-1.0 = All A, +1.0 = All B)
			float raw_blend = smoothstep(0.2, 0.8, cloud_shape + (slice_rnd.y - 0.5) * 0.3);
			float energy_blend = clamp(raw_blend + energy_color_bias * 0.5, 0.0, 1.0);
			vec3 slice_energy = mix(energy_color_a.rgb, energy_color_b.rgb, energy_blend);
			
			// Filament luminescence in denser core regions
			float filament = pow(smoothstep(0.55, 0.95, cloud_shape), 2.0) * cloud_emission;
			vec3 slice_col = mix(slice_energy, filament_color.rgb, filament * 0.5) + (filament_color.rgb * filament * 0.8);
			
			// Front-to-back alpha blending
			accum_color += slice_col * slice_alpha * (1.0 - accum_alpha) * peripheral_factor;
			accum_alpha += slice_alpha * (1.0 - accum_alpha);
			
			if (accum_alpha >= 0.96) {
				break;
			}
		}
	}
	
	// 4. Final master composite & HDR energy output
	vec3 final_rgb = accum_color * master_intensity;
	final_rgb = max(vec3(0.0), final_rgb);
	
	float out_alpha = (slice_depth_max >= 0.99) ? 1.0 : clamp(accum_alpha * master_intensity, 0.0, 1.0);
	COLOR = vec4(final_rgb, out_alpha);
}