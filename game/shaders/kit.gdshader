// The match kit: one garment for every club. Design comes from colours and a pattern, not a painted picture, so any club can wear it.
// UV: the folds it was sewn with. UV2: metres across and up the shirt. COLOR: r shade, g looseness, b part (0 front, .2 back, .4 sleeve, .6 shorts, .8 collar, .85 cuff, 1 hem).
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "colour.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform sampler2D folds_tex : filter_linear_mipmap_anisotropic; // RG folds from the cloth simulation, B how deep in a fold
uniform sampler2D knit_tex : filter_linear_mipmap_anisotropic, repeat_enable; // scanned sports mesh (ambientCG Fabric070): RG slope, B height
uniform sampler2D mark_tex : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black; // name and number
uniform sampler2D front_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent; // badge and sponsor
uniform vec3 main : source_color = vec3(0.0, 0.3, 0.2);
uniform vec3 second : source_color = vec3(0.9);
uniform vec3 trim : source_color = vec3(0.9, 0.4, 0.1);
uniform vec3 sleeve : source_color = vec3(0.0, 0.3, 0.2);
uniform vec3 shorts : source_color = vec3(0.0, 0.3, 0.2);
uniform vec3 shorts_side : source_color = vec3(0.9);
uniform vec3 mark_colour = vec3(1.0);
uniform int pattern = 0; // 0 stripes, 1 sash, 2 halves, 3 chevron, 4 band, 5 plain, 6 tonal stripes
uniform int weave = 1; // tone on tone in the knit: 0 none, 1 waves, 2 ribs, 3 chevrons
uniform float reach = 9.0; // where the short sleeve hands over to the keeper's long one
uniform float seed = 0.0;
uniform float beat = 0.0;
uniform float flow = 0.0;
varying vec3 w; varying float ao; varying float loose; varying float part; varying float along;
void vertex() {
	ao = COLOR.r; loose = COLOR.g; part = COLOR.b; along = COLOR.a * 2.0; float t = beat * 6.2832;
	VERTEX += NORMAL * loose * loose * (sin(t * 2.0 + VERTEX.y * 17.0 + VERTEX.x * 14.0) * 0.6 + sin(t * 2.0 - VERTEX.z * 26.0 + seed * 9.0) * 0.4) * mix(0.0008, 0.010, flow);
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tucked = part > 0.5 && part < 0.7 ? smoothstep(0.74, 0.79, UV2.y) : 0.0;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) - vec4(0.0, 0.0, 0.06 * tucked, 0.0)); // the waist of the shorts stays under the shirt
}
float line(float d, float e) { return smoothstep(-e, e, d); }
void fragment() {
	bool front = part <= 0.1; bool back = part > 0.1 && part < 0.3; bool arm = part > 0.3 && part < 0.5; bool leg = part > 0.5 && part < 0.7; bool collar = part > 0.75 && part < 0.83; bool cuff = part > 0.83 && part < 0.95; bool hem = part > 0.95;
	if (!FRONT_FACING && (front || back) && UV2.y < 0.86) discard; // the inside of the hem never shows over the shorts
	if (reach < 1.0 && (cuff || (arm && along > reach))) discard;
	vec2 q = UV2; float e = clamp(length(fwidth(q)) * 0.6, 0.0004, 0.01); if (back) q.x = -q.x; vec3 a = main; float printed = 0.0; float seam = 0.0;
	if (front || back) {
		float x = q.x * (back ? -1.0 : 1.0); float y = q.y;
		if (pattern == 0) a = mix(second, main, line(abs(fract(x / 0.104 + 0.25) - 0.5) - 0.25, e / 0.104));
		else if (back && pattern < 5) a = main; // a plain back, as most have, for the number
		else if (pattern == 1) a = mix(main, second, line(0.055 - abs(x * 0.80 + (y - 1.20) * 0.60), e));
		else if (pattern == 2) a = mix(main, second, line(x, e));
		else if (pattern == 3) a = mix(main, second, line(0.032 - abs(y - 1.22 - abs(x) * 0.55), e));
		else if (pattern == 4) a = mix(main, second, line(0.05 - abs(y - 1.27), e));
		else if (pattern == 6) a = main * mix(0.80, 1.0, line(abs(fract(x / 0.104 + 0.25) - 0.5) - 0.25, e / 0.104));
		if (pattern == 0 && front) a = mix(a, second, line(0.056 - abs(y - 1.247), e)); // plain cloth behind the sponsor, and behind the number
		if (pattern == 0 && back) a = mix(a, main, line(min(y - 1.06, 0.166 - abs(x)), e));
		float hole_ = abs(q.x) - mix(0.196, 0.158, clamp((y - 1.30) / 0.17, 0.0, 1.0)) + 0.02 * sin(clamp((y - 1.30) / 0.17, 0.0, 1.0) * 3.1416); // the armhole seam curves in over the shoulder
		if (y > 1.22) { a = mix(a, sleeve, line(hole_, e)); seam = smoothstep(0.0022, 0.0008, abs(hole_)); }
	} else if (arm) { a = mix(sleeve, trim, line(q.y - 0.775, 0.004)); float d = abs(q.x + 1.5708) * 0.075; if (reach > 1.0 && UV.x < 0.98) a = mix(a, trim, max(line(0.0045 - abs(d - 0.011), e * 0.1 + 0.0006), 0.0)); }
	else if (leg) a = mix(shorts, shorts_side, line(0.16 - abs(q.x), e * 6.0) * step(part, 0.63));
	else if (collar) a = trim;
	else if (cuff) a = mix(trim, sleeve, line(0.05 - abs(q.y - 0.20), 0.02));
	else if (hem) a = main;
	a = to_lin(a); 
	vec2 cloth_at = arm ? vec2(q.x * 0.075, q.y * 0.28) : leg ? vec2(q.x * 0.11, q.y) : q; float tone_ = weave == 1 ? sin((cloth_at.y + 0.006 * sin(cloth_at.x * 95.0)) * 260.0) : weave == 2 ? sin(cloth_at.x * 700.0) : weave == 3 ? sin((cloth_at.y + abs(fract(cloth_at.x * 9.0) - 0.5) * 0.07) * 300.0) : 0.0;
	float fw = max(fwidth(cloth_at.x), fwidth(cloth_at.y)); if (!collar && !cuff && !(part > 0.63 && part < 0.7)) a *= 1.0 + 0.13 * smoothstep(-0.3, 0.3, tone_) * clamp(1.0 - fw * 90.0, 0.0, 1.0) - 0.065;
	if (front) { vec4 d = texture(front_tex, vec2((q.x + 0.17) / 0.34, (1.45 - q.y) / 0.34)); a = mix(a, to_lin(d.rgb), d.a); printed = d.a; }
	if (back) { vec2 p = vec2(q.x / 0.27 + 0.5, (1.435 - q.y) / 0.36); vec2 i = step(vec2(0.0), p) * step(p, vec2(1.0)); float k = texture(mark_tex, clamp(p, 0.0, 1.0)).r * i.x * i.y; a = mix(a, mark_colour, k); printed = k; }
	float band = (collar || cuff) ? 1.0 : 0.0; vec4 hung = texture(folds_tex, UV); float cavity = band > 0.5 ? 0.92 : hung.b * 1.1;
	// the knit itself, from a scan of real sports mesh; it fades out before it could shimmer
	vec3 knit = texture(knit_tex, cloth_at * 9.0).rgb; float near = clamp(1.25 - fw * 1500.0, 0.0, 1.0) * (1.0 - band) * (1.0 - 0.6 * printed);
	float ribs = sin(q.x * 2200.0) * clamp(1.0 - fwidth(q.x) * 900.0, 0.0, 1.0) * band;
	vec2 n = clamp(hung.xy * (1.0 - band) + 0.5 * band + (knit.xy - 0.5) * near * 0.55 + vec2(ribs * 0.10, 0.0), 0.0, 1.0);
	NORMAL_MAP = vec3(n, 1.0); NORMAL_MAP_DEPTH = 1.15;
	float grey = dot(a, vec3(0.3, 0.6, 0.1)); vec3 yarn = mix(vec3(grey), a, 0.96) * mix(0.80, 0.84, smoothstep(0.5, 0.9, grey)) + 0.004;
	yarn *= mix(1.0, 0.62 + 0.55 * knit.b, near) * (1.0 - 0.35 * seam) * (1.0 + 0.10 * ribs);
	float k = mix(0.30, 1.0, ao) * mix(0.45, 1.0, clamp(cavity, 0.0, 1.0)); if (!FRONT_FACING) k *= 0.30;
	{ float top = max(yarn.r, max(yarn.g, yarn.b)), low = min(yarn.r, min(yarn.g, yarn.b)); yarn *= min(1.0, mix(0.90, 0.40, smoothstep(0.35, 0.85, 1.0 - low / max(top, 0.001))) / max(top, 0.001)); } // a strong dye takes in light: a red shirt in the sun stays red
	ALBEDO = to_out(yarn * k * mix(0.42, 1.0, sunlit(w))); ROUGHNESS = 0.85; SPECULAR = 0.04 * ao; AO = ao * 0.62 * cavity;
}
void light() {
	float nl = dot(NORMAL, LIGHT); float at = mix(1.0, ATTENUATION, smoothstep(0.12, 0.75, nl) * 0.40); float f = max(nl, 0.0); float d = f * f * 1.12 / (f + 0.12) * at; // eases in from nothing: no hard line where the light turns away
	float edge = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0) * 0.45; // light caught in the nap at the edge of the cloth
	DIFFUSE_LIGHT += d * (1.0 + edge) / PI * LIGHT_COLOR;
	vec3 h = normalize(VIEW + LIGHT); float nh = max(dot(NORMAL, h), 0.0); SPECULAR_LIGHT += pow(nh, 16.0) * max(nl, 0.0) * at * SPECULAR_AMOUNT * 0.022 / PI * LIGHT_COLOR; // a dull sheen that runs along the folds, as on damp polyester
}
