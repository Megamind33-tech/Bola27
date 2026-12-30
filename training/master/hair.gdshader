// Short tight curls, drawn in thin layers one over the other: each layer keeps only what is still hair at that height.
shader_type spatial;
render_mode cull_back, depth_draw_never, ambient_light_disabled, specular_disabled;
uniform sampler2D mask_map : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.022, 0.018, 0.016);
varying float up;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void vertex() { up = COLOR.r; }
void fragment() {
	vec3 m = texture(mask_map, UV).rgb; vec2 p = UV * 520.0; vec2 c = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); float n = mix(mix(h1(c), h1(c + vec2(1.0, 0.0)), f.x), mix(h1(c + vec2(0.0, 1.0)), h1(c + vec2(1.0, 1.0)), f.x), f.y);
	float a = smoothstep(0.0, 0.5, m.r) * smoothstep(up * 0.75, up * 0.75 + 0.4, n + 0.12) * smoothstep(0.02, 0.25, m.g); ALBEDO = tint * mix(0.5, 1.3, n * up); EMISSION = tint * 0.10; ALPHA = clamp(a * 0.85, 0.0, 1.0);
}
