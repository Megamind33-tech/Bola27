// Living skin, light enough for a phone: red light spreads further under the skin than blue, thin parts glow, two layers of shine (oil over skin), wet where he sweats.
shader_type spatial;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : filter_linear_mipmap;
uniform float clothes = 0.0; // the body wears painted training clothes for now
uniform float depth = 1.0;
uniform float sweat = 1.0;
uniform vec3 tone = vec3(1.0);
uniform vec3 shirt : source_color = vec3(0.05, 0.13, 0.42);
varying vec3 smooth_n;
varying float thin;
varying float cloth;
varying float occ;
void vertex() { }
void fragment() {
	vec3 o = texture(orm_map, UV).rgb; vec3 c = texture(color_map, UV).rgb;
	smooth_n = normalize(NORMAL); thin = o.b * (1.0 - clothes); cloth = 0.0; occ = o.r; float r = mix(max(o.g, 0.42), o.g, sweat); c = c * tone;
	if (clothes > 0.5 && o.b > 0.15) { cloth = 1.0; c = o.b > 0.8 ? shirt : (o.b > 0.5 ? vec3(0.02, 0.022, 0.03) : vec3(0.03, 0.03, 0.035)); c *= 0.6 + 0.4 * o.r; r = 0.88; }
	ALBEDO = c; ROUGHNESS = r; SPECULAR = 0.42; AO = o.r; AO_LIGHT_AFFECT = 0.35; METALLIC = 0.0;
	NORMAL_MAP = texture(normal_map, UV).rgb; NORMAL_MAP_DEPTH = depth * (1.0 - cloth);
}
float ggx(float nh, float a) { float a2 = a * a; float d = nh * nh * (a2 - 1.0) + 1.0; return a2 / (PI * d * d); }
void light() {
	float nl = dot(NORMAL, LIGHT); float sl = dot(smooth_n, LIGHT); float s = 1.0 - cloth;
	vec3 bent = mix(vec3(nl), vec3(mix(nl, sl, 0.75), mix(nl, sl, 0.35), mix(nl, sl, 0.15)), s); // red sees a softer surface
	vec3 w = vec3(0.085, 0.055, 0.045) * s; vec3 d = clamp((bent + w) / (1.0 + w), 0.0, 1.0); d = mix(d, d * d * (3.0 - 2.0 * d), 0.25 * s);
	vec3 shade = mix(vec3(ATTENUATION), pow(vec3(ATTENUATION), vec3(0.90, 0.98, 1.0)), s); // the edge of a shadow on skin is red
	vec3 glow = vec3(0.9, 0.22, 0.09) * thin * pow(clamp(dot(VIEW, -normalize(LIGHT + smooth_n * 0.35)), 0.0, 1.0), 2.0) * 0.9;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (d * shade + glow * ATTENUATION);
	float n1 = clamp(nl, 0.0, 1.0);
	if (n1 > 0.0) {
		vec3 h = normalize(LIGHT + VIEW); float nh = clamp(dot(NORMAL, h), 0.0, 1.0); float vh = clamp(dot(VIEW, h), 0.0, 1.0); float nv = max(dot(NORMAL, VIEW), 0.02);
		float f = 0.028 + 0.972 * pow(1.0 - vh, 5.0); float a = ROUGHNESS * ROUGHNESS; float b = a * 0.35 + 0.02; float k = a * 0.5; float vis = 0.25 / ((n1 * (1.0 - k) + k) * (nv * (1.0 - k) + k));
		float sp = mix(ggx(nh, a), ggx(nh, b), 0.22 * s) * vis * f; SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * n1 * sp * clamp(occ * 1.6 - 0.1, 0.0, 1.0) * 0.75 * mix(0.35, 1.0, s);
	}
}
