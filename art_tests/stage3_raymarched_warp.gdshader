shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// ==============================================================================
// STAGE 3 — RAYMARCHED CURVED WARP CORRIDOR (RETINA MELT)
// Procedural raymarched volumetric warp corridor with continuous 3D spatial curvature:
//   - Positioned at Z = -60.0 behind the combat volume
//   - Continuously evolving 3D path: bends left/right, dips, rises, twists with torsion
//   - Non-pipe structural language: segmented rings, longitudinal ribs, photon needles
//   - HARD COMBAT CORE RULE: Center aiming volume remains calm and dark; energy in periphery
//   - STRICT HDR SAFEGUARDS: Soft-saturated emission, pitch-black negative space preserved
// ==============================================================================

uniform float time_scale : hint_range(0.0, 3.0) = 1.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float warp_speed : hint_range(5.0, 60.0) = 32.0;
uniform float tunnel_radius : hint_range(6.0, 35.0) = 18.0;
uniform float curve_amplitude : hint_range(0.0, 25.0) = 11.0;
uniform float torsion_rate : hint_range(0.0, 0.2) = 0.035;
uniform int max_steps : hint_range(16, 64) = 36;

// Vector Arcade Palette
uniform vec4 color_rib_cyan : source_color = vec4(0.1, 1.8, 2.8, 1.0);       // Electric Cyan HDR
uniform vec4 color_rib_magenta : source_color = vec4(2.2, 0.15, 1.6, 1.0);   // Neon Magenta HDR
uniform vec4 color_ring_gold : source_color = vec4(2.5, 1.6, 0.2, 1.0);      // Searing Gold Ring Accents
uniform vec4 color_speedline : source_color = vec4(1.2, 2.4, 3.8, 1.0);      // Hyper-speed needles
uniform vec4 color_deep_void : source_color = vec4(0.004, 0.008, 0.02, 1.0); // Abyssal negative space

varying vec3 v_world_pos;
varying vec3 v_camera_pos;

// Continuous 3D path center function C(z, t)
vec2 get_path_center(float z, float t) {
	// Composed multi-frequency harmonics for continuous organic curvature
	float x = sin(z * 0.028 + t * 1.35) * curve_amplitude * 0.65 
	        + cos(z * 0.012 - t * 0.75) * curve_amplitude * 0.45;
	float y = cos(z * 0.024 + t * 1.05) * curve_amplitude * 0.55 
	        + sin(z * 0.015 - t * 0.55) * curve_amplitude * 0.35;
	return vec2(x, y);
}

// Fast 1D hash
float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_camera_pos = CAMERA_POSITION_WORLD;
}

void fragment() {
	vec3 ray_origin = v_world_pos;
	vec3 ray_dir = normalize(v_world_pos - v_camera_pos);
	
	float t = TIME * time_scale;
	
	vec3 accum_color = color_deep_void.rgb;
	float accum_alpha = 0.0;
	
	float step_size = 4.2;
	float cur_dist = 0.0;
	
	for (int i = 0; i < max_steps; i++) {
		if (accum_alpha >= 0.95 || cur_dist > 160.0) {
			break;
		}
		
		vec3 p = ray_origin + ray_dir * cur_dist;
		float z = p.z;
		
		// Sample curved corridor spine at this depth
		vec2 spine = get_path_center(z, t);
		vec2 rel_p = p.xy - spine;
		float r = length(rel_p);
		float angle = atan(rel_p.y, rel_p.x);
		
		// Torsion twist along corridor
		float theta_twist = angle + z * torsion_rate + t * 0.45;
		
		// ----------------------------------------------------------------------
		// 1. COMBAT CORE RULE: Calm and open in center, high energy in periphery
		// ----------------------------------------------------------------------
		float combat_mask = smoothstep(tunnel_radius * 0.38, tunnel_radius * 0.88, r);
		
		// Distance to structural corridor boundary shell
		float d_shell = abs(r - tunnel_radius);
		
		if (d_shell < 6.5 && combat_mask > 0.01) {
			// ------------------------------------------------------------------
			// 2. STRUCTURAL ELEMENTS: Segmented Rings & Longitudinal Ribs
			// ------------------------------------------------------------------
			// A. Segmented depth rings rushing forward
			float ring_z = fract((z + t * warp_speed) * 0.075);
			float ring_profile = smoothstep(0.06, 0.24, ring_z) * smoothstep(0.94, 0.76, ring_z);
			ring_profile = pow(ring_profile, 3.0);
			
			// B. Longitudinal torsion ribs (8 ribs around perimeter)
			float rib_val = sin(theta_twist * 4.0);
			float rib_profile = pow(smoothstep(0.42, 0.95, rib_val), 3.0);
			
			// C. High-speed photon needles / streaks
			float streak_col = floor(theta_twist * 10.0);
			float streak_rnd = hash11(streak_col);
			float streak_stream = fract(z * 0.25 + streak_rnd * 10.0 + t * warp_speed * 1.1);
			float streak_profile = pow(smoothstep(0.05, 0.2, streak_stream) * smoothstep(0.95, 0.6, streak_stream), 4.0);
			
			// Depth attenuation
			float depth_fade = exp(-cur_dist * 0.015);
			
			// Color synthesis
			float rib_color_phase = sin(theta_twist * 2.0 + t * 1.4);
			vec3 rib_col = mix(color_rib_cyan.rgb, color_rib_magenta.rgb, smoothstep(-0.35, 0.35, rib_color_phase));
			
			vec3 step_emission = vec3(0.0);
			// Ribs
			step_emission += rib_col * rib_profile * 1.5;
			// Rings with searing gold accents
			step_emission += color_ring_gold.rgb * ring_profile * 1.9;
			// Photon speed needles
			step_emission += color_speedline.rgb * streak_profile * 2.6;
			
			// Shell falloff
			float shell_proximity = exp(-d_shell * 0.85);
			float step_density = shell_proximity * combat_mask * depth_fade * 0.16;
			
			// HDR Safeguard: clamp step emission to prevent explosive white blowouts
			step_emission = min(step_emission, vec3(3.2));
			
			accum_color += step_emission * step_density * (1.0 - accum_alpha);
			accum_alpha += step_density;
		}
		
		cur_dist += step_size;
	}
	
	// --------------------------------------------------------------------------
	// 3. FINAL TONE-MAPPING & HDR SAFETY CURVE
	// --------------------------------------------------------------------------
	// Soft saturation curve ensures that even intense peaks do not wash into white fog
	vec3 saturated_output = vec3(
		tanh(accum_color.r * 0.62),
		tanh(accum_color.g * 0.62),
		tanh(accum_color.b * 0.62)
	) * 1.45;
	
	// Subtle center combat vignette to guarantee reticle crispness
	vec2 screen_p = (UV - vec2(0.5)) * 1.8;
	float center_vignette = smoothstep(0.04, 0.45, length(screen_p));
	
	ALBEDO = saturated_output * intensity * center_vignette;
}
