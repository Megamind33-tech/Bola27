// Goal net: braided 4.5 mm cord in 120 mm six-sided mesh, as on cup nets (Huck "World Cup" listing). A cord thinner than a pixel fades instead of
// growing, so it never turns to wire. `hit` is the ball, `touch`/`way` are hands, heads and boots pressing on it: the net gives, nothing goes through.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "colour.gdshaderinc"
uniform vec4 hit = vec4(0.0);
uniform vec4 touch[6]; // where, and how deep
uniform vec3 way[6];
varying vec3 l; varying vec2 rim;
void vertex() {
	rim = UV2; vec3 at = VERTEX; float loose = smoothstep(0.0, 0.5, rim.x);
	VERTEX.x += hit.w * 0.45 * exp(-dot(at.yz - hit.yz, at.yz - hit.yz) * 1.2);
	for (int i = 0; i < 6; i++) { vec3 d = at - touch[i].xyz; VERTEX += way[i] * touch[i].w * exp(-dot(d, d) * 5.0) * 1.12; }
	VERTEX += NORMAL * loose * 0.012 * sin(TIME * 1.3 + at.z * 1.7 + at.y * 2.3); // a breath of wind
	l = VERTEX;
}
float cords(vec2 p, out float mid) { // distance to the nearest side of a honeycomb, in mesh widths
	const vec2 s = vec2(1.0, 1.7320508); vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5; vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	vec2 q = abs(dot(h.xy, h.xy) < dot(h.zw, h.zw) ? h.xy : h.zw); mid = q.y; return 0.5 - max(dot(q, s * 0.5), q.x);
}
void fragment() {
	vec2 p = UV / 0.12; float px = max(length(dFdx(p)), length(dFdy(p))) + 0.0001; float mid; float d = cords(p, mid);
	const float R = 0.0195; // half a cord
	float cover = clamp((R + px * 0.5 - d) / px, 0.0, 1.0) * min(1.0, 2.6 * R / px + 0.25);
	float veil = smoothstep(0.22, 0.55, px); float a = mix(cover, 0.15, veil);
	float e = rim.x / 0.012; float w = fwidth(rim.x) / 0.012 + 0.001; float rope = clamp((1.0 - e) / w + 0.5, 0.0, 1.0) * min(1.0, 1.6 / w); // the border rope
	float round_ = sqrt(max(1.0 - min(d / R, 1.0) * min(d / R, 1.0), 0.0)); float near = 1.0 - smoothstep(0.006, 0.02, px);
	float braid = 0.86 + 0.14 * sin((UV.x + UV.y * 1.7) * 1900.0); float lit = mix(0.86, (0.42 + 0.58 * round_) * braid, near) * mix(0.80, 1.0, smoothstep(0.0, 2.4, l.y));
	ALBEDO = to_out(vec3(0.80, 0.81, 0.82) * lit); ALPHA = max(a * 0.95, rope);
}
