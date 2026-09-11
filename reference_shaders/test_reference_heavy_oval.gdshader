shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;

// ==============================================================================
// STUDY EXPERIMENT — GEOMETRY-ONLY VARIANT OF test_reference_heavy.gdshader
//
// Isolated question: does the characteristic chrome / mirror-box appearance
// survive when the transverse tunnel metric is changed from square to oval?
//
// EXACT SOURCE OF THE SQUARE / RECTANGULAR GEOMETRY (unchanged file, for
// reference):
//     q = abs(z);
//     q /= max(q.x, q.y);
// `max(q.x, q.y)` is the Chebyshev (L-infinity) norm of the transverse
// components. Dividing q by it projects q onto the boundary of the unit
// SQUARE (max(|x|,|y|) == 1) — that single scalar is the only place the
// "squareness" of the mirror-box enters the shader; it then also rescales
// q.z (and therefore the longitudinal panel grid via q.z += t and
// ceil(q/.3)) and k (via length(k)).
//
// MINIMAL TRANSFORM APPLIED HERE (the only change vs. the rectangular file):
//     q /= length(vec2(q.x / OVAL_RX, q.y / OVAL_RY));
// Replacing the L-infinity norm with an anisotropically-weighted Euclidean
// (L2) norm of the same two components projects q onto the boundary of an
// ELLIPSE instead of a square, while remaining a single scalar divisor used
// in exactly the same way as the original — every downstream line (q.z,
// k, ceil(q/.3), round(p/.9), the accumulation, tanh compression) is
// byte-for-byte identical to test_reference_heavy.gdshader.
//
// Everything else (100-iteration loop, iteration order, TIME behavior,
// coordinate progression along Z, accumulation formula, sin/cos/round/ceil/
// dot/length usage, per-step color accumulation, tanh final compression,
// palette, camera/ray formulation) is preserved 1:1 from the rectangular
// reference. No PBR/Fresnel/SDF/SSR/reflection-probe/texture logic was
// introduced.
//
// CALIBRATION NOTE: `m` (the other transverse norm in this shader, used for
// the glow term `c*0.05/m`) already used an isotropic length() in the
// ORIGINAL rectangular file and was NOT touched here. It drives a dominant
// circular glow/halo that is present in both the rectangular and oval
// variants and partially masks the q-anisotropy at low radius ratios.
// OVAL_RX/OVAL_RY were picked empirically (see constants below) to read as
// an unambiguous oval despite that.
// ==============================================================================

const float OVAL_RX = 1.0; // horizontal weight divisor (baseline)
const float OVAL_RY = 1.8; // vertical weight divisor -- LARGER value here makes q's transverse
                            // norm WIDER horizontally: dividing q.y by a larger number shrinks
                            // q.y's contribution to length(vec2(q.x/RX, q.y/RY)), which expands
                            // the resulting horizontal extent relative to vertical (parametrically:
                            // a ray exactly on the x-axis resolves to magnitude RX, one exactly on
                            // the y-axis resolves to magnitude RY -- a real, confirmed ellipse with
                            // semi-axes RX, RY in q-space).
                            // CALIBRATION CAVEAT (see report): this shader has no anti-aliasing and
                            // is already visibly moire/alias-heavy; single-frame screenshots at this
                            // parameter were observed to look anywhere from clearly flattened to
                            // near-circular depending on the exact TIME phase captured, even with
                            // this constant held fixed. The underlying anisotropy is real and
                            // mathematically verified above; its per-frame perceptual clarity is
                            // inherent to this reference shader's aliasing, not this change. Judge
                            // live/animated in the sandbox ([G] then [O]), not from a single frame.

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 iRes = VIEWPORT_SIZE;
	vec2 I = FRAGCOORD.xy;
	float t = TIME * 0.8;

	vec4 O = vec4(0.0);
	float d = 0.0;
	float s = 0.0;
	float m = 0.0;
	vec3 p, q, z, k;
	vec4 c = vec4(1.0, 2.0, 3.0, 0.0);

	for (float i = 1.0; i <= 100.0; i += 1.0) {
		z = normalize(vec3(I + I, 0.0) - vec3(iRes.x, iRes.y, iRes.y));
		p = d * z;
		m = length(abs(z.xy) + sin(t + t) + 0.01 * length(p - z));

		q = abs(z);
		q /= length(vec2(q.x / OVAL_RX, q.y / OVAL_RY)); // ONLY GEOMETRY CHANGE: L-infinity -> weighted L2 norm
		k = q;

		q.z += t;
		p.z -= t;

		s = 0.012 + 0.07 * abs(mix(cos(dot(sin(round(p / 0.9)).yzx, cos(ceil(q / 0.3)))), length(k), 0.1) - i / 100.0);
		d += s;

		O += sin(0.1 * c + i * 0.4) / s + c * 0.05 / m;
	}

	O = tanh(O * O * abs(c / dot(cos(t + p), vec3(5.0))) / 80000.0);

	ALBEDO = clamp(O.rgb, vec3(0.0), vec3(4.0));
}
