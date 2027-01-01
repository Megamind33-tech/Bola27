// Everything solid round a court. UV: the surface; UV2: its place in the picture of light, or x < 0: the light is in the colour. CUSTOM0: colour (times light), which surface.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "res://pano.gdshaderinc"
uniform sampler2DArray surfaces : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D light : filter_linear, repeat_disable;
uniform vec3 haze : source_color = vec3(0.7); uniform float thick = 0.002;
varying vec3 tint; varying vec3 at; varying flat float which; varying float far;
void vertex() { vec3 c = CUSTOM0.rgb; tint = c * c * 2.0; which = floor(CUSTOM0.a * 255.0 + 0.5); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	vec3 c = texture(surfaces, vec3(UV, which)).rgb * tint; if (UV2.x > -0.5) { vec3 l = texture(light, UV2).rgb; c *= l * l * 2.0; }
	float air = exp(-max(far - 30.0, 0.0) * thick); vec3 o = daylight(mix(haze, c, air), day.z > 0.0 ? lamps(at) : 0.0);
	if (day.z > 0.0 && (which == 14.0 || which == 18.0 || (which > 9.5 && which < 13.5))) { // somebody is at home
		vec3 t = texture(surfaces, vec3(UV, which)).rgb; vec2 cell = which == 14.0 ? floor(vec2((at.x + at.z) * 0.36, at.y / 3.05)) : floor(UV * (which == 10.0 ? vec2(14.0, 8.0) : vec2(6.0, 6.0))) + which; float a = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5);
		float glass = which == 14.0 ? step(fract(UV.y), 0.5) * smoothstep(0.56, 0.42, t.g) * smoothstep(0.012, 0.03, t.g) : smoothstep(0.0, 0.03, t.b - t.r) * smoothstep(0.42, 0.22, t.r); o = mix(o, mix(vec3(0.95, 0.58, 0.22), vec3(0.70, 0.76, 0.80), step(0.8, fract(a * 7.0))) * (0.35 + 0.5 * fract(a * 13.0)), glass * step(a, 0.34) * air * day.z);
	}
	ALBEDO = plain(o);
}
