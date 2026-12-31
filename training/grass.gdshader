shader_type spatial;
// One cheap pass: the sun is worked in, nothing is lit per pixel. A phone has to fill most of its screen with this.
render_mode cull_back, unshaded, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 near; varying vec2 wide; varying float mow;
void vertex() { vec2 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; near = w * 0.45; wide = w * 0.031; mow = w.x * 0.5712; }
void fragment() {
	float l = dot(texture(tex, near, -1.3).rgb, vec3(0.57, 1.14, 0.19)); float m = dot(texture(tex, wide, -0.5).rgb, vec3(0.66, 1.32, 0.22));
	ALBEDO = (mix(vec3(0.070, 0.135, 0.022), vec3(0.255, 0.366, 0.086), min(l, 1.0)) * ((0.84 + 0.36 * min(m, 1.0)) * (0.995 + 0.065 * clamp(sin(mow) * 8.0, -1.0, 1.0)))) * vec3(1.24, 1.14, 1.6); // measured beside PES 2021 from the main camera
}
