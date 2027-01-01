// Fireworks, fountains of sparks, flares and their smoke. Nothing is worked out on the processor: each quad finds its own place from the time it was born. what: 0 a shell in the sky, 1 a fountain, 2 a flare in a hand.
// VERTEX: corner of the quad (x -1..1, y 0..1). CUSTOM0: three numbers of its own, and its part: 0 spark, 1 what climbs, 2 light, 3 smoke, 4 light on the floor. Instance: 0 [burst at, kind, seed, radius]; 1, 2 [from, to, strength, seed].
// What shines is added to the picture (alpha 0), smoke covers it.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;
uniform int what = 0; uniform float clock = 0.0; uniform float day = 0.5; uniform float gain = 1.0;
uniform sampler2D puff : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec4 ink; varying flat float shape; varying vec2 at; varying flat vec2 cell;
const float TAU_ = 6.2831853;
float hash(float x) { return fract(sin(x * 91.3458) * 47453.5453); }
vec3 fly(vec3 dir, float far, float k, float fall, float t) { float e = 1.0 - exp(-k * t); return dir * far * e - vec3(0.0, fall * (t / k - e / (k * k)), 0.0); }
vec3 streak(vec3 a, vec3 b, float wide, vec2 corner) { // from a to b in the eye's own frame, never thinner than a dot of the screen
	vec3 v = b - a; vec2 d = v.xy; float l = length(d); d = l > 1e-4 ? d / l : vec2(0.0, 1.0); float w = max(wide, -b.z * 0.0011); vec3 p = mix(a - vec3(d, 0.0) * w, b + vec3(d, 0.0) * w, corner.y); return p + vec3(vec2(-d.y, d.x) * corner.x * w, 0.0);
}
vec3 board(vec3 c, float big, float turn, vec2 corner) { vec2 q = vec2(corner.x, corner.y * 2.0 - 1.0); float s = sin(turn), k = cos(turn); return c + vec3(mat2(vec2(k, s), vec2(-s, k)) * q * big, 0.0); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec4 r = CUSTOM0, c = INSTANCE_CUSTOM; vec2 q = VERTEX.xy; int part = int(r.w + 0.5); vec3 col = COLOR.rgb; ink = vec4(0.0); shape = 0.0; at = vec2(q.x, q.y * 2.0 - 1.0); cell = floor(vec2(r.x, r.y) * 1.999); VERTEX = vec3(0.0, 0.0, 1.0); NORMAL = vec3(0.0, 0.0, 1.0); // not seen unless something below says so
	if (what == 0) {
		float t = clock - c.x; int kind = int(c.y + 0.5); float far = c.w; // 0 a ball of stars, 1 a willow, 2 stars that crackle, 3 a ring
		if (part == 0 && t > 0.0) {
			float long = (kind == 1 ? 3.6 : kind == 2 ? 2.6 : 2.2) * (0.8 + 0.4 * r.z); if (t < long) {
				float z = r.x * 2.0 - 1.0, a = r.y * TAU_; vec3 dir = vec3(sqrt(1.0 - z * z) * cos(a), z, sqrt(1.0 - z * z) * sin(a)); if (kind == 3) { float i = 0.5 + 0.5 * hash(c.z); dir = normalize(vec3(cos(a), sin(a) * i + 0.04 * z, sin(a) * (1.0 - i))); }
				float reach = far * (kind == 3 ? 1.0 : r.z < 0.3 && kind == 0 ? 0.52 : 0.9 + 0.14 * r.z), k = kind == 1 ? 1.25 : 2.1, fall = kind == 1 ? 3.4 : 3.0, u = t / long;
				vec3 p = fly(dir, reach, k, fall, t), b = fly(dir, reach, k, fall, max(t - (kind == 1 ? 0.75 : 0.26), 0.0));
				float light = kind == 1 ? pow(1.0 - u, 0.9) * (0.65 + 0.35 * hash(r.y + floor(clock * 22.0))) : 1.0 - smoothstep(0.55, 1.0, u); if (kind == 2 && u > 0.45) light = step(0.72, hash(r.x * 7.0 + floor(clock * 30.0 + r.y * 9.0))) * 2.2 * (1.0 - u);
				vec3 hue = kind == 0 && r.z < 0.3 ? mix(col.brg, vec3(1.0), 0.35) : kind == 2 && u > 0.45 ? vec3(1.0, 0.93, 0.80) : col; hue = mix(hue, hue * vec3(1.0, 0.55, 0.3), smoothstep(0.5, 1.0, u) * (kind == 1 ? 1.0 : 0.35)); hue = mix(vec3(1.5, 1.4, 1.25), hue, smoothstep(0.0, 0.22, t));
				VERTEX = streak((VIEW_MATRIX * vec4(o + b, 1.0)).xyz, (VIEW_MATRIX * vec4(o + p, 1.0)).xyz, 0.11, q); ink = vec4(hue * light * 2.1, 0.0); } }
		else if (part == 1 && t < 0.0 && t > -1.25) { // it climbs on a tail of sparks, slower and slower
			float u = 1.0 + t / 1.25 - r.x * 0.16; if (u > 0.0) { float h = 1.0 - (1.0 - u) * (1.0 - u); vec3 p = o + vec3(0.6 * sin(u * 9.0 + c.z) * (1.0 - u) + (r.y - 0.5) * r.x * 1.1, (h - 1.0) * 40.0 - r.x * r.z * 1.5, (r.z - 0.5) * r.x * 1.1); VERTEX = streak((VIEW_MATRIX * vec4(p - vec3(0.0, 0.5, 0.0), 1.0)).xyz, (VIEW_MATRIX * vec4(p, 1.0)).xyz, 0.06, q); ink = vec4(vec3(1.5, 0.95, 0.5) * (1.0 - r.x) * (0.5 + 0.5 * hash(r.y + floor(clock * 40.0))), 0.0); } }
		else if (part == 2 && t > 0.0 && t < 0.9) { VERTEX = board((VIEW_MATRIX * vec4(o, 1.0)).xyz, far * 1.7, 0.0, q); shape = 1.0; ink = vec4(mix(vec3(1.0), col, 0.72) * (0.75 * exp(-t * 15.0) + 0.16 * exp(-t * 2.6)), 0.0); }
		else if (part == 3 && t > 0.05 && t < 7.0) { float z = r.x * 2.0 - 1.0, a = r.y * TAU_; vec3 p = o + vec3(cos(a), z * 0.8, sin(a)) * far * (0.30 + 0.30 * r.z) + vec3(0.9, -0.25, 0.3) * t; VERTEX = board((VIEW_MATRIX * vec4(p, 1.0)).xyz, far * (0.42 + 0.07 * t), r.z * 6.0 + 0.08 * t, q); shape = 2.0; ink = vec4(vec3(0.30, 0.31, 0.34) * day + col * 0.9 * exp(-t * 2.4), 0.30 * smoothstep(0.05, 0.5, t) * (1.0 - smoothstep(1.5, 7.0, t))); }
	} else if (what == 1) {
		float long = part == 3 ? 2.6 + 1.4 * r.z : 1.0 + 0.6 * r.z, n = floor(clock / long - r.x), born = (n + r.x) * long, t = clock - born; bool on = born > c.x && born < c.y; float live = clamp((clock - c.x) * 9.0, 0.0, 1.0) * clamp((c.y - clock) * 5.0, 0.0, 1.0);
		if (part == 0 && on && t < long) {
			float a = hash(r.y + n * 0.31) * TAU_, w = 0.13 * sqrt(hash(r.z + n * 0.17)); vec3 dir = vec3(sin(w) * cos(a), cos(w), sin(w) * sin(a)); float far = c.z * (0.75 + 0.35 * hash(r.x + n * 0.7)); vec3 p = fly(dir, far, 1.5, 9.8, t), b = fly(dir, far, 1.5, 9.8, max(t - 0.05, 0.0)); float u = t / long; if (p.y > 0.0) {
			VERTEX = streak((VIEW_MATRIX * vec4(o + b, 1.0)).xyz, (VIEW_MATRIX * vec4(o + p, 1.0)).xyz, 0.011, q); ink = vec4(mix(vec3(1.9, 1.7, 1.35), vec3(1.6, 0.70, 0.20), smoothstep(0.15, 0.95, u)) * 1.25 * (1.0 - u * u) * (0.55 + 0.45 * hash(r.x + floor(clock * 45.0))), 0.0); } }
		else if (part == 2 && live > 0.0) { VERTEX = board((VIEW_MATRIX * vec4(o + vec3(0.0, r.x < 0.5 ? 0.7 : 1.6, 0.0), 1.0)).xyz, r.x < 0.5 ? 0.9 : 3.2, 0.0, q); shape = 1.0; ink = vec4(vec3(1.5, 1.15, 0.72) * (r.x < 0.5 ? 1.1 : 0.20) * live * (0.85 + 0.15 * hash(floor(clock * 30.0))), 0.0); }
		else if (part == 4 && live > 0.0) { vec3 p = o + vec3(q.x * 2.4, 0.03, (q.y * 2.0 - 1.0) * 2.4); VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; shape = 1.0; ink = vec4(vec3(1.0, 0.75, 0.42) * 0.34 * live, 0.0); }
		else if (part == 3 && on && t < long) { float u = t / long; vec3 p = o + vec3((r.y - 0.5) * 0.7 + 0.5 * t, 0.7 + 1.1 * t, (r.z - 0.5) * 0.7); VERTEX = board((VIEW_MATRIX * vec4(p, 1.0)).xyz, 0.45 + 0.75 * t * 0.6, r.z * 6.0 + 0.3 * t, q); shape = 2.0; ink = vec4(vec3(0.62, 0.60, 0.58) * (0.35 + 0.65 * day), 0.20 * smoothstep(0.0, 0.2, u) * (1.0 - u)); }
	} else {
		o += vec3(0.28 * sin(clock * 1.9 + c.w), 0.10 * sin(clock * 3.1 + c.w * 2.0), 0.0); bool lit = c.z > 0.0; float big = abs(c.z); float live = clamp((clock - c.x) * 2.5, 0.0, 1.0) * clamp((c.y - clock) * 0.8, 0.0, 1.0), flick = 0.78 + 0.22 * hash(c.w + floor(clock * 24.0));
		if (part == 2 && lit && live > 0.0) { bool core = r.x < 0.5; VERTEX = board((VIEW_MATRIX * vec4(o, 1.0)).xyz + vec3(0.0, 0.0, 0.3), (core ? 0.17 : 1.7) * big, 0.0, q); shape = 1.0; ink = vec4((core ? mix(vec3(1.6), col, 0.25) * 2.4 : col * 0.55) * live * flick, 0.0); }
		else if (part == 0 && lit) { float long = 0.5 + 0.3 * r.z, n = floor(clock / long - r.x), born = (n + r.x) * long, t = clock - born; if (born > c.x && born < c.y) { float a = hash(r.y + n * 0.3) * TAU_; vec3 v = vec3(cos(a) * 0.9, 1.2, sin(a) * 0.9); vec3 p = v * t - vec3(0.0, 4.9 * t * t, 0.0); VERTEX = streak((VIEW_MATRIX * vec4(o + p - (v - vec3(0.0, 9.8 * t, 0.0)) * 0.03, 1.0)).xyz, (VIEW_MATRIX * vec4(o + p, 1.0)).xyz, 0.01, q); ink = vec4(mix(vec3(1.5), col, 0.6) * (1.0 - t / long), 0.0); } }
		else if (part == 3) { float long = 5.0 + 2.5 * r.z, n = floor(clock / long - r.x), born = (n + r.x) * long, t = clock - born, u = t / long; if (born > c.x && born < c.y && u < 1.0) {
			float s = hash(r.y + n * 0.41) * TAU_; vec3 p = o + vec3(0.0, 0.15, 0.0) + vec3(0.55 * t + 0.35 * sin(t * 1.1 + s) * u, 1.25 * (1.0 - exp(-0.55 * t)) / 0.55, 0.3 * cos(t * 0.9 + s) * u + 0.12 * t) * big; VERTEX = board((VIEW_MATRIX * vec4(p, 1.0)).xyz, (0.20 + 1.45 * sqrt(u)) * big, s + 0.25 * t, q); shape = 2.0;
			float hot = lit ? exp(-t * 1.5) * live : 0.0; ink = vec4(mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * 0.6 + 0.42, (lit ? 0.10 : 0.34) + 0.30 * u) * (0.35 + 0.6 * day) + col * 1.3 * hot, (lit ? 0.55 : 0.50) * smoothstep(0.0, 0.10, u) * pow(1.0 - u, 1.2)); } }
	}
}
void fragment() {
	float r = dot(at, at);
	if (shape < 0.5) { float k = (1.0 - at.x * at.x); ALBEDO = ink.rgb * k * k * smoothstep(-1.0, 0.9, at.y) * gain; ALPHA = 0.0; }
	else if (shape < 1.5) { float k = max(1.0 - r, 0.0); ALBEDO = ink.rgb * (k * k * 0.45 + exp(-r * 14.0) * 0.8 * k) * gain; ALPHA = 0.0; }
	else { vec4 t = texture(puff, (cell + at * 0.49 + 0.5) * 0.5); float a = t.a * ink.a; if (a < 0.004) discard; ALBEDO = ink.rgb * (0.55 + 0.75 * t.r) * a; ALPHA = a; }
}
