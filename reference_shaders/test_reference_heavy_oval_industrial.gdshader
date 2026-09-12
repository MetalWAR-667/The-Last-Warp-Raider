shader_type spatial;
render_mode unshaded, cull_disabled;

// ==============================================================================
// STUDY EXPERIMENT — "GEOMETRIC BASTARDS INDUSTRIAL COLOR PASS"
// + CURVE / TWIST CONDUIT VALIDATION
//
// Adds a small number of large longitudinal conduits (industrial pipes/tubes)
// as a VISUAL LAYER on top of the validated OVAL mirror-box reference, plus a
// shader-space false-curve / structural-twist deformation shared by the oval
// hull AND the conduits. The oval loop below (structurally identical to
// test_reference_heavy_oval.gdshader through the `O = tanh(...)` line) keeps
// the same ~100 fixed iterations, same accumulation formula, same oval
// geometry (q /= length(vec2(q.x/OVAL_RX, q.y/OVAL_RY))), same tanh
// compression -- curve/twist only pre-transform the sample point `z` feeds
// into those unchanged formulas each iteration (see CURVE + TWIST below).
//
// The conduits are computed AFTER the loop, from values it already produced
// (z, q, t) — no new loop, no per-iteration changes beyond the deformation,
// no SDF/pipe framework. Pipeline, as specified:
//     COLORED CONDUITS -> ALIEN CHROME ENVIRONMENT -> COLOR CONTAMINATION
// i.e. the chrome image forms completely via the existing accumulation +
// tanh, and the conduit color is ADDED on top of that finished image, then
// the whole thing is clamped once for ALBEDO.
//
// THE HACK: `z` is a per-pixel ray direction. Its oval-weighted angle
// atan(z.y/OVAL_RY, z.x/OVAL_RX) is exactly the same "which wall angle is
// this pixel looking at" quantity the oval fold itself uses. A conduit is
// just: "small angular window around a fixed wall angle, bright and
// colored." Because it's a function of ray ANGLE only, it automatically
// recedes to the vanishing point and follows the tunnel into depth for
// free — no pipe mesh, no SDF, no reusable framework.
//
// CURVE + TWIST: `z` is bent/rotated in place, once per loop iteration,
// by an amount that grows smoothly with the accumulated march distance
// `d` (the same `d` already used for `p = d*z`) BEFORE any of the
// unchanged formulas run. Every downstream consumer of `z` this
// iteration (p, m, q, and therefore the oval fold and the panel grid) sees
// the SAME deformed ray, and since the conduits are computed after the
// loop from that loop's final `z`, they inherit the exact same deformation
// the wall ended on — hull and conduits always share one local tunnel
// frame. STRAIGHT + TWIST OFF => curve_amount = 0, twist_amount = 0 => z is
// left bit-identical to the undeformed screen ray, reproducing the
// validated oval exactly.
// ==============================================================================

const float OVAL_RX = 1.0; // must match test_reference_heavy_oval.gdshader's oval weights —
const float OVAL_RY = 1.8; // conduits are placed in the SAME oval-weighted angular space.

// --- False curve / structural twist (shader-space only; gameplay coordinates
// are untouched) ---
uniform int curve_mode : hint_range(0, 2) = 0; // 0=STRAIGHT, 1=LEFT, 2=RIGHT — legacy/back-compat direction display only; NOT read by fragment() below (see curve_amount)
uniform int twist_mode : hint_range(0, 2) = 0; // 0=OFF, 1=MODERATE, 2=STRONG — legacy/back-compat display only; NOT read by fragment() below (see twist_amount)

// CUT 0W: continuous signed curve amplitude, driven every frame from
// fortress_stage.gd's ENTER/HOLD/EXIT envelope (smoothstep-eased, never
// snapped). Replaces the old curve_mode ternary so the bend can animate
// smoothly instead of switching instantly between 0/-0.45/+0.45.
uniform float curve_amount : hint_range(-1.0, 1.0) = 0.0;

// CUT 0Y: continuous twist amount, driven every frame from
// fortress_stage.gd's authored-timeline/debug-override smoothstep transition
// (same pattern as curve_amount above). Replaces the old twist_mode ternary —
// twist can now animate smoothly and be placed musically instead of only
// ever being a static OFF/MODERATE/STRONG snap.
uniform float twist_amount : hint_range(0.0, 2.0) = 0.0;

const float CURVE_FREQ = 0.35;      // how quickly the bend saturates with depth
const float CURVE_STRENGTH_REFERENCE = 0.45; // validated target max amplitude — now supplied continuously via the `curve_amount` uniform above (see FortressStage.CURVE_TARGET_AMOUNT); kept here as documented reference only, not read below
const float TWIST_MODERATE_REFERENCE = 0.06; // validated moderate playable twist — now supplied continuously via the `twist_amount` uniform above; kept here as documented reference only, not read below
const float TWIST_STRONG_REFERENCE = 1.6;    // validated strong/PAPILLA-territory twist — several full turns over the loop's depth range -> visible orbit; reference only, not read below

vec2 rotate2D(vec2 v, float a) {
	float ca = cos(a);
	float sa = sin(a);
	return vec2(v.x * ca - v.y * sa, v.x * sa + v.y * ca);
}

// --- Conduit placement (angles in atan2 radians around the oval-weighted ray) ---
// 4 tubes, manually positionable at runtime by Metal (sandbox [4-7] select,
// arrow keys nudge). Defaults are the values Metal settled on in the runtime
// editor.
// NOTE ON "RADIAL INSET": this shader has no literal radial/depth coordinate
// per conduit — a conduit's position IS an angle in the oval-weighted ray
// field (see THE HACK above), so there is nothing else to offset it along
// without inventing new geometry. WIDTH is exposed instead as the closest
// real, useful secondary knob (how thick the tube reads).
uniform float tube_magenta_angle : hint_range(-3.14159, 3.14159) = -1.65; // top
uniform float tube_orange_angle  : hint_range(-3.14159, 3.14159) = -0.55; // top-right
uniform float tube_cyan_angle    : hint_range(-3.14159, 3.14159) = 0.55;  // bottom-right
uniform float tube_green_angle   : hint_range(-3.14159, 3.14159) = 2.65;  // bottom-left (Metal's tuned value)

// Angular half-width of each tube. Purely angle-based, so it naturally gets
// thicker toward screen edges and converges to a point at the vanishing
// point, like a real wall-mounted pipe receding into perspective.
uniform float tube_magenta_width : hint_range(0.02, 0.3) = 0.095;
uniform float tube_orange_width  : hint_range(0.02, 0.3) = 0.095;
uniform float tube_cyan_width    : hint_range(0.02, 0.3) = 0.095;
uniform float tube_green_width   : hint_range(0.02, 0.3) = 0.095;

const vec3 TUBE_MAGENTA = vec3(2.4, 0.10, 3.0); // purple/magenta
const vec3 TUBE_ORANGE  = vec3(3.2, 1.3, 0.05);
const vec3 TUBE_CYAN    = vec3(0.05, 2.4, 3.2);
const vec3 TUBE_GREEN   = vec3(0.15, 3.2, 0.35); // fluorescent green

uniform bool industrial_pass_enabled = true;

// CUT 0V.3 — DYNAMIC TRAVEL SPEED (corrected authority, take 2)
// CUT 0V.1 seeded the raymarch accumulator `d` with this value. CUT 0V.2's
// mathematical audit found that wrong: `d` only reparameterizes where each
// PER-PIXEL ray (`p = d*z`) starts marching — since `z` differs pixel to
// pixel, a `d` seed shifts every pixel's sample point by a DIFFERENT vector,
// producing anisotropic warp rather than a rigid slide. It also entangled
// travel speed with curve/twist strength, since both `curve_off` and
// `twist_ang` are themselves `d`-driven.
// The correct authority is `p.z` itself: after `p = d*z` is computed (so `d`
// stays a pure per-ray step accumulator, untouched, `curve`/`twist` unaffected),
// `travel_z_offset` is subtracted from ONLY p's z-component, uniformly across
// every pixel — a true world-space depth translation of the sampled
// structure, independent of ray direction, `d`, and curve/twist. `q.z`
// (surface/conduit-band phase) stays on the ambient TIME clock below,
// untouched — a deliberately separate "material crawl rate," not travel.
uniform float travel_z_offset = 0.0;

// Cylindrical pipe shading: the tube's cross-section is shaded with a cosine
// lighting profile whose peak is shifted off-center (like a real round pipe
// lit from one side, not a flat painted stripe) + a thin bright rim at the
// silhouette edge for a solid object-like boundary + periodic joint/flange
// bands crossing the pipe (reads as couplers bolted along its length) + a
// soft glow bleeding onto the surrounding chrome. Also accumulates a
// "gutter" dimming ring just outside the pipe body into `gutter_accum` so
// the hull reads as recessed around it, like the tube is inset into the
// wall rather than floating on it.
vec3 tube_contribution(float ray_angle, float conduit_angle, float width, vec3 color, float q_z, inout float gutter_accum) {
	float da_signed = atan(sin(ray_angle - conduit_angle), cos(ray_angle - conduit_angle));
	float da = abs(da_signed);

	float body = smoothstep(width, width * 0.85, da);

	float lat = clamp(da_signed / width, -1.0, 1.0);
	float cyl_shade = 0.25 + 0.65 * clamp(cos((lat - 0.35) * 1.55), 0.0, 1.0);

	float rim = smoothstep(width * 0.12, 0.0, abs(da - width)) * 0.5;

	float band_pos = fract(q_z * 0.4);
	float dist_to_band = min(band_pos, 1.0 - band_pos);
	float joint = smoothstep(0.09, 0.0, dist_to_band) * 0.9;

	float halo = smoothstep(width * 1.8, width, da) * 0.3;

	gutter_accum += smoothstep(width * 2.2, width, da) * 0.22;

	vec3 body_color = color * body * cyl_shade * (1.0 - joint);
	vec3 rim_color = vec3(1.0) * (rim * body);
	vec3 halo_color = color * halo;

	return body_color + rim_color + halo_color;
}

void vertex() {
	// PLAYER SHIP INTEGRATION FIX (was: vec4(VERTEX.xy, 1.0, 1.0) + render_mode
	// depth_test_disabled): Godot's Forward+ renderer uses a reversed depth
	// buffer (NDC z=0 is the FAR plane, z=1 is NEAR). The original code wrote
	// z=1 (i.e. placed this fullscreen quad at the NEAREST possible depth)
	// and then disabled depth testing to paper over the resulting occlusion
	// mess -- which also meant this background always painted over any real
	// opaque geometry in the scene (e.g. the production PlayerShip),
	// regardless of draw order. Writing the correct FAR-plane depth (z=0)
	// and leaving depth testing enabled (see render_mode above) makes real
	// geometry occlude this background exactly like any other far backdrop,
	// with no change to the rendered pattern itself (the shader's math never
	// reads a projection/depth value, only FRAGCOORD/VIEWPORT_SIZE/TIME).
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec2 iRes = VIEWPORT_SIZE;
	vec2 I = FRAGCOORD.xy;
	float t = TIME * 0.8; // Ambient fog/color breathing + q.z surface-detail phase — NOT the travel authority

	// CUT 0W/0Y: `curve_amount` and `twist_amount` are now the continuous
	// uniforms declared above (no longer derived from curve_mode/twist_mode
	// here) — see each uniform's comment.

	vec4 O = vec4(0.0);
	float d = 0.0; // CUT 0V.3: pure per-ray march accumulator again — untouched by travel speed (see uniform note above)
	float s = 0.0;
	float m = 0.0;
	vec3 p, q, z, k;
	vec4 c = vec4(1.0, 2.0, 3.0, 0.0);

	for (float i = 1.0; i <= 100.0; i += 1.0) {
		z = normalize(vec3(I + I, 0.0) - vec3(iRes.x, iRes.y, iRes.y));

		// FALSE CURVE + STRUCTURAL TWIST -- see header comment. Bends/rotates
		// the sample point in place; everything below this line is byte-for-
		// byte identical to test_reference_heavy_oval.gdshader.
		vec2 curve_off = vec2(curve_amount * tanh(d * CURVE_FREQ), 0.0);
		float twist_ang = twist_amount * d;
		z.xy = rotate2D(z.xy - curve_off, twist_ang);

		p = d * z;
		m = length(abs(z.xy) + sin(t + t) + 0.01 * length(p - z));

		q = abs(z);
		q /= length(vec2(q.x / OVAL_RX, q.y / OVAL_RY));
		k = q;

		q.z += t;                     // surface/conduit-band phase — ambient TIME only, independent of travel speed
		p.z -= travel_z_offset;       // CUT 0V.3: world-space depth translation — the actual travel authority

		s = 0.012 + 0.07 * abs(mix(cos(dot(sin(round(p / 0.9)).yzx, cos(ceil(q / 0.3)))), length(k), 0.1) - i / 100.0);
		d += s;

		O += sin(0.1 * c + i * 0.4) / s + c * 0.05 / m;
	}

	O = tanh(O * O * abs(c / dot(cos(t + p), vec3(5.0))) / 80000.0);

	// Shared wall-angle term for conduit placement, built from the loop's
	// FINAL `z` -- already curved/twisted exactly like the hull's last fold,
	// so hull and conduits share one local tunnel frame.
	vec2 ez = vec2(z.x / OVAL_RX, z.y / OVAL_RY);
	float ray_angle = atan(ez.y, ez.x);

	vec3 industrial = vec3(0.0);
	float hull_dim = 1.0;
	if (industrial_pass_enabled) {
		// Fade out right at the vanishing point so the four tubes don't
		// collapse into one hot dot at screen center.
		float center_fade = smoothstep(0.0, 0.12, length(z.xy));

		float gutter = 0.0;
		industrial += tube_contribution(ray_angle, tube_magenta_angle, tube_magenta_width, TUBE_MAGENTA, q.z, gutter);
		industrial += tube_contribution(ray_angle, tube_orange_angle,  tube_orange_width,  TUBE_ORANGE,  q.z, gutter);
		industrial += tube_contribution(ray_angle, tube_cyan_angle,    tube_cyan_width,    TUBE_CYAN,    q.z, gutter);
		industrial += tube_contribution(ray_angle, tube_green_angle,   tube_green_width,   TUBE_GREEN,   q.z, gutter);

		industrial *= center_fade;
		hull_dim = clamp(1.0 - gutter * center_fade, 0.0, 1.0);
	}

	ALBEDO = clamp(O.rgb * hull_dim + industrial, vec3(0.0), vec3(4.0));
}
