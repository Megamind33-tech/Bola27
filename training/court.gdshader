shader_type spatial;
// The floor of a place in one cheap pass: the ground of the place itself, worn paint on it, and further out the photograph.
render_mode cull_back, unshaded, shadows_disabled;
#include "res://pano.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform float tile = 3.2; // metres
uniform vec3 tint : source_color = vec3(1.0);
uniform vec2 half = vec2(20.0, 10.0);
uniform vec2 area = vec2(6.0, 1.5); // how far from the posts, half the goal
uniform vec4 inside : source_color = vec4(0.0); // paint; a = how much of it
uniform vec4 marked : source_color = vec4(0.0); // in the areas and the middle
uniform vec4 round_ : source_color = vec4(0.0); // round the court
uniform float old = 1.0; // how much of the paint is worn off
uniform vec2 photo = vec2(4.0, 10.0); // from so far outside the lines it turns into the photograph; x < 0: never
varying vec2 at; varying vec3 all;
void vertex() { all = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; at = all.xz; }
void fragment() {
	vec2 a = abs(at); vec2 o = max(a - half, vec2(0.0)); if (at.y > 0.0 && photo.y < 6.0) o.y *= 0.05; float out_ = length(o); float far = photo.x < 0.0 ? 0.0 : smoothstep(photo.x, photo.y, out_);
	vec3 c = vec3(0.0);
	if (far < 1.0) {
		float big = texture(wear, at.yx * 0.031 + 0.2).r; float mid_ = texture(wear, at * 0.11).r;
		vec3 g = mix(texture(tex, at / tile).rgb, texture(tex, vec2(at.y, -at.x) / (tile * 1.37) + 0.37).rgb, smoothstep(0.15, 0.5, big)) * tint;
		float edge = max(fwidth(at.x) + fwidth(at.y), 0.01); float in_ = smoothstep(edge, -edge, max(a.x - half.x, a.y - half.y)); float box = smoothstep(edge, -edge, length(vec2(half.x - a.x, max(a.y - area.y, 0.0))) - area.x); float ring = smoothstep(edge, -edge, length(at) - 3.0);
		vec4 p = mix(round_, mix(inside, marked, max(box, ring)), in_); float lum = dot(g, vec3(0.3, 0.6, 0.1)); float worn = 1.0 - 0.75 * old * smoothstep(0.25, 0.9, mid_ * 0.7 + big * 0.5);
		c = mix(g, p.rgb * (0.45 + 0.55 * mix(1.0, lum / 0.42, 0.25 + 0.75 * old)), p.a * worn) * (0.90 + 0.16 * mix(0.5, big, old));
		float foot = min(abs(a.x - half.x - 0.2) + step(half.y + 0.4, a.y) * 9.0, abs(a.y - half.y - 0.2) + step(half.x + 0.4, a.x) * 9.0); c *= 1.0 - 0.32 * exp(-foot * 3.2); // where a wall stands on it less light comes
		c = unfilm(c);
	}
	ALBEDO = far > 0.0 ? mix(c, around(all), far) : c;
}
