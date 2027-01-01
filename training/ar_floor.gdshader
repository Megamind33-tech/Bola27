// The ground under what television has put there: a soft shadow, a ring in the colours of both sides, and light that spreads when it lands.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec3 a : source_color = vec3(1.0, 0.0, 0.0);
uniform vec3 b : source_color = vec3(0.0, 0.0, 1.0);
uniform float age = 0.0;
uniform float there = 1.0;
uniform vec2 spread = vec2(1.0, 1.0); // how far the shadow goes, along and across
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), t = atan(p.x, p.y); vec3 hue = mix(a, b, smoothstep(-0.02, 0.02, p.x)); vec2 dr = vec2(fwidth(r));
	float ring = smoothstep(dr.x * 1.5 + 0.004, 0.0, abs(r - 0.62)) + 0.8 * smoothstep(0.016, 0.010, abs(r - 0.70)) * step(0.35, fract(t * 7.64 + age * 0.35)) + 0.5 * smoothstep(0.008, 0.002, abs(r - 0.78)) * step(0.7, fract(t * 2.5465 - age * 0.22));
	float wave = exp(-pow((r - age * 1.5) * 9.0, 2.0)) * exp(-age * 2.4); float glow = 0.16 * smoothstep(0.66, 0.10, r) + 0.20 * exp(-pow((r - 0.62) * 14.0, 2.0));
	float dark = 0.55 * smoothstep(1.0, 0.1, length(p / (spread * 0.62))); float k = there * smoothstep(1.0, 0.86, r);
	ALBEDO = hue * (ring * 1.3 + glow + wave) * k; ALPHA = dark * k;
}
