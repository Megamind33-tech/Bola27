// One spectator: an upright picture that turns to the camera. The vertex is his place, UV the corner of the picture, COLOR.rg his number, COLOR.a the row's shade.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 team : source_color = vec3(0.045, 0.105, 0.36); // those on the left
uniform vec3 other : source_color = vec3(0.42, 0.03, 0.035); // and on the right
uniform float joy = 0.0; // on the left
uniform float woe = 0.0; // and on the right
uniform vec4 stir = vec4(0.0, 9.0, 0.0, 9.0); // how glad they were before the last thing that happened, and how long ago that was: left, right
uniform float light = 1.0;
#include "res://tone.gdshaderinc"
varying vec2 at; varying flat vec2 cell; varying flat vec2 size; varying flat vec4 how; varying float high; varying flat float whose;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec2 id = floor(COLOR.rg * 255.0 + 0.5); float a = h(id), b = h(id + 31.7), c = h(id + 73.1), e = h(id + 117.9);
	whose = step(0.5, smoothstep(-5.0, 5.0, w.x) * 0.7 + c * 0.3); vec3 mood = whose > 0.5 ? vec3(woe, stir.zw) : vec3(joy, stir.xy); float glad = mood.z > 0.3 + 0.5 * e ? mood.x : mood.y; float up = step(1.0 - glad * 0.9 - 0.05, b); bool fan = c < 0.52;
	float n = up > 0.5 ? (fan ? 64.0 + floor(a * 9.0) : 76.0 + floor(a * 17.0)) : (fan ? floor(a * 24.0) : 24.0 + floor(a * 40.0)); bool gone = e < 0.03;
	vec3 to = CAMERA_POSITION_WORLD - w; vec3 right = normalize(vec3(to.z, 0.0, -to.x)); size = up > 0.5 ? vec2(1.3, 2.6) : vec2(1.3); float tall = 0.94 + 0.12 * a;
	w += right * (b - 0.5) * 0.14; w.y += (c - 0.5) * 0.08 + up * glad * 0.24 * abs(sin(TIME * (3.2 + e * 1.8) + a * 40.0)) + (1.0 - up) * 0.02 * sin(TIME * (0.6 + a) + b * 40.0);
	float turn = e > 0.5 ? -1.0 : 1.0; w += (right * UV.x * turn * size.x + vec3(0.0, UV.y * size.y, 0.0)) * tall * (gone ? 0.0 : 1.0); high = UV.y * size.y;
	at = vec2(UV.x + 0.5, 1.0 - UV.y); cell = up > 0.5 ? vec2(mod(n - 64.0, 16.0), 2.0 + floor((n - 64.0) / 16.0)) : vec2(mod(n, 16.0), floor(n / 16.0)); size = up > 0.5 ? vec2(0.0625, 0.25) : vec2(0.0625, 0.125);
	how = vec4(fan ? 1.0 : 0.0, light * COLOR.a * (0.74 + 0.28 * e), b, brown(whose > 0.5 ? tan.y : tan.x, fract(c * 7.3 + a)));
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec4 t = texture(atlas, (cell + clamp(at, vec2(0.01), vec2(0.99))) * size, -0.6); if (t.a < 0.42) discard;
	vec3 c = skinned(t.rgb, how.w); float most = max(c.r, max(c.g, c.b)), least = min(c.r, min(c.g, c.b)); float cloth = how.x * smoothstep(0.14, 0.30, least) * (1.0 - smoothstep(0.12, 0.30, (most - least) / max(most, 0.01)));
	c = mix(c, (how.z < 0.72 ? (whose > 0.5 ? other : team) : vec3(0.62, 0.62, 0.60)) * most * 1.25, cloth);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.0);
	ALBEDO = c * how.y * mix(0.42, 1.0, smoothstep(0.15, 0.72, high));
}
