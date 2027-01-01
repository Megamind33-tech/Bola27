// A car that drives by. COLOR: its colour; COLOR.a in eighths: 0 as it is, 1 painted, 2 glass, 3 a wheel (UV: its axle), 4 a lamp. INSTANCE_CUSTOM: the paint, and how far it has come.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "res://pano.gdshaderinc"
uniform vec3 sun = vec3(0.3, 0.8, 0.3); uniform vec3 haze : source_color = vec3(0.7); uniform float thick = 0.001;
varying vec3 tint; varying vec3 n_; varying vec3 at; varying flat float kind; varying float far;
void vertex() {
	kind = floor(COLOR.a * 8.0 + 0.5); tint = kind > 0.5 && kind < 1.5 ? INSTANCE_CUSTOM.rgb : COLOR.rgb;
	if (kind > 2.5 && kind < 3.5) { float a = INSTANCE_CUSTOM.a / 0.32, s = sin(a), c = cos(a); vec2 p = VERTEX.xy - UV; VERTEX.xy = UV + vec2(p.x * c - p.y * s, p.x * s + p.y * c); }
	n_ = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	vec3 n = normalize(n_), v = normalize(CAMERA_POSITION_WORLD - at), r = reflect(-v, n); float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	vec3 above = mix(vec3(0.62, 0.72, 0.85), vec3(0.30, 0.45, 0.72), clamp(r.y, 0.0, 1.0)), c; above = mix(vec3(0.20, 0.19, 0.18), above, smoothstep(-0.05, 0.12, r.y)); // what it mirrors: the street below, the sky over it
	vec3 lit = vec3(0.95, 0.90, 0.80) * max(dot(n, sun), 0.0) + vec3(0.36, 0.41, 0.48) * (0.65 + 0.35 * n.y);
	if (kind > 3.5) c = tint; else if (kind > 1.5 && kind < 2.5) c = tint * 0.35 * lit + above * (f + 0.22); else if (kind > 0.5 && kind < 1.5) c = tint * lit + above * f * 0.8 + vec3(0.5) * pow(max(dot(r, sun), 0.0), 60.0); else c = tint * lit;
	c = mix(haze, c, exp(-max(far - 30.0, 0.0) * thick)); ALBEDO = kind > 3.5 ? plain(c * (1.0 + day.z)) : seen(c);
}
