// A wall of lamps that shows a picture: single lamps from close by, one picture from far away.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D show : source_color, filter_linear; uniform vec2 lamps = vec2(384.0, 216.0); uniform float gain = 1.0;
void fragment() {
	vec2 w = fwidth(UV); vec3 c = vec3(0.0); for (int i = 0; i < 4; i++) c += texture(show, UV + (vec2(float(i % 2), float(i / 2)) - 0.5) * w * 0.5).rgb * 0.25;
	vec2 p = UV * lamps; float far = clamp(max(w.x * lamps.x, w.y * lamps.y) * 1.6, 0.0, 1.0); float d = length(fract(p) - 0.5);
	ALBEDO = c * gain * mix(0.35 + 1.25 * smoothstep(0.55, 0.25, d), 1.0, far) + vec3(0.006, 0.007, 0.010);
}
