// One curl of hair: a hair-thin ribbon that always turns its face to the eye, lit along its length as hair is.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
uniform float width = 0.00033;
uniform float open_root = 0.25;
uniform vec3 root : source_color = vec3(0.03, 0.024, 0.021);
uniform vec3 tip : source_color = vec3(0.075, 0.062, 0.055);
varying vec3 run;
varying vec3 scalp;
varying float up;
varying float own;
void vertex() {
	up = UV.y; own = COLOR.g; vec3 e = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec3 t = normalize(TANGENT); vec3 s = normalize(cross(e - VERTEX, t) + vec3(1e-6));
	float far = max(1.0, length(e - VERTEX) * 0.9); VERTEX += s * (UV.x - 0.5) * width * far * mix(1.25, 0.55, up); run = normalize((MODELVIEW_MATRIX * vec4(t, 0.0)).xyz); scalp = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() { ALBEDO = mix(root, tip, up * up) * mix(0.5, 1.9, own); float open_ = mix(open_root, 1.0, up); EMISSION = ALBEDO * vec3(0.30, 0.32, 0.35) * open_; ROUGHNESS = 0.6; SPECULAR = 0.3; }
void light() {
	float open_ = mix(open_root, 1.0, up); float tl = dot(run, LIGHT); float sl = sqrt(max(0.0, 1.0 - tl * tl)); float round_ = clamp(dot(scalp, LIGHT) * 0.7 + 0.3, 0.0, 1.0) * 0.8; DIFFUSE_LIGHT += LIGHT_COLOR / PI * sl * round_ * open_ * ATTENUATION;
	vec3 h = normalize(LIGHT + VIEW); float th = dot(run, h); float sh = sqrt(max(0.0, 1.0 - th * th)); SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * round_ * open_ * (pow(sh, 40.0) * 0.012 + pow(sh, 9.0) * 0.004);
}
