// The whole man from further off, in one piece and one pass: skin and hair from one picture, clothes dyed by the team. COLOR.r says what a point belongs to.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D whole_map : source_color, filter_linear_mipmap;
uniform sampler2D weave : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tone = vec3(1.0);
uniform vec3 shirt : source_color = vec3(0.07, 0.15, 0.40);
uniform vec3 shorts : source_color = vec3(0.05, 0.052, 0.06);
uniform vec3 socks : source_color = vec3(0.62, 0.62, 0.6);
uniform vec3 boots : source_color = vec3(0.035, 0.036, 0.04);
uniform float folds = 0.35;
uniform float lift = 0.0; // from far away he is only a few dots high: a little more light keeps his colours clean
varying flat float zone;
void vertex() { zone = COLOR.r; }
void fragment() {
	if (zone < 0.1) { ALBEDO = texture(whole_map, UV).rgb * tone; ROUGHNESS = 0.55; SPECULAR = 0.3; }
	else {
		ALBEDO = (zone < 0.3 ? shirt : zone < 0.5 ? shorts : zone < 0.7 ? socks : boots) * (FRONT_FACING ? 1.0 + lift : 0.35); ROUGHNESS = zone > 0.7 ? 0.5 : 0.95; SPECULAR = zone > 0.7 ? 0.4 : 0.1;
		NORMAL_MAP = texture(weave, UV2).rgb; NORMAL_MAP_DEPTH = folds;
	}
}
void light() {
	float nl = dot(NORMAL, LIGHT); vec3 w = zone < 0.1 ? vec3(0.10, 0.06, 0.05) : vec3(0.18); vec3 d = clamp((nl + w) / (1.0 + w), 0.0, 1.0); DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * d;
	if (nl > 0.0) { vec3 h = normalize(LIGHT + VIEW); float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), zone < 0.1 ? 26.0 : 8.0); SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * nl * s * (zone < 0.1 ? 0.10 * smoothstep(0.012, 0.06, ALBEDO.r) : 0.015); }
}
