shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
uniform vec3 at = vec3(0.0);
uniform float push = 0.0;
void vertex() { vec3 d = VERTEX - at; VERTEX.x += push * exp(-dot(d, d) * 1.1) * step(0.99, VERTEX.x); }
void fragment() {
	vec2 g = abs(fract(UV / 0.12 - 0.5) - 0.5) * 0.12; vec2 f = fwidth(UV); vec2 w = max(vec2(0.0022), f * 0.6);
	vec2 l = (1.0 - smoothstep(w, w + f, g)) * min(vec2(1.0), 0.0032 / w); // far away the cords thin out to a haze and do not shimmer
	ALBEDO = vec3(0.82); ALPHA = clamp(max(l.x, l.y), 0.0, 1.0) * 0.85;
}
