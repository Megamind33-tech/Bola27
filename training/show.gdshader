// What projectors throw on the dark floor of the hall before a match: the emblem of one side, then the other's, then both. UV in metres from the middle.
shader_type spatial;
render_mode blend_premul_alpha, unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D crest : source_color, filter_linear_mipmap, repeat_disable; // left half us, right half them
uniform vec3 one : source_color; uniform vec3 two : source_color; uniform float age = 0.0; uniform float gain = 4.0; uniform vec2 room = vec2(25.0, 13.0);
const float A = 1.65, B = 3.2; // when the other comes, when both
vec4 sign_(vec2 p, vec2 at, float big, float turn, float k) {
	vec2 q = (p - at) / big; q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q; vec2 u = q + 0.5; float in_ = step(0.0, min(min(u.x, u.y), min(1.0 - u.x, 1.0 - u.y)));
	return textureGrad(crest, vec2((clamp(u.x, 0.004, 0.996) + k) * 0.5, u.y), dFdx(p) / big * vec2(0.5, 1.0), dFdy(p) / big * vec2(0.5, 1.0)) * in_;
}
vec3 field(vec2 p, vec3 c, float t) { // a wave runs out from the middle, rays turn behind it
	float r = length(p); float front = t * 26.0; float ray = pow(0.5 + 0.5 * sin(atan(p.y, p.x) * 14.0 + t * 1.6), 3.0); float ring = exp(-abs(r - front) * 1.1) * 1.8 + exp(-abs(r - front * 0.55) * 2.2) * 0.7;
	return c * (step(r, front) * (0.10 + 0.30 * ray * smoothstep(4.5, 9.0, r)) + ring);
}
void fragment() {
	vec2 p = UV; float t = age; vec3 c; float solid; float line = 1.0 - smoothstep(0.03, 0.10, min(abs(abs(p.x) - room.x), abs(abs(p.y) - room.y)));
	if (t < B) {
		float k = step(A, t); float s = t - A * k; vec3 ink = mix(one, two, k); float e = 1.0 - pow(1.0 - clamp(s / 0.45, 0.0, 1.0), 3.0); vec4 m = sign_(p, vec2(0.0), mix(34.0, 15.0, e) + s * 0.8, (1.0 - e) * (k > 0.5 ? -1.4 : 1.4), k);
		solid = m.a * e; c = field(p, ink, s) * 0.6 * (1.0 - solid) + m.rgb * 0.5 * solid; c += vec3(1.0) * exp(-s * 9.0) * 0.5;
	} else {
		float s = t - B; float e = 1.0 - pow(1.0 - clamp(s / 0.35, 0.0, 1.0), 3.0); float k = step(0.0, p.x); vec3 ink = mix(one, two, k); vec2 at = vec2(mix(26.0, 11.5, e) * (k * 2.0 - 1.0), 0.0); vec4 m = sign_(p, at, 11.5, 0.0, k); vec2 q = p - at;
		c = (ink * (0.16 + 0.25 * pow(0.5 + 0.5 * sin((q.x + q.y) * 1.3 - s * 9.0), 4.0))) * 0.7 * (1.0 - m.a) + m.rgb * 0.5 * m.a; solid = m.a; c += vec3(1.0) * exp(-abs(p.x) * 7.0) * (0.6 + 0.4 * sin(p.y * 3.0 + s * 30.0));
	}
	c += line * 0.25; vec2 l1 = vec2(sin(t * 1.9) * 17.0, cos(t * 2.7) * 8.0), l2 = vec2(-sin(t * 2.3 + 1.0) * 18.0, -cos(t * 1.7) * 8.0); // two followspots
	c += vec3(0.07, 0.075, 0.085) * (smoothstep(2.6, 2.1, length(p - l1)) + smoothstep(2.6, 2.1, length(p - l2)));
	float on = smoothstep(0.0, 0.06, t); ALBEDO = c * gain * on; ALPHA = solid * on * 0.94;
}
