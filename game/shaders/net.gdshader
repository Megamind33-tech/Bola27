// Goal net, 12 cm mesh. Thins into an even veil far away so it never shimmers. `hit` bulges it where the ball lands.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "colour.gdshaderinc"
uniform vec4 hit = vec4(0.0, 0.0, 0.0, 0.0);
varying vec3 l;
void vertex() { l = VERTEX; VERTEX.x += hit.w * 0.45 * exp(-dot(VERTEX.yz - hit.yz, VERTEX.yz - hit.yz) * 1.2); }
void fragment() {
	vec2 p = UV / 0.12; vec2 w = fwidth(p); vec2 d = abs(fract(p) - 0.5); vec2 line = smoothstep(vec2(0.5) - 0.035 - w, vec2(0.5) - 0.035 + w * 0.3, d);
	float far = clamp(max(w.x, w.y) * 1.8 - 0.4, 0.0, 1.0);
	ALBEDO = to_out(vec3(0.62)); ALPHA = mix(max(line.x, line.y) * 0.85, 0.20, far);
}
