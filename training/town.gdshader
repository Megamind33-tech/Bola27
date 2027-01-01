// Everything solid round a court. UV: the surface; UV2: its place in the picture of light, or x < 0: the light is in the colour. CUSTOM0: colour (times light), which surface.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "res://pano.gdshaderinc"
uniform sampler2DArray surfaces : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D light : filter_linear, repeat_disable;
uniform vec3 haze : source_color = vec3(0.7); uniform float thick = 0.002;
varying vec3 tint; varying flat float which; varying float far;
void vertex() { vec3 c = CUSTOM0.rgb; tint = c * c * 2.0; which = floor(CUSTOM0.a * 255.0 + 0.5); far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	vec3 c = texture(surfaces, vec3(UV, which)).rgb * tint; if (UV2.x > -0.5) { vec3 l = texture(light, UV2).rgb; c *= l * l * 2.0; }
	ALBEDO = seen(mix(haze, c, exp(-max(far - 30.0, 0.0) * thick)));
}
