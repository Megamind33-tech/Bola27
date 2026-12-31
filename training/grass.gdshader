shader_type spatial;
// One cheap pass: the sun is worked in, nothing is lit per pixel. A phone has to fill most of its screen with this.
render_mode cull_back, unshaded, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 near; varying vec2 wide; varying float mow; varying float pool;
void vertex() { vec2 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; near = w * 0.45; wide = w * 0.031; mow = w.x * 0.5712; pool = 1.03 - 0.30 * smoothstep(0.35, 1.25, length(w / vec2(62.0, 44.0))); }
void fragment() {
	float l = dot(texture(tex, near, -1.3).rgb, vec3(0.57, 1.14, 0.19)); float m = dot(texture(tex, wide, -0.5).rgb, vec3(0.66, 1.32, 0.22));
	ALBEDO = (mix(vec3(0.112, 0.186, 0.026), vec3(0.196, 0.292, 0.050), min(l, 1.0)) * ((0.72 + 0.56 * min(m, 1.0)) * (0.995 + 0.058 * clamp(sin(mow) * 8.0, -1.0, 1.0)))) * vec3(1.30, 1.02, 2.6) * pool; // the green of the field in the photograph behind it
}
