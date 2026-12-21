shader_type spatial;
// Soft contact shadow for the airport electric buggy. Drawn on a flat quad
// just above the terminal floor, under the car, so the tyres feel planted
// even where the directional light does not reach under the hull.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float strength : hint_range(0.0, 1.0) = 0.62;
// x = across the car, z = along the car, both relative to the quad UV.
uniform vec2 footprint = vec2(1.05, 1.80);

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * footprint;
	// Rounded-rectangle distance gives a footprint with soft corners that
	// follows the running boards and bumpers rather than a plain oval.
	vec2 a = abs(p) - footprint + vec2(0.62, 0.72);
	float d = length(max(a, vec2(0.0))) + min(max(a.x, a.y), 0.0) - 0.62;
	float core = smoothstep(0.62, -0.38, d);
	float halo = smoothstep(1.12, -0.10, d);
	// Slightly darker beneath the body centre, feathered at the bumpers.
	float density = 0.55 + 0.45 * smoothstep(1.05, 0.0, abs(p.y) / footprint.y);
	ALBEDO = vec3(0.008, 0.011, 0.013);
	ALPHA = clamp((core * 0.72 + halo * 0.28) * density * strength, 0.0, 1.0);
}
