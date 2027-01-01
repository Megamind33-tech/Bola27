// The upper half of the sky, a photograph; its sun stands at the left edge and is turned to where the light comes from.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, fog_disabled;
#include "res://pano.gdshaderinc"
uniform sampler2D photo : source_color, filter_linear, repeat_enable;
uniform vec3 haze : source_color = vec3(0.7); uniform float sun = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 d = normalize(at); vec2 uv = vec2((atan(d.x, -d.z) - sun) / 6.2831853, clamp((0.5 - asin(d.y) / PI) * 2.0 * 0.97, 0.003, 0.985));
	vec2 gx = dFdx(uv), gy = dFdy(uv); gx.x -= round(gx.x); gy.x -= round(gy.x); ALBEDO = seen(mix(textureGrad(photo, uv, gx, gy).rgb, haze, smoothstep(0.12, -0.01, d.y) * 0.85));
}
