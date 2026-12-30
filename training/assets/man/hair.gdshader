// Short curls in layers: COLOR.r is how high this layer stands. Soft at the edge, dark at the roots, lit like something round and rough.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled;
uniform sampler2D hair_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 root : source_color = vec3(0.030, 0.026, 0.024);
uniform vec3 tip : source_color = vec3(0.215, 0.185, 0.168);
varying float high;
void vertex() { high = COLOR.r; }
void fragment() {
	vec3 m = texture(hair_map, UV * vec2(2.0, 1.0)).rgb; float len = smoothstep(0.02, 0.85, m.r); float top = m.g * len; float soft = 0.07 + clamp(fwidth(top), 0.0, 0.25);
	ALPHA = clamp((top - high) / soft + 0.5, 0.0, 1.0) * smoothstep(0.0, 0.42, len) * 0.96;
	ALBEDO = mix(root, tip, clamp(high * 0.45 + m.b * 0.75 - 0.15, 0.0, 1.0)); AO = 1.0; ROUGHNESS = 1.0;
}
void light() { float nl = dot(NORMAL, LIGHT); float d = clamp((nl + 0.30) / 1.30, 0.0, 1.0); float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * clamp(nl + 0.2, 0.0, 1.0); DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (d + rim * 0.5); }
