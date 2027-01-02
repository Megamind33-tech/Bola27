// A footballer in one pass: his own photographed head, and the kit, whose cloth is dyed by the team. COLOR.r says what a point belongs to: 0 head, 0.2 shirt, 0.4 shorts, 0.6 socks, 0.8 boots, 1 a goalkeeper's gloves.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://design.gdshaderinc"
uniform sampler2DArray heads : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray heads_relief : filter_linear_mipmap, repeat_disable;
uniform sampler2D kit : source_color, filter_linear_mipmap; // of the kit: a = where his skin is bare
uniform sampler2D kit_relief : filter_linear_mipmap; // x and y of the relief; blue = the trim; of the kit: a = gloss, out of Rocketbox's specular picture, 0.5 = as it would be anyway
uniform sampler2D weave : filter_linear_mipmap, repeat_enable; // cloth from near: x and y of a jersey, x and y of a sock's rib
uniform sampler2D digits : filter_linear_mipmap, repeat_disable;
uniform sampler2D badge : filter_linear_mipmap, repeat_disable;
uniform float head = 0.0;
uniform sampler2D pores : filter_linear_mipmap, repeat_enable;
uniform vec3 deep = vec3(1.0); // how deep the skin of his face is beside the photograph
uniform float brown = 0.0; // his eyes
uniform vec4 mood = vec4(0.0); // eyes shut, shouting for joy, a grin, fierce
uniform mat3 turn = mat3(1.0); // how his head is held
uniform vec2 look = vec2(0.0); // where his eyes are turned, in the picture
uniform float step_ = 0.0;
uniform vec3 tone = vec3(1.0); // the skin of his arms and legs
uniform vec3 shirt : source_color = vec3(0.07, 0.15, 0.40);
uniform vec3 second : source_color = vec3(0.07, 0.15, 0.40);
uniform vec3 trim : source_color = vec3(0.8);
uniform vec3 shorts : source_color = vec3(0.05);
uniform vec3 socks : source_color = vec3(0.62);
uniform vec3 boots : source_color = vec3(0.035);
uniform vec3 print : source_color = vec3(0.85);
uniform vec3 gloves : source_color = vec3(0.8);
uniform vec3 palms : source_color = vec3(0.72);
uniform vec3 strap : source_color = vec3(0.03);
uniform vec4 band : source_color = vec4(0.0); // round both wrists; a = 0: none
uniform int design = 0; // see design.gdshaderinc and Kit.DESIGNS
uniform int font = 0; // of the numbers
uniform bool own = false; // his club's own emblem and name, made by Emblem.cloth
uniform sampler2D crest : source_color, filter_linear_mipmap, repeat_disable;
uniform int street = -1; // what he wears: -1 the kit, 0 a T-shirt, 1 a track top, 2 a hoodie, all with joggers
uniform float sunlit = 1.0; // 0 where a house or a tree keeps the sun from him
uniform vec2 flap = vec2(0.0); // loose cloth moves as he runs: where in the movement, and how far
uniform float worn = 1.0; // 1 = a club's kit with its print
uniform int number = 0;
uniform float lift = 0.0;
uniform vec3 flesh = vec3(1.0); // the arms in the picture of these clothes beside those of the kit's
uniform vec4 sky = vec4(0.0); // the day over a street court, as Weather.DAY: grey, golden, night, wet; all nothing in the menus
uniform vec3 mast = vec3(0.0); // where the lamps stand at night: this far from the middle, behind all four corners
uniform float sweat = 0.0;
varying vec3 kick; varying vec3 lamps; varying float flesh_; varying float cloth_; varying float gloss; varying float moist;
varying float open; varying flat float zone; varying float back; varying vec2 place; varying float hair; varying flat float close; // how large he is in the picture: dots to a metre. Under 220 no thread can be seen, and none is looked up
void vertex() {
	if (COLOR.r < 0.1 && step_ > 0.0) VERTEX += turn * (CUSTOM0.xyz * mood.x + CUSTOM1.xyz * mood.y + CUSTOM2.xyz * mood.z + CUSTOM3.xyz * mood.w) * (127.0 * step_);
	if (street >= 0 && flap.y > 0.0 && COLOR.r > 0.1 && COLOR.r < 0.5) { float shin = smoothstep(0.62, 0.34, UV2.y) * smoothstep(0.10, 0.20, UV2.y); float belly = smoothstep(1.34, 1.12, UV2.y) * step(0.84, UV2.y) * step(abs(UV2.x), 0.26); float arm = smoothstep(0.22, 0.34, abs(UV2.x)) * 0.5;
		float a = sin(flap.x + UV2.y * 21.0 + UV2.x * 13.0 + COLOR.g * 2.1); float b = sin(flap.x * 1.7 - UV2.y * 34.0 + UV2.x * 25.0); VERTEX += NORMAL * flap.y * (0.55 + 0.3 * a + 0.3 * b) * max(max(shin, belly), arm * step(0.84, UV2.y)); }
	zone = COLOR.r; back = COLOR.g; place = UV2; hair = COLOR.b; close = 0.5 * VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]) / max(length(MODELVIEW_MATRIX[3].xyz), 0.1);
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL); open = 0.5 + 0.5 * n.y; lamps = vec3(0.0);
	kick = mix(mix(vec3(0.55, 0.62, 0.70), vec3(1.15, 0.80, 0.50), sky.y), vec3(0.95, 1.02, 1.10), sky.x) * smoothstep(0.25, 0.85, open) * (1.0 - sky.z) * step(0.001, mast.y); // the sky on his edges
	if (sky.z > 0.5) { vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; for (int i = 0; i < 4; i++) { vec3 d = mast * vec3(i % 2 == 0 ? 1.0 : -1.0, 1.0, i < 2 ? 1.0 : -1.0) - p; float l = length(d); float a = dot(n, d) / l; float k = 1.0 / (1.0 + l * l * 0.0042); lamps += vec3(0.94, 0.97, 1.0) * k * max((a + 0.12) / 1.12, 0.0); kick += vec3(1.0, 1.04, 1.12) * 2.3 * k * max(a + 0.25, 0.0); } } }
float figure(vec2 p, int d) { return p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0 ? 0.0 : textureLod(digits, vec2((float(d) + p.x) / 10.0, (p.y * 0.98 + 0.01 + float(font)) / 3.0), clamp(log2(max(fwidth(p.x) * 51.0, 1.0)), 0.0, 5.0)).r; }
float wide_(vec2 p, int n) { float o = 0.0; for (int i = 0; i < 4; i++) { vec2 q = p + vec2(i < 2 ? 0.045 : -0.045, i % 2 == 0 ? 0.028 : -0.028); o = max(o, n < 10 ? figure(q + vec2(0.5, 0.0), n) : max(figure(q + vec2(0.96, 0.0), n / 10), figure(q + vec2(0.04, 0.0), n % 10))); } return o; } // the same, a little fatter: its outline
float two(vec2 p, int n) { return n < 10 ? figure(p + vec2(0.5, 0.0), n) : max(figure(p + vec2(0.96, 0.0), n / 10), figure(p + vec2(0.04, 0.0), n % 10)); }
// Skin is matt, darker skin more so: the same sheen would look like polish on it. Its own unevenness breaks the light up.
float matt(vec3 c) { float l = dot(c, vec3(0.3, 0.59, 0.11)); return clamp(mix(0.79, 0.64, smoothstep(0.03, 0.30, l)), 0.6, 0.8); }
// Light from the sky comes from above: what looks down gets less of it.
// A strong colour in strong light would burn out to one flat tone, so it is held back, and most where it is strongest.
// Cloth in the sun keeps its folds: white and yellow are held back more than that.
vec3 dull(vec3 c, float keep) { float l = dot(c, vec3(0.3, 0.59, 0.11)); float top = max(c.r, max(c.g, c.b)); return mix(vec3(l), c, keep) / (1.0 + 0.20 * top + 0.55 * top * top); }
vec3 tame(vec3 c, float keep) { float l = dot(c, vec3(0.3, 0.59, 0.11)); float top = max(c.r, max(c.g, c.b)); return mix(vec3(l), c, keep) / (1.0 + 0.45 * top * top); }
float lift_(float o) { return smoothstep(0.35, 0.7, o); }
void fragment() {
	AO = mix(0.42, 1.16, open); AO_LIGHT_AFFECT = 0.0; flesh_ = 0.0; cloth_ = 0.0; gloss = 1.0; moist = sky.w; float edge_ = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	if (zone < 0.1) { // painted hair is no skin
		vec2 e = UV - vec2(0.181, 0.9512); bool eye = abs(e.x) < 0.0462 && e.y > -0.0713; vec3 c = texture(heads, vec3(eye ? UV - look : UV, head)).rgb; vec3 r = texture(heads_relief, vec3(UV, head)).rgb; float grow = r.b;
		if (eye) { // the lid throws its shade on the ball, the white is never white, the brightest spot is the sky in it
			float far = length(e - look); float iris = 1.0 - smoothstep(0.0105, 0.0130, far); c *= mix(vec3(0.80, 0.74, 0.71), mix(vec3(0.80), vec3(0.34, 0.20, 0.13) * 1.15, brown) * (1.0 - 0.55 * smoothstep(0.0075, 0.0125, far)), iris); c *= (1.0 - 0.72 * smoothstep(0.001, 0.0125, -e.y)) * (1.0 - 0.45 * smoothstep(0.010, 0.026, abs(e.x))) * (1.0 - 0.3 * smoothstep(0.006, 0.014, e.y));
			ALBEDO = c; vec2 g = (e - vec2(-0.0042, -0.0046)) / vec2(0.0021, 0.0024); EMISSION = vec3(0.34, 0.36, 0.38) * exp(-dot(g, g)) * lift_(open); ROUGHNESS = 0.25; SPECULAR = 0.3; }
		else {
			float near = 1.0 - smoothstep(0.0006, 0.0022, max(fwidth(UV.x), fwidth(UV.y))); vec2 p = (texture(pores, UV * 11.0).rg - 0.5) * near * (1.0 - grow); bool mouth = UV.x < 0.0967 && UV.y > 0.745 || UV.x < 0.155 && UV.y > 0.86;
			if (mouth) { // it is dark in there, but teeth are white, and each is one: what the picture has lost in size is drawn a little harder
				vec3 blur = textureLod(heads, vec3(UV, head), 3.0).rgb; float l_ = dot(c, vec3(0.3, 0.59, 0.11)); float tooth = smoothstep(0.45, 0.72, min(c.g, c.b) / max(c.r, 0.02)) * smoothstep(0.06, 0.20, l_); c = mix(c * 0.55, clamp(vec3(0.70, 0.665, 0.59) * (0.28 + 1.05 * l_ + 1.6 * (l_ - dot(blur, vec3(0.3, 0.59, 0.11)))), 0.0, 0.85), tooth); }
			else c *= deep;
			gloss = 1.0 - 0.75 * smoothstep(0.58, 0.66, UV.y);
			ALBEDO = tame(c, 0.90) * vec3(1.0, 0.99, 0.90); NORMAL_MAP = vec3(r.rg + p * 0.40, 1.0); NORMAL_MAP_DEPTH = 1.25; float l = dot(c, vec3(0.3, 0.59, 0.11)); ROUGHNESS = mix(0.72, 0.88, grow) + (p.x + p.y) * 0.5; SPECULAR = mix(0.05, 0.02, grow); AO *= 1.0 - 0.15 * grow; flesh_ = mouth ? 0.0 : (1.0 - grow) * smoothstep(0.25, 0.65, l / max(dot(tone, vec3(0.175, 0.165, 0.020)), 0.01)); } }
	else if (zone > 0.9) { // back = 1 on the palm, 0 on the back of his hand; place.x 0..1 up a finger, over 1 on the cuff
		vec3 c; float dent = 0.0;
		if (place.x > 1.05) { float y = place.x - 2.0; c = mix(gloves, strap, step(-0.385, y) * step(y, -0.105)); dent = 2.0 - smoothstep(0.0, 0.03, abs(y + 0.385)) - smoothstep(0.0, 0.03, abs(y + 0.105)); }
		else {
			float palm = smoothstep(0.52, 0.60, back); float side = smoothstep(0.62, 0.80, place.y) * hair; float seg = abs(fract(place.x * 3.0 + 0.5) - 0.5); vec2 h = UV - vec2(0.5, 0.45);
			float panel = (1.0 - hair) * (1.0 - smoothstep(0.0, 0.02, abs(abs(h.x) - 0.17 + h.y * 0.12) - 0.03)) * step(-0.36, h.y); c = mix(mix(gloves, strap, max(side, panel)), palms, palm); dent = max((1.0 - palm) * hair * step(0.04, place.x) * (1.0 - smoothstep(0.02, 0.10, seg)), (1.0 - smoothstep(0.0, 0.12, abs(back - 0.55))) * 0.6); }
		vec2 q = UV * vec2(110.0, 200.0) / 3.2; float fine = 1.0 - smoothstep(0.25, 0.7, max(fwidth(q.x), fwidth(q.y))); if (place.x < 1.05) c *= 1.0 - 0.09 * fine * smoothstep(0.2, 0.9, sin((q.x + q.y) * 3.1416) * sin((q.x - q.y) * 3.1416)); // foam pressed in small diamonds, 3 mm
		ALBEDO = c * (1.0 - 0.38 * dent); ROUGHNESS = 0.9; SPECULAR = 0.05; if (!FRONT_FACING) ALBEDO *= 0.3; }
	else {
		vec4 k = texture(kit, UV); vec4 r = texture(kit_relief, UV); bool kit_ = street < 0; float s = kit_ ? smoothstep(0.25, 0.75, k.a) : smoothstep(0.16, 0.34, (k.r - k.b) / max(k.r, 0.02)); float shine = kit_ ? r.a - 0.5 : 0.0;
		if (zone > 0.7) { float g = k.g; ALBEDO = mix(boots * (0.45 + 1.1 * smoothstep(0.0, 0.05, g)), vec3(0.56), smoothstep(0.25, 0.6, g)); ALBEDO /= 1.0 + 0.4 * max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b)); ROUGHNESS = clamp(0.46 - shine * 0.5, 0.2, 0.8); SPECULAR = 0.45; s = 0.0; }
		else {
			vec3 d = zone < 0.3 ? shirt : zone < 0.5 ? shorts : socks;
			if (zone < 0.3) {
				float sleeve = step(min(UV.x, 1.0 - UV.x), 0.375) * step(0.3, UV.y); float w = 0.0; float e = fwidth(place.x) + 0.0006;
				w = street > 0 ? 0.0 : dye(design, place, back > 0.5, sleeve, e);
				d = mix(d, second, w); if (street >= 0) d *= 1.0 + 0.7 * smoothstep(0.16, 0.05, dot(d, vec3(0.3, 0.59, 0.11))); if (street == 1) { d = mix(d, d * 0.42 + 0.004, k.a); d = mix(d, vec3(0.022) + d * 0.08, r.b); r.b = 0.0; } if (street == 0 && UV.y > 0.865 && abs(UV.x - 0.5) < 0.14) d = vec3(0.03); vec2 p; vec3 rimmed = dot(print, vec3(0.3, 0.59, 0.11)) > 0.18 ? min(shirt, second) * 0.35 : max(shirt, second) * 0.8 + 0.25;
				if (back > 0.5) { p = vec2(-place.x / 0.14, (1.385 - place.y) / 0.25); if (number > 0 && p.x > -1.2 && p.x < 1.2 && p.y > -0.1 && p.y < 1.1) { if (design > 0) d = mix(d, rimmed, wide_(p, number)); d = mix(d, print, two(p, number)); } }
				else if (worn > 0.5) {
					p = vec2(place.x / 0.25 + 0.5, (1.262 - place.y) / 0.055); if (p.x > 0.0 && p.x < 1.0 && p.y > 0.0 && p.y < 1.0) if (own && design > 0) d = mix(d, rimmed, smoothstep(0.08, 0.5, textureLod(crest, vec2(p.x, p.y * 0.323), max(3.4, log2(max(fwidth(p.x) * 512.0, 1.0)))).a));
						if (p.x > 0.0 && p.x < 1.0 && p.y > 0.0 && p.y < 1.0) d = mix(d, print, own ? texture(crest, vec2(p.x, p.y * 0.323)).a : texture(badge, vec2(0.02 + p.x * 0.96, 0.04 + p.y * 0.42)).r);
					float big = street >= 0 ? 0.060 : own ? 0.076 : 0.062; p = street >= 0 ? vec2((place.x - 0.080) / big + 0.5, (1.345 - place.y) / big) : vec2((place.x - 0.088) / big + 0.5, (own ? 1.402 - place.y : 1.395 - place.y) / big); if (sleeve < 0.5 && p.x > 0.0 && p.x < 1.0 && p.y > 0.0 && p.y < 1.0) if (own) { vec4 b = texture(crest, vec2(4.0 + 248.0 * p.x, 132.0 + 248.0 * p.y) / vec2(512.0, 384.0)); d = mix(d, b.rgb * 0.85, b.a); } else { vec2 b = texture(badge, vec2(p.x * 0.234, 0.508 + p.y * 0.468)).gb; d = mix(d, mix(print, trim * 0.6 + shirt * 0.25, b.y), b.x); }
				}
			}
			else if (street >= 0 && zone < 0.5) { if (street == 1) d = shirt * 0.72 + 0.004; d = dot(d, vec3(0.3, 0.59, 0.11)) > 0.20 ? mix(vec3(mix(0.20, 0.36, sky.x)), d, 0.12) : d * 1.15 + 0.010; }
			else if (zone < 0.5 && back < 0.5 && number > 0) d = mix(d, print, two(vec2((place.x + 0.125) / 0.05, (0.735 - place.y) / 0.085), number));
			else if (zone > 0.5) d = mix(d, trim, step(0.427, place.y) * step(place.y, 0.445));
			d = mix(d, trim, r.b);
			float fold = pow(k.g / 0.40, street < 0 ? 1.45 : zone < 0.3 ? 1.15 : 0.95); vec3 cloth = mix(vec3(dot(d, vec3(0.3, 0.59, 0.11))), d, 0.80) * fold * mix(0.80, 1.0, smoothstep(0.72, 1.0, place.y)); vec3 bare = k.rgb * flesh * tone * mix(vec3(1.0), vec3(1.14, 1.20, 1.24), step(place.y, 0.8) * step(float(street), -0.5)); ALBEDO = mix(cloth, tame(bare, 0.90) * vec3(1.0, 0.99, 0.90), s); flesh_ = s; cloth_ = 1.0 - s; ROUGHNESS = mix(0.9, clamp(matt(k.rgb * tone) - shine * 0.16, 0.5, 0.85), s); SPECULAR = mix(0.02, 0.18, s);
			if (band.a > 0.5 && zone < 0.3) { float u = dot(vec2(abs(place.x) - 0.5876, place.y - 1.047), vec2(0.681, -0.732)); float on = smoothstep(-0.062, -0.060, u) * smoothstep(-0.012, -0.014, u) * step(0.5, abs(place.x)); float rib = 0.86 + 0.14 * sin(u * 2400.0) * (1.0 - smoothstep(0.0008, 0.0022, fwidth(u))); float rim = 0.72 + 0.28 * smoothstep(0.0, 0.004, min(u + 0.061, -0.013 - u)); ALBEDO = mix(ALBEDO, band.rgb * rib * rim, on); ROUGHNESS = mix(ROUGHNESS, 0.95, on); SPECULAR = mix(SPECULAR, 0.02, on); s *= 1.0 - on; }
			if (!FRONT_FACING) ALBEDO *= 0.3; else ALBEDO *= 1.0 + lift;
		}
		if (zone < 0.7) ALBEDO = mix(dull(ALBEDO, street < 0 ? 0.86 : 0.76), ALBEDO, s);
		if (zone < 0.7 && close > 220.0) { vec4 fine = texture(weave, UV * 68.0) - 0.5; vec2 w = ((zone > 0.5 && kit_ ? fine.zw * 0.8 : fine.xy * 0.55) * (1.0 - s) + (texture(pores, UV * 30.0).rg - 0.5) * 0.30 * s) * smoothstep(220.0, 420.0, close); r.rg += w * 0.5; ALBEDO *= 1.0 + (w.x + w.y) * 0.10 * (1.0 - s); }
		NORMAL_MAP = vec3(r.rg, 1.0); NORMAL_MAP_DEPTH = mix(zone > 0.7 ? 1.3 : street < 0 ? 2.6 : zone < 0.3 ? 1.9 : 1.5, 1.2, s);
	}
	if (sky.w > 0.0 && zone > 0.1 && zone < 0.7) { float soaked = sky.w * (1.0 - flesh_) * (0.45 + 0.55 * smoothstep(0.45, 0.8, open)); ALBEDO *= 1.0 - 0.10 * soaked; ROUGHNESS = mix(ROUGHNESS, 0.58, soaked); }
	if (mast.y > 0.0) { EMISSION += ALBEDO * lamps * 1.7 + kick * edge_ * mix(0.28, 0.17, flesh_) * (0.55 + 0.9 * sqrt(ALBEDO)) * mix(1.0, 1.8, sky.w); }
}
void light() {
	float ATT = ATTENUATION * sunlit;
	bool skin = flesh_ > 0.5; float nl = dot(NORMAL, LIGHT); vec3 w = skin ? vec3(0.19, 0.125, 0.10) : vec3(0.12, 0.11, 0.11); vec3 d = clamp((nl + w) / (1.0 + w), 0.0, 1.0); DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATT * d;
	if (cloth_ > 0.5) { float e = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATT * clamp(nl + 0.25, 0.0, 1.0) * 0.30 * e * e * e; } // the fine hair of cloth catches light at its edge
	if (nl > 0.0) { vec3 h = normalize(LIGHT + VIEW); float n = mix(90.0, 9.0, smoothstep(0.1, 0.9, ROUGHNESS)); SPECULAR_LIGHT += LIGHT_COLOR * ATT * nl * pow(clamp(dot(NORMAL, h), 0.0, 1.0), n) * 0.9 * pow(1.0 - ROUGHNESS, 3.0);
		if (flesh_ > 0.0) { float w_ = max(sweat, moist); float b = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(13.0, 46.0, w_)); float f = 0.028 + 0.5 * pow(1.0 - clamp(dot(VIEW, h), 0.0, 1.0), 5.0); SPECULAR_LIGHT += LIGHT_COLOR * ATT * nl * flesh_ * gloss * f * b * mix(0.55, 1.7, w_) * (1.0 + 4.0 * (0.72 - ROUGHNESS)); } } // the grease of skin, and the water on it when he sweats
}
