shader_type spatial;
// Chain link: UV in metres. Far away the wires run together into a thin grey veil.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
uniform float mesh_ = 0.085; uniform float veil = 0.15;
uniform vec3 ink = vec3(0.30, 0.31, 0.32);
void fragment() {
	vec2 d = vec2(UV.x + UV.y, UV.x - UV.y) / mesh_; vec2 w = fwidth(d); vec2 e = abs(fract(d) - 0.5); float t = 0.045;
	vec2 l = clamp((e - (0.5 - t) + w * 0.5) / max(w, vec2(0.001)), 0.0, 1.0); float far = clamp(max(w.x, w.y) * 1.2, 0.0, 1.0);
	ALBEDO = ink; ALPHA = mix(max(l.x, l.y) * 0.85, veil, far) * smoothstep(1.8, 3.6, length(VERTEX)); // gone where the camera looks through it from close by
}
