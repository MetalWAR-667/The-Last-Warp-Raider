shader_type canvas_item;
render_mode blend_mix;

// ==============================================================================
// VOLCANIC PLANET IMPOSTOR SHADER (2D CANVAS ITEM)
// Combines authentic volcanic planet texture with spherical normal lighting,
// lava fissure HDR flare, atmosphere limb Fresnel, circular outer corona halo,
// geological breathing glow, and animated lava emissive pulse.
// ==============================================================================

uniform sampler2D planet_texture : source_color, filter_linear_mipmap;
uniform vec3 light_direction = vec3(-0.75, 0.45, 0.55);

// Optical & Color Tuning
uniform vec4 atmo_rim_color : source_color = vec4(0.2, 0.7, 1.4, 1.0);       // Cyan/ice atmospheric rim
uniform vec4 lava_glow_color : source_color = vec4(2.5, 0.9, 0.1, 1.0);       // Searing orange lava flare
uniform vec4 halo_color : source_color = vec4(0.1, 0.35, 0.8, 0.4);          // Outer corona
uniform float rim_power : hint_range(0.5, 6.0) = 2.5;
uniform float rim_intensity : hint_range(0.0, 4.0) = 2.2;
uniform float planet_glow_intensity : hint_range(0.0, 4.0) = 1.4;
uniform float halo_intensity : hint_range(0.0, 4.0) = 1.2;
uniform float halo_radius : hint_range(1.0, 1.8) = 1.28;
uniform float halo_softness : hint_range(0.01, 1.0) = 0.4;
uniform float night_ambient : hint_range(0.0, 0.5) = 0.08;
uniform float planet_opacity : hint_range(0.0, 1.0) = 1.0;
uniform float edge_fade : hint_range(0.0, 0.2) = 0.02;

// Geological Life & Emissive Animation
uniform float u_time = 0.0;
uniform float planet_breath_amount : hint_range(0.0, 0.30) = 0.12;
uniform float planet_breath_speed : hint_range(0.05, 1.0) = 0.25;

uniform float lava_emission_base : hint_range(0.0, 4.0) = 1.4;
uniform float lava_pulse_amount : hint_range(0.0, 0.50) = 0.25;
uniform float lava_pulse_speed : hint_range(0.05, 2.0) = 0.55;
uniform float lava_selectivity : hint_range(0.5, 3.0) = 1.6;

// Debug Mode: Show extracted lava mask
uniform bool show_lava_mask = false;

// The planet disc radius relative to the 1:1 quad half-size (0.55 leaves 45% margin for circular halo)
const float DISC_SCALE = 0.55;

void fragment() {
	// Center coordinates [-1, 1] across the expanded quad
	vec2 p = (UV - vec2(0.5)) * 2.0;
	// Radial distance normalized such that r = 1.0 corresponds exactly to the planet limb
	float r = length(p) / DISC_SCALE;
	
	// Slow smooth atmospheric breathing modulation (calm sine curve)
	float breath_mod = 1.0 + sin(u_time * planet_breath_speed * 6.28318) * planet_breath_amount;
	float effective_halo_intensity = halo_intensity * breath_mod;
	float effective_glow_intensity = planet_glow_intensity * (1.0 + sin(u_time * planet_breath_speed * 6.28318) * (planet_breath_amount * 0.5));
	
	if (r > 1.0) {
		// Outer atmosphere halo / corona beyond the planet disc (pure radial circle)
		if (show_lava_mask) {
			COLOR = vec4(0.0);
		} else {
			float max_halo = halo_radius;
			if (r > max_halo) {
				COLOR = vec4(0.0);
			} else {
				float halo_factor = smoothstep(max_halo, 1.0, r);
				halo_factor = pow(halo_factor, 1.0 / max(halo_softness, 0.01));
				vec3 halo_rgb = halo_color.rgb * halo_factor * effective_halo_intensity * rim_intensity;
				float halo_a = halo_factor * halo_color.a * effective_halo_intensity * planet_opacity;
				COLOR = vec4(halo_rgb, clamp(halo_a, 0.0, 1.0));
			}
		}
	} else {
		// Analytical 3D sphere normal from 2D disc coordinates
		vec2 disc_p = p / DISC_SCALE;
		float z = sqrt(max(0.0, 1.0 - r * r));
		vec3 norm = normalize(vec3(disc_p.x, -disc_p.y, z));
		vec3 l_dir = normalize(light_direction);
		
		// Map disc UV [0, 1] for sampling the planet texture
		vec2 tex_uv = disc_p * 0.5 + vec2(0.5);
		vec4 tex_color = texture(planet_texture, tex_uv);
		
		// Clean Image-Space Lava Mask Extraction:
		// Hot volcanic fissures have high Red + moderate Green, but very low Blue compared to dark crust.
		// Chromatic warm contrast: (R - B) normalized against luminance
		float warm_diff = clamp(tex_color.r * 1.5 - tex_color.b * 1.25, 0.0, 1.0);
		float lava_intensity_raw = pow(warm_diff * tex_color.r, lava_selectivity);
		// Strictly enforce planet alpha authority
		float lava_mask = clamp(lava_intensity_raw, 0.0, 1.0) * tex_color.a;
		
		// Disc antialiasing & edge fade
		float disc_edge = smoothstep(1.0, 1.0 - max(0.005, edge_fade), r);
		float final_alpha = disc_edge * tex_color.a * planet_opacity;
		
		if (show_lava_mask) {
			// Debug View: Show extracted lava mask in high-visibility fiery orange/yellow
			vec3 debug_rgb = mix(vec3(0.02, 0.02, 0.05), vec3(1.0, 0.45, 0.05) * 2.0, lava_mask);
			COLOR = vec4(debug_rgb, final_alpha);
		} else {
			// Day / Night terminator
			float NdotL = dot(norm, l_dir);
			float day_factor = smoothstep(-0.2, 0.3, NdotL);
			float illumination = mix(night_ambient, 1.0, day_factor);
			
			// Atmosphere limb rim (Fresnel)
			float fresnel = pow(1.0 - norm.z, rim_power);
			vec3 atmo_rim = atmo_rim_color.rgb * fresnel * rim_intensity * (0.3 + 0.7 * day_factor);
			
			// Asynchronous Geological Lava Pulse (distinct speed + phase offset from atmospheric breath)
			// Includes subtle secondary micro-harmonic for natural geological fluidity
			float lava_osc1 = sin(u_time * lava_pulse_speed * 6.28318 + 1.8);
			float lava_osc2 = sin(u_time * lava_pulse_speed * 13.1947 + disc_p.x * 2.5) * 0.25;
			float lava_pulse = 1.0 + (lava_osc1 + lava_osc2) * lava_pulse_amount;
			
			float total_lava_boost = lava_emission_base * effective_glow_intensity * lava_pulse;
			vec3 lava_emission = lava_glow_color.rgb * lava_mask * total_lava_boost;
			
			// Combine surface illuminated by sunlight + pulsating lava flares + atmospheric limb
			vec3 surface_rgb = tex_color.rgb * illumination + lava_emission + atmo_rim;
			
			COLOR = vec4(surface_rgb, final_alpha);
		}
	}
}
