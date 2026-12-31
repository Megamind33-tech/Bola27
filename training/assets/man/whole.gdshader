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
uniform sampler2D digits : filter_linear_mipmap, repeat_disable;
uniform vec3 hair : source_color = vec3(0.03);
uniform float shaved = 0.0;
uniform float beard = 0.0;
uniform float own = 0.0; // 1 = he has a face of his own: COLOR.g is where a beard grows, COLOR.b his scalp
uniform int number = 0; // on his back
uniform vec3 print : source_color = vec3(0.85);
varying flat float zone; varying vec3 back;
void vertex() { zone = COLOR.r; back = COLOR.gba; }
float figure(vec2 p, int d) { return p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0 ? 0.0 : textureLod(digits, vec2((float(d) + p.x) / 10.0, p.y), clamp(log2(max(fwidth(p.x) * 51.0, 1.0)), 0.0, 5.0)).r; }
void fragment() {
	if (zone < 0.1) { vec3 c = texture(whole_map, UV).rgb; vec3 s = c * tone; float dark = 0.0;
		if (own > 0.5) {
			dark = back.y * (1.0 - smoothstep(0.16, 0.34, c.r)); float n = 1.0 + (fract(sin(dot(floor(UV * 420.0), vec2(12.9, 78.2))) * 43758.5) - 0.5) * 0.32 * clamp(1.6 - fwidth(UV.x) * 420.0, 0.0, 1.0);
			s = mix(s, shaved > 0.5 ? vec3(0.30, 0.245, 0.22) * tone * (0.9 + 0.1 * n) : hair * n * 1.15, dark * (1.0 - 0.3 * shaved)); s = mix(s, mix(s * 0.35, hair * n, 0.7), back.x * beard);
		}
		ALBEDO = s; ROUGHNESS = 0.55 + 0.4 * dark; SPECULAR = 0.3; }
	else {
		ALBEDO = (zone < 0.3 ? shirt : zone < 0.5 ? shorts : zone < 0.7 ? socks : boots) * (FRONT_FACING ? 1.0 + lift : 0.35); ROUGHNESS = zone > 0.7 ? 0.5 : 0.95; SPECULAR = zone > 0.7 ? 0.4 : 0.1;
		if (zone < 0.3 && number > 0 && back.z > 0.5) { // figures 23 cm high
			vec2 p = vec2((back.x - 0.5) * 0.5 / 0.13, (back.y * 0.5 - 0.14) / 0.23); float f = number < 10 ? figure(p + vec2(0.5, 0.0), number) : max(figure(p + vec2(0.96, 0.0), number / 10), figure(p + vec2(0.04, 0.0), number % 10)); if (FRONT_FACING) ALBEDO = mix(ALBEDO, print, f);
		}
		NORMAL_MAP = texture(weave, UV2).rgb; NORMAL_MAP_DEPTH = folds;
	}
}
void light() {
	float nl = dot(NORMAL, LIGHT); vec3 w = zone < 0.1 ? vec3(0.10, 0.06, 0.05) : vec3(0.18); vec3 d = clamp((nl + w) / (1.0 + w), 0.0, 1.0); DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * d;
	if (nl > 0.0) { vec3 h = normalize(LIGHT + VIEW); float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), zone < 0.1 ? 26.0 : 8.0); SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * nl * s * (zone < 0.1 ? 0.10 * smoothstep(0.012, 0.06, ALBEDO.r) * smoothstep(0.95, 0.6, ROUGHNESS) : 0.015); }
}
