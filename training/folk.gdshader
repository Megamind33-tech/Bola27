// The people round the court and in the street. Each corner reads its own place from a texture of recorded movements; a head is one stiff piece. The upper body turns after the ball.
// VERTEX, NORMAL: a corner of the head in the head's own frame. UV: the picture. UV2: column in the movements (of the head, if it belongs to it: then the row counts from -1 down), first row of this person. CUSTOM0: where he stands, and which way he looks. CUSTOM1: his road, if he walks.
// COLOR: a number of his own, whose man (0 nobody's, .5 left, 1 right), picture (0 body, 0.33 his shirt, 0.67 face), what he does in eighths (0 stands, 1 sits, 2 films, 3 talks, 4 walks).
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, skip_vertex_transform;
#include "res://folk_moves.gdshaderinc"
#include "res://tone.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D faces : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 team : source_color = vec3(0.02, 0.06, 0.3);
uniform vec3 other : source_color = vec3(0.4, 0.02, 0.02);
uniform float joy = 0.0; uniform float woe = 0.0;
uniform vec4 stir = vec4(0.0, 9.0, 0.0, 9.0); // how glad they were before the last thing that happened, and how long ago that was: left, right
float raised(float glad, float b) { return smoothstep(0.0, 0.045, glad - 0.75 * b) * step(0.02, glad); }
uniform vec3 ball = vec3(0.0);
uniform vec3 sun = vec3(0.3, 0.8, 0.3); uniform vec3 bright = vec3(0.6); uniform vec3 sky = vec3(0.6);
global uniform vec4 day;
uniform float stands = 0.0; // 1 = a block of a big stand, put there many times: whose people they are goes by where it is
uniform float dim = 1.0;
uniform vec3 haze : source_color = vec3(0.7); uniform float thick = 0.0;
varying vec3 look_; varying vec2 shade; varying flat vec3 shirt; varying flat float part; varying flat float tone; varying float far;
void vertex() {
	float a = COLOR.r, whose = COLOR.g; vec3 here = CUSTOM0.xyz; float way = CUSTOM0.w;
	if (stands > 0.5) { here = (MODEL_MATRIX * vec4(here, 1.0)).xyz; way += atan(MODEL_MATRIX[2].x, MODEL_MATRIX[2].z); a = fract(a + floor(here.x) * 0.3719 + floor(here.z) * 0.6173); if (whose > 0.25) whose = smoothstep(-5.0, 5.0, here.x) * 0.7 + fract(a * 53.3) * 0.3 > 0.5 ? 1.0 : 0.5; }
	float b = fract(a * 17.3), c = fract(a * 41.7); bool stiff = UV2.y < -0.5; ivec2 at = ivec2(int(UV2.x + 0.5), stiff ? int(-UV2.y - 0.5) : int(UV2.y + 0.5)); int does = int(COLOR.a * 8.0 + 0.5); bool sits = does == 1, walks = does == 4;
	vec3 mood = whose > 0.75 || (whose < 0.25 && woe > joy) ? vec3(woe, stir.zw) : vec3(joy, stir.xy); if (whose < 0.25) mood.xy *= 0.8; // nobody is on his feet at once: each takes his own moment, and half a second to rise
	float up = walks || does == 2 ? 0.0 : max(raised(mood.y, b), min(raised(mood.x, b), smoothstep(0.0, 0.5, mood.z - 0.08 - 0.5 * fract(a * 13.7))));
	vec3 p, n, q, m;
	if (walks) { vec4 s = stroll(CUSTOM1); here += along(way, s); way += s.w; take(5, s.z / CUSTOM1.y, at, stiff, VERTEX, NORMAL, p, n); }
	else take(sits ? 4 : does == 2 ? 6 : does == 3 ? 7 : c > 0.5 ? 1 : 0, clock * (0.10 + 0.04 * b) + a * 7.0, at, stiff, VERTEX, NORMAL, p, n);
	if (stands > 0.5 && sits && b < 0.7) { here += vec3(sin(way), 0.0, cos(way)) * 0.19 * up; sits = up < 0.01; }
	if (up > 0.0) { bool claps = sits || fract(a * 29.1) < 0.45; if (sits) { take(4, clock * 0.3 + a, at, stiff, VERTEX, NORMAL, q, m); q.y += 0.04 * abs(sin(clock * 6.0 + a * 40.0)); } else take(claps ? 2 : 3, clock * (claps ? 0.55 : 0.21) * (0.9 + 0.2 * b) + a * 5.0, at, stiff, VERTEX, NORMAL, q, m); p = mix(p, q, up); n = mix(n, m, up); }
	if (stands > 0.5) p.z = min(p.z, 0.64 - (sits ? 0.0 : 0.19 * up)); // no shoe goes through the wall before the first row
	vec2 to = ball.xz - here.xz; float look = atan(to.x, to.y) - way; look = mod(look + PI, TAU) - PI; look *= walks ? 0.6 * smoothstep(2.0, 1.1, abs(look)) : does == 3 ? 0.35 : 1.0; look = clamp(look, -1.1, 1.1) * (1.0 - 0.7 * up); float w = way + look * 0.9 * (walks ? smoothstep(1.35, 1.6, p.y) : sits ? 0.30 * smoothstep(0.55, 0.95, p.y) + 0.70 * smoothstep(1.04, 1.16, p.y) : 0.30 * smoothstep(0.95, 1.35, p.y) + 0.70 * smoothstep(1.42, 1.53, p.y)); float s = sin(w), k = cos(w);
	float tall = 0.96 + 0.07 * b; p.y *= tall; float high = p.y; p = vec3(p.x * k + p.z * s, p.y, p.z * k - p.x * s) + here; look_ = vec3(n.x * k + n.z * s, n.y, n.z * k - n.x * s); shade = vec2(0.62 + 0.38 * smoothstep(0.0, 1.1, high), 0.0);
	float h = fract(a * 7.9) * 6.0; vec3 own = h < 1.0 ? vec3(0.62, 0.60, 0.55) : h < 2.0 ? vec3(0.05, 0.06, 0.08) : h < 3.0 ? vec3(0.24, 0.05, 0.05) : h < 4.0 ? vec3(0.10, 0.17, 0.11) : h < 5.0 ? vec3(0.50, 0.30, 0.06) : vec3(0.09, 0.15, 0.28); // what people wear of their own
	tone = brown(whose > 0.75 ? tan.y : whose > 0.25 ? tan.x : stands > 0.5 ? (here.x < 0.0 ? tan.x : tan.y) : tan.z, a);
	part = COLOR.b > 0.5 ? 2.0 : COLOR.b > 0.2 && (whose > 0.25 || b > 0.62) ? 1.0 : 0.0; shirt = whose > 0.75 ? other : whose > 0.25 ? team : own; if (whose > 0.25) { float old = fract(a * 23.9); shirt = mix(vec3(dot(shirt, vec3(0.3, 0.59, 0.11))), shirt, 0.86 + 0.14 * old) * (0.74 + 0.26 * fract(a * 61.3)); } VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0); shade.y = stands > 0.5 ? 1.0 : mix(1.0, 0.10 + 0.90 * exp(-max(length(p.xz) - 21.0, 0.0) * 0.10), day.z); far = thick > 0.0 ? 1.0 - exp(-length(VERTEX) * thick) : 0.0;
}
void fragment() {
	vec4 t; if (part > 1.5) t = vec4(texture(faces, UV).rgb, 1.0); else t = texture(atlas, UV);
	if (t.a < 0.45) discard; vec3 c = skinned(t.rgb, tone);
	if (part > 1.5 && tone < 0.99) { vec2 q = fract(UV * vec2(4.0, 6.0)); vec2 e = (q - vec2(0.5, 0.43)) / vec2(0.25, 0.27); float hair = max(smoothstep(1.0, 1.35, length(e)) * smoothstep(0.52, 0.44, q.y), step(0.63, q.y) * step(0.45, q.x)); float g = dot(t.rgb, vec3(0.3, 0.59, 0.11)); c = mix(c, vec3(0.035, 0.028, 0.024) * (0.4 + 2.2 * g), hair); } // and his hair is black
	 float l = dot(c, vec3(0.3, 0.59, 0.11)); if (part > 0.5 && part < 1.5) c = mix(c, shirt * clamp(0.22 + l * 2.0, 0.2, 1.25), 0.95);
	vec3 n = normalize(look_); vec3 lit = (sky * (0.95 + 0.25 * n.y) + bright * (0.18 + max(dot(n, sun), 0.0))) * shade.x * shade.y * 1.25; ALBEDO = mix(c * lit * dim, haze, far);
}
