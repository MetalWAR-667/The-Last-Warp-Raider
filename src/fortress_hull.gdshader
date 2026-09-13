shader_type spatial;
render_mode unshaded, cull_disabled;

// ==============================================================================
// FORTRESS HULL — production corridor backdrop (project-authored)
//
// A dark industrial tunnel wall with four emissive longitudinal conduits,
// drawn as a far-plane fullscreen backdrop behind the 3D scene. Supports the
// Fortress presentation's continuous curve / twist / travel offsets.
//
// This is an original clean-room implementation built from standard procedural
// techniques (oval polar coordinates, panel seams, smoothstep pipe bands). It
// deliberately does NOT reproduce the previous reference-study raymarch; it
// preserves the production intent: dark industrial hull, readable panel
// structure, emissive conduits, and curve/twist/travel compatibility.
// ==============================================================================

// Legacy direction/strength selectors (kept for material-setup compatibility;
// the continuous amounts below are the actual authority).
uniform int curve_mode : hint_range(0, 2) = 0;
uniform int twist_mode : hint_range(0, 2) = 0;

// Continuous presentation offsets driven by FortressStage each frame.
uniform float curve_amount : hint_range(-1.0, 1.0) = 0.0;
uniform float twist_amount : hint_range(0.0, 2.0) = 0.0;
uniform float travel_z_offset = 0.0;

// Longitudinal conduits (angular placement + angular half-width).
uniform float tube_magenta_angle : hint_range(-3.14159, 3.14159) = -1.65;
uniform float tube_orange_angle  : hint_range(-3.14159, 3.14159) = -0.55;
uniform float tube_cyan_angle    : hint_range(-3.14159, 3.14159) = 0.55;
uniform float tube_green_angle   : hint_range(-3.14159, 3.14159) = 2.65;
uniform float tube_magenta_width : hint_range(0.02, 0.3) = 0.095;
uniform float tube_orange_width  : hint_range(0.02, 0.3) = 0.095;
uniform float tube_cyan_width    : hint_range(0.02, 0.3) = 0.095;
uniform float tube_green_width   : hint_range(0.02, 0.3) = 0.095;

uniform bool industrial_pass_enabled = true;

const vec3 TUBE_MAGENTA = vec3(2.4, 0.10, 3.0);
const vec3 TUBE_ORANGE  = vec3(3.2, 1.3, 0.05);
const vec3 TUBE_CYAN    = vec3(0.05, 2.4, 3.2);
const vec3 TUBE_GREEN   = vec3(0.15, 3.2, 0.35);

// Oval wall weights (kept identical to the previous setup so the tunnel keeps
// its slightly tall cross-section and the conduit angles land in the same
// visual positions).
const float OVAL_RX = 1.0;
const float OVAL_RY = 1.8;

// Wraps an angle delta into [-PI, PI].
float wrap_pi(float a) {
	return atan(sin(a), cos(a));
}

// One glowing pipe at a fixed wall angle. Rounded cross-section shading, a
// bright silhouette rim, periodic couplers, and a soft bleed onto the wall.
vec3 conduit(float wall_angle, float pipe_angle, float width, vec3 color, float depth) {
	float da = abs(wrap_pi(wall_angle - pipe_angle));

	// Rounded pipe body.
	float body = smoothstep(width, width * 0.82, da);
	float lat = clamp(da / max(width, 0.0001), 0.0, 1.0);
	float shade = 0.28 + 0.72 * sqrt(max(0.0, 1.0 - lat * lat)); // cylindrical falloff

	// Bright silhouette rim just inside the pipe edge.
	float rim = smoothstep(width * 0.16, 0.0, abs(da - width * 0.86)) * 0.6;

	// Periodic couplers along the pipe length (depth phase).
	float band = abs(fract(depth * 0.42) - 0.5) * 2.0;
	float coupler = smoothstep(0.12, 0.0, band) * 0.85;

	// Soft glow bleeding onto the surrounding hull.
	float halo = smoothstep(width * 2.0, width, da) * 0.30;

	return color * (body * shade * (1.0 - coupler) + halo) + vec3(1.0) * (rim * body);
}

void vertex() {
	// Fullscreen quad pinned to the far plane. Forward+ uses a reversed depth
	// buffer (0 = far, 1 = near); writing z = 0 with depth testing left enabled
	// lets real 3D geometry correctly occlude this backdrop.
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec2 iRes = VIEWPORT_SIZE;
	// Centered, aspect-corrected screen coordinates (y in roughly [-0.5, 0.5]).
	vec2 uv = (FRAGCOORD.xy - 0.5 * iRes) / iRes.y;
	float t = TIME * 0.8;

	// Oval-weighted polar tunnel coordinates.
	vec2 oval = vec2(uv.x / OVAL_RX, uv.y / OVAL_RY);
	float r = max(length(oval), 0.02);
	float angle = atan(oval.y, oval.x);

	// Depth from inverse radius; travel slides the depth phase.
	float depth = 1.0 / r - travel_z_offset;

	// False curve (angle drift that saturates with depth) + structural twist
	// (angle rotation proportional to depth). Both deform the wall AND the
	// conduits consistently, since conduits are placed in this same space.
	float wall_angle = angle + curve_amount * tanh(depth * 0.35) + twist_amount * depth * 0.5;

	// --- Panel / structural treatment -------------------------------------
	float sector = abs(fract(wall_angle / (TAU / 12.0) + 0.5) - 0.5) * 2.0;
	float ring = abs(fract(depth * 0.5) - 0.5) * 2.0;
	float seam = min(sector, ring);
	float seam_line = smoothstep(0.12, 0.0, seam);

	// Slow material crawl along depth for a subtle "living" hull.
	float crawl = 0.5 + 0.5 * sin(depth * 2.2 + t * 0.6);

	// Dark industrial metal base.
	vec3 hull = vec3(0.026, 0.032, 0.045);
	hull += vec3(0.038, 0.046, 0.064) * crawl;
	hull += vec3(0.20, 0.24, 0.31) * seam_line * 0.24; // seam highlights
	// Gentle edge brightening toward the tunnel mouth / screen edges.
	hull += vec3(0.060, 0.078, 0.110) * smoothstep(0.40, 1.05, r);

	// --- Emissive conduits -------------------------------------------------
	vec3 conduits = vec3(0.0);
	if (industrial_pass_enabled) {
		// Fade at the vanishing point so the four pipes don't collapse into one
		// hot dot at screen center.
		float center_fade = smoothstep(0.0, 0.11, r);
		conduits += conduit(wall_angle, tube_magenta_angle, tube_magenta_width, TUBE_MAGENTA, depth);
		conduits += conduit(wall_angle, tube_orange_angle,  tube_orange_width,  TUBE_ORANGE,  depth);
		conduits += conduit(wall_angle, tube_cyan_angle,    tube_cyan_width,    TUBE_CYAN,    depth);
		conduits += conduit(wall_angle, tube_green_angle,   tube_green_width,   TUBE_GREEN,   depth);
		conduits *= center_fade;
	}

	// Ambient breathing + darken the exact vanishing point.
	float breath = 0.92 + 0.08 * sin(t);
	vec3 col = hull * breath + conduits;
	col *= smoothstep(0.0, 0.05, r);

	ALBEDO = clamp(col, vec3(0.0), vec3(4.0));
}
