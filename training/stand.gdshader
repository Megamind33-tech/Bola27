// The bare terrace under the people: rows of dark seats on concrete steps. UV: metres along, rows up. COLOR.r light, COLOR.g 1 = a stairway.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform vec3 seat : source_color = vec3(0.02, 0.05, 0.14);
void fragment() {
	float f = fract(UV.y), k = clamp(fwidth(UV.y) * 1.5, 0.0, 1.0); vec3 c;
	if (COLOR.g > 0.5) { float s = fract(UV.y * 2.0); c = vec3(0.27, 0.27, 0.265) * mix(mix(0.62, 1.0, smoothstep(0.30, 0.42, s)), 0.86, k); c = mix(c, vec3(0.42, 0.40, 0.30), step(0.90, s) * (1.0 - k)); }
	else c = mix(vec3(0.075, 0.077, 0.08), seat, smoothstep(0.30, 0.40, f) * (1.0 - 0.5 * k)) * mix(0.55, 1.0, f);
	ALBEDO = c * COLOR.r;
}
