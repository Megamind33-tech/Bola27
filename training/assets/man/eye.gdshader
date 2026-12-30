// A wet eye: the iris lies behind a clear dome, the lid throws its shade on the ball, and lamps are mirrored in it.
shader_type spatial;
uniform sampler2D eye_map : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 mid = vec2(0.5);
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec2 c = UV.x > 0.5 ? vec2(0.708, 0.298) : vec2(0.291, 0.709); vec2 p = UV - c; float r = length(p); float iris = 0.116;
	vec3 v = normalize(VIEW); vec3 n = normalize(NORMAL); float inside = smoothstep(iris, iris * 0.8, r);
	vec2 q = p * (1.0 + 0.10 * inside); vec3 t = texture(eye_map, c + q * 0.98).rgb;
	float g = dot(t, vec3(0.33)); vec3 white = mix(vec3(g), t, 0.8) * vec3(0.80, 0.76, 0.73); vec3 brown = mix(vec3(g), t, 0.35) * vec3(0.62, 0.52, 0.42) + vec3(0.012, 0.008, 0.005) * smoothstep(0.03, 0.09, r);
	vec3 a = mix(white, brown, smoothstep(iris * 1.04, iris * 0.95, r)); a *= mix(0.55, 1.0, smoothstep(0.30, 0.13, r)); // the ball turns away under the lids
	a *= mix(1.0, 0.45, smoothstep(0.0, 0.0075, local.y - 1.6863 + 0.0005)); // shade of the upper lid and lashes
	ALBEDO = a; ROUGHNESS = 0.05; SPECULAR = 0.6; RIM = 0.0;
}
