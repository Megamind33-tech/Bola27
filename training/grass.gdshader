shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
float line(float d, float half_w) { float f = fwidth(d); return 1.0 - smoothstep(half_w - f, half_w + f, abs(d)); }
void fragment() {
	vec3 a = texture(tex, w * 0.45).rgb; vec3 far = texture(tex, w * 0.031).rgb;
	float l = dot(a, vec3(0.3, 0.6, 0.1)); float m = dot(far, vec3(0.3, 0.6, 0.1));
	vec3 c = mix(vec3(0.040, 0.082, 0.012), vec3(0.185, 0.275, 0.055), clamp(l * 1.9, 0.0, 1.0)) * mix(0.8, 1.25, clamp(m * 2.2, 0.0, 1.0));
	c *= mix(0.93, 1.06, smoothstep(-0.12, 0.12, sin(w.x * 0.5712)));
	float inside = step(abs(w.x), 52.56) * step(abs(w.y), 34.06);
	float p = max(max(line(abs(w.x) - 52.5, 0.06), line(abs(w.y) - 34.0, 0.06)) * inside, max(line(w.x, 0.06) * inside, line(length(w) - 9.15, 0.06)));
	vec2 b = vec2(52.5 - abs(w.x), abs(w.y)); p = max(p, inside * max(line(b.x - 16.5, 0.06) * step(b.y, 20.22), line(b.y - 20.16, 0.06) * step(b.x, 16.56)));
	ALBEDO = mix(c, vec3(0.62), p * 0.85); ROUGHNESS = 0.95; SPECULAR = 0.15; NORMAL_MAP = texture(bump, w * 0.45).rgb; NORMAL_MAP_DEPTH = 0.6;
}
