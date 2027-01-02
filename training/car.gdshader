// A car that drives by. COLOR: its colour; COLOR.a in eighths: 0 as it is, 1 painted, 2 glass, 3 a wheel (UV: its axle), 4 a lamp. INSTANCE_CUSTOM: the paint, and how far it has come.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "res://pano.gdshaderinc"
uniform vec3 sun = vec3(0.3, 0.8, 0.3); uniform vec3 haze : source_color = vec3(0.7); uniform float thick = 0.001; uniform vec3 seat = vec3(0.10, 1.20, 0.38); // where the head of the driver is
varying vec3 tint; varying vec3 n_; varying vec3 at; varying flat float kind; varying float far; varying vec3 in_; varying vec3 looks_; varying flat vec3 who_;
void vertex() {
	kind = floor(COLOR.a * 8.0 + 0.5); tint = kind > 0.5 && kind < 1.5 ? INSTANCE_CUSTOM.rgb : COLOR.rgb;
	if (kind > 2.5 && kind < 3.5) { float a = INSTANCE_CUSTOM.a / 0.32, s = sin(a), c = cos(a); vec2 p = VERTEX.xy - UV; VERTEX.xy = UV + vec2(p.x * c - p.y * s, p.x * s + p.y * c); }
	in_ = VERTEX; looks_ = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; who_ = fract(INSTANCE_CUSTOM.rgb * vec3(7.3, 11.7, 17.1) + INSTANCE_CUSTOM.gbr * 5.1);
	n_ = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
// Somebody who sits behind the glass, seen along d from p: an upright shape that always faces who looks. rgb, and how much of it.
vec4 sits(vec3 p, vec3 d, vec3 head, vec3 skin, vec3 cloth) {
	vec3 to = normalize(vec3(d.x, 0.0, d.z)); float t = dot(head - p, to) / max(dot(d, to), 0.05); vec3 q = p + d * t - head; vec2 s = vec2(dot(q, vec3(-to.z, 0.0, to.x)), q.y);
	float body = length(max(abs(s - vec2(0.0, -0.46)) - vec2(0.13, 0.20), 0.0)) - 0.10, face = length(s / vec2(0.085, 0.12)) - 1.0, hair = length((s - vec2(0.0, 0.03)) / vec2(0.097, 0.125)) - 1.0, neck = max(abs(s.x) - 0.05, abs(s.y + 0.14) - 0.08);
	vec3 c = face < 0.0 && s.y < 0.05 || neck < 0.0 ? skin : hair < 0.0 ? vec3(0.03, 0.025, 0.02) : cloth; return vec4(c, t > 0.0 && (body < 0.0 || hair < 0.0 || neck < 0.0) ? 1.0 : 0.0);
}
void fragment() {
	vec3 n = normalize(n_), v = normalize(CAMERA_POSITION_WORLD - at), r = reflect(-v, n); float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	vec3 above = mix(vec3(0.62, 0.72, 0.85), vec3(0.30, 0.45, 0.72), clamp(r.y, 0.0, 1.0)), c; above = mix(vec3(0.20, 0.19, 0.18), above, smoothstep(-0.05, 0.12, r.y)); // what it mirrors: the street below, the sky over it
	vec3 lit = vec3(0.95, 0.90, 0.80) * max(dot(n, sun), 0.0) + vec3(0.36, 0.41, 0.48) * (0.65 + 0.35 * n.y);
	if (kind > 3.5) c = tint; else if (kind > 1.5 && kind < 2.5) {
		vec3 d = normalize(in_ - looks_), skin = mix(vec3(0.10, 0.045, 0.025), vec3(0.50, 0.27, 0.17), who_.x); vec4 a = sits(in_, d, seat, skin, mix(vec3(0.06, 0.08, 0.14), vec3(0.45, 0.42, 0.38), who_.y)); if (a.a < 0.5 && who_.z > 0.5) a = sits(in_, d, seat * vec3(1.0, 0.98, -1.0), skin.rgb * 0.8 + 0.03, mix(vec3(0.35, 0.05, 0.05), vec3(0.10, 0.20, 0.16), who_.x));
		c = mix(tint * 0.35 * lit, a.rgb * (0.30 + 0.35 * lit), a.a) + above * (f + 0.22) * mix(1.0, 0.55, a.a); // the glass mirrors less than he shows
	} else if (kind > 0.5 && kind < 1.5) c = tint * lit + above * f * 0.8 + vec3(0.5) * pow(max(dot(r, sun), 0.0), 60.0); else c = tint * lit;
	c = mix(haze, c, exp(-max(far - 30.0, 0.0) * thick)); ALBEDO = kind > 3.5 ? plain(c * (1.0 + day.z)) : seen(c);
}
