// People off the ball: photographed clothes and faces; a red tracksuit is dyed to the club's colour.
shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "colour.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 club = vec3(0.02, 0.2, 0.1); // linear
uniform float dye = 0.0;
uniform float swap = 0.0; // turns blue workwear red
uniform float cut = 0.0;
uniform vec3 tone = vec3(1.0); // the hands follow the face he was given
void fragment() {
	vec4 t = texture(albedo_tex, UV); vec3 a = to_lin(t.rgb); if (a.b > a.r * 1.6) a = mix(a, vec3(a.b * 0.95, a.g * 0.35, a.r * 0.8), swap);
	float red = clamp((a.r - max(a.g, a.b) * 2.4) / 0.05, 0.0, 1.0) * dye; a = mix(a, club * (0.25 + a.r * 3.2) + max(a.g, a.b) * 0.5, red);
	float hand = smoothstep(1.35, 1.7, a.r / max(a.b, 0.004)) * smoothstep(1.08, 1.2, a.r / max(a.g, 0.004)) * smoothstep(0.03, 0.10, a.r) * (1.0 - red); a = mix(a, a * tone, hand);
	ALBEDO = to_out(a * 0.62); ROUGHNESS = 1.0; SPECULAR = 0.0;
	if (cut > 0.0) { ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = cut; }
}
