// The upper half of the sky, a photograph; its sun stands at the left edge and is turned to where the light comes from.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, fog_disabled;
#include "res://pano.gdshaderinc"
uniform sampler2D photo : source_color, filter_linear, repeat_enable;
uniform vec3 haze : source_color = vec3(0.7); uniform float sun = 0.0; uniform float dusk = 0.0; // 1 = the sun has gone down: dark blue over the last light
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 d = normalize(at); vec2 uv = vec2((atan(d.x, -d.z) - sun) / 6.2831853, clamp((0.5 - asin(d.y) / PI) * 2.0 * 0.97, 0.003, 0.985));
	vec2 gx = dFdx(uv), gy = dFdy(uv); gx.x -= round(gx.x); gy.x -= round(gy.x); ALBEDO = plain(mix(textureGrad(photo, uv, gx, gy).rgb, haze, smoothstep(0.12, -0.01, d.y) * 0.85));
	if (day.x > 0.0) { float l = dot(ALBEDO, vec3(0.3, 0.59, 0.11)); ALBEDO = mix(ALBEDO, vec3(0.50, 0.54, 0.59) * (0.72 + 0.42 * l) * mix(1.0, 0.82, smoothstep(0.0, 0.5, d.y)), day.x * 0.88); } // one cloud over everything
	if (day.y > 0.0) ALBEDO = mix(ALBEDO, ALBEDO * mix(vec3(1.10, 0.84, 0.58), vec3(0.86, 0.80, 0.90), smoothstep(0.0, 0.45, d.y)), day.y);
	float night = max(dusk, day.z); if (night > 0.0) { float l = dot(ALBEDO, vec3(0.3, 0.59, 0.11)), h = clamp(d.y, 0.0, 1.0); vec3 n = mix(vec3(0.20, 0.11, 0.10), mix(vec3(0.045, 0.07, 0.17), vec3(0.008, 0.016, 0.055), smoothstep(0.25, 0.95, h)), smoothstep(0.0, 0.32, h)); ALBEDO = mix(ALBEDO, n * (0.55 + 0.75 * l), night); }
}
