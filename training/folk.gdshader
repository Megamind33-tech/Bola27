// The people round the court. Each corner reads its own place from a texture of recorded movements; the upper body turns after the ball.
// UV: the picture. UV2: column in the movements, first row of this person. CUSTOM0: where he stands, and which way he looks. COLOR: a number of his own, whose man (0 nobody's, .5 left, 1 right), dye, what he does (0 stands, 1 sits).
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, skip_vertex_transform;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform highp sampler2D moves : filter_nearest, repeat_disable;
uniform vec3 team : source_color = vec3(0.02, 0.06, 0.3);
uniform vec3 other : source_color = vec3(0.4, 0.02, 0.02);
uniform float joy = 0.0; uniform float woe = 0.0;
uniform vec3 ball = vec3(0.0);
uniform vec3 sun = vec3(0.3, 0.8, 0.3); uniform vec3 bright = vec3(0.6); uniform vec3 sky = vec3(0.6);
uniform float clock = 0.0;
varying vec3 lit; varying flat vec3 shirt; varying float dye;
const float F = 32.0;
void take(float move, float t, ivec2 at, out vec3 p, out vec3 n) { // there and back again
	float s = abs(fract(t) * 2.0 - 1.0) * (F - 1.0); int i = int(s); ivec2 a = at + ivec2(0, int(move) * 32 + i); vec4 u = texelFetch(moves, a, 0), v = texelFetch(moves, a + ivec2(0, min(i + 1, 31) - i), 0); p = mix(u.xyz, v.xyz, fract(s));
	vec2 o = vec2(floor(u.w / 45.0), mod(u.w, 45.0)) / 22.0 - 1.0; n = vec3(o.x, 1.0 - abs(o.x) - abs(o.y), o.y); if (n.y < 0.0) n.xz = (1.0 - abs(n.zx)) * sign(n.xz); n = normalize(n);
}
void vertex() {
	float a = COLOR.r, b = fract(a * 17.3), c = fract(a * 41.7); ivec2 at = ivec2(UV2 + 0.5); bool sits = COLOR.a > 0.5;
	float glad = COLOR.g > 0.75 ? woe : COLOR.g > 0.25 ? joy : max(joy, woe) * 0.8; float up = smoothstep(0.0, 0.045, glad - 0.75 * b) * step(0.02, glad);
	vec3 p, n, q, m; take(sits ? 4.0 : step(0.5, c), clock * (0.10 + 0.04 * b) + a * 7.0, at, p, n);
	if (up > 0.0) { bool claps = sits || fract(a * 29.1) < 0.45; if (sits) { take(4.0, clock * 0.3 + a, at, q, m); q.y += 0.04 * abs(sin(clock * 6.0 + a * 40.0)); } else take(claps ? 2.0 : 3.0, clock * (claps ? 0.42 : 0.21) * (0.9 + 0.2 * b) + a * 5.0, at, q, m); p = mix(p, q, up); n = mix(n, m, up); }
	float way = CUSTOM0.w; vec2 to = ball.xz - CUSTOM0.xz; float look = atan(to.x, to.y) - way; look = clamp(mod(look + PI, TAU) - PI, -1.1, 1.1) * (1.0 - 0.7 * up); float w = way + look * (sits ? smoothstep(0.55, 1.35, p.y) : smoothstep(0.85, 1.6, p.y)) * 0.85; float s = sin(w), k = cos(w);
	float tall = 0.95 + 0.09 * b; p.y *= tall; p = vec3(p.x * k + p.z * s, p.y, p.z * k - p.x * s) + CUSTOM0.xyz; n = normalize(vec3(n.x * k + n.z * s, n.y, n.z * k - n.x * s));
	float foot = 0.62 + 0.38 * smoothstep(0.0, 1.1, p.y - CUSTOM0.y); lit = (sky * (0.95 + 0.25 * n.y) + bright * (0.18 + max(dot(n, sun), 0.0))) * foot * 1.25;
	float h = fract(a * 7.9) * 6.0; vec3 own = h < 1.0 ? vec3(0.62, 0.60, 0.55) : h < 2.0 ? vec3(0.05, 0.06, 0.08) : h < 3.0 ? vec3(0.24, 0.05, 0.05) : h < 4.0 ? vec3(0.10, 0.17, 0.11) : h < 5.0 ? vec3(0.50, 0.30, 0.06) : vec3(0.09, 0.15, 0.28); // what people wear of their own
	shirt = COLOR.g > 0.75 ? other : COLOR.g > 0.25 ? team : own; dye = COLOR.g > 0.25 || b > 0.5 ? COLOR.b : 0.0; VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec4 t = texture(atlas, UV); if (t.a < 0.45) discard; vec3 c = t.rgb; float l = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(c, shirt * clamp(0.35 + l * 2.2, 0.3, 1.35), step(0.5, dye) * 0.95); ALBEDO = c * lit;
}
