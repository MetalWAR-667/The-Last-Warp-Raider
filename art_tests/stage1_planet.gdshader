shader_type spatial;
render_mode unshaded, cull_back;

// ==============================================================================
// DESTINATION PLANET SHADER — STAGE 1 & 2
// Luminous vector atmosphere rim, dark nightside crescent, subtle surface bands
// ==============================================================================

uniform vec4 base_color : source_color = vec4(0.04, 0.03, 0.12, 1.0);     // Dark planetary body
uniform vec4 band_color : source_color = vec4(0.09, 0.07, 0.24, 1.0);     // Latitude bands
uniform vec4 rim_color : source_color = vec4(0.2, 0.85, 1.6, 1.0);        // Electric cyan HDR atmosphere rim
uniform vec4 night_rim : source_color = vec4(0.15, 0.05, 0.35, 1.0);      // Dark side subtle violet rim
uniform vec3 light_direction = vec3(-0.7, 0.4, 0.6);                     // Sun direction in view space
uniform float rim_power : hint_range(0.5, 8.0) = 2.8;
uniform float rim_intensity : hint_range(0.0, 5.0) = 2.4;
uniform float band_frequency : hint_range(1.0, 50.0) = 14.0;
uniform float atmosphere_thickness : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec3 norm = normalize(NORMAL);
	vec3 view_dir = normalize(VIEW);
	vec3 l_dir = normalize(light_direction);
	
	// Fresnel / Rim calculation
	float fresnel = 1.0 - max(dot(norm, view_dir), 0.0);
	float rim = pow(fresnel, rim_power) * rim_intensity;
	
	// Day / Night terminator
	float NdotL = dot(norm, l_dir);
	float day_factor = smoothstep(-0.15, 0.35, NdotL);
	
	// Surface latitude bands
	float latitude = sin(UV.y * band_frequency * 3.14159);
	float band = smoothstep(-0.2, 0.2, latitude);
	vec3 surface = mix(base_color.rgb, band_color.rgb, band * 0.5);
	
	// Apply day illumination to surface
	surface *= (0.15 + 0.85 * day_factor);
	
	// Atmosphere rim: intensely luminous on illuminated limb, restrained on dark limb
	vec3 atmo = mix(night_rim.rgb, rim_color.rgb, day_factor) * rim;
	
	ALBEDO = surface + atmo;
}
