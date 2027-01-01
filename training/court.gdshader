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
uniform vec4 border : source_color = vec4(0.0); // a strip inside the lines
uniform float slab = 0.0; // the floor was cast in squares so big
uniform sampler2D mark : filter_linear_mipmap, repeat_disable; uniform float mark_ = 0.0; // old white paint in the middle
uniform float leaves = 0.0; // the shadow of trees
uniform sampler2D sunmap : source_color, filter_linear, repeat_disable; uniform vec2 sunroom = vec2(32.0, 21.0); uniform float lit = 0.0; // the light of the day on it, shade of houses and trees
varying vec2 at; varying vec3 all;
void vertex() { all = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; at = all.xz; }
void fragment() {
	vec2 a = abs(at); vec2 o = max(a - half, vec2(0.0)); if (at.y > 0.0 && photo.y < 6.0) o.y *= 0.05; float out_ = length(o); float far = photo.x < 0.0 ? 0.0 : smoothstep(photo.x, photo.y, out_);
	vec3 c = vec3(0.0);
	if (far < 1.0) {
		float big = texture(wear, at.yx * 0.031 + 0.2).r; float mid_ = texture(wear, at * 0.11).r;
		vec3 g = mix(texture(tex, at / tile).rgb, texture(tex, vec2(at.y, -at.x) / (tile * 1.37) + 0.37).rgb, smoothstep(0.15, 0.5, big)) * tint;
		float edge = max(fwidth(at.x) + fwidth(at.y), 0.01); float in_ = smoothstep(edge, -edge, max(a.x - half.x, a.y - half.y)); float box = smoothstep(edge, -edge, length(vec2(half.x - a.x, max(a.y - area.y, 0.0))) - area.x); float ring = smoothstep(edge, -edge, length(at) - 3.0);
		vec4 p = mix(round_, mix(mix(inside, marked, max(box, ring)), border, border.a > 0.0 ? smoothstep(-edge, edge, max(a.x - half.x, a.y - half.y) + 1.5) : 0.0), in_); float lum = dot(g, vec3(0.3, 0.6, 0.1)); float worn = 1.0 - 0.75 * old * smoothstep(0.25, 0.9, mid_ * 0.7 + big * 0.5);
		c = mix(g, p.rgb * (0.45 + 0.55 * mix(1.0, lum / 0.42, 0.25 + 0.75 * old)), p.a * worn) * (0.90 + 0.16 * mix(0.5, big, old));
		if (mark_ > 0.0) { vec2 m = at / 4.6 + 0.5; float w = textureGrad(mark, m, dFdx(at) / 4.6, dFdy(at) / 4.6).r * step(max(abs(at.x), abs(at.y)), 2.3); c = mix(c, vec3(0.74, 0.74, 0.70) * (0.7 + 0.3 * lum / 0.42), w * mark_ * worn); }
		if (slab > 0.0) { vec2 j = abs(fract(at / slab + 0.5 + 0.004 * (mid_ - 0.5)) - 0.5) * slab; float l = min(j.x, j.y); float thin = max(fwidth(at.x) + fwidth(at.y), 0.012); float crack = smoothstep(thin + 0.012, 0.0, l) * min(1.0, 0.035 / thin + 0.25); c *= 1.0 - 0.42 * crack * in_ * (0.35 + 0.65 * smoothstep(0.35, 0.6, mid_)); vec2 sq = floor(at / slab + 0.5); c *= 0.95 + 0.10 * fract(sin(dot(sq, vec2(12.9, 78.2))) * 43758.5); }
		if (leaves > 0.0) { float s = texture(wear, at * 0.043 + vec2(0.13, 0.31)).r * 0.65 + texture(wear, at * 0.21).r * 0.35; c *= 1.0 - leaves * smoothstep(0.44, 0.56, s) * smoothstep(3.0, -9.0, at.y + at.x * 0.25); }
		float foot = min(abs(a.x - half.x - 0.2) + step(half.y + 0.4, a.y) * 9.0, abs(a.y - half.y - 0.2) + step(half.x + 0.4, a.x) * 9.0); c *= 1.0 - 0.32 * exp(-foot * 3.2); // where a wall stands on it less light comes
		if (lit > 0.0) c *= mix(vec3(1.0), mix(texture(sunmap, at / sunroom * 0.5 + 0.5).rgb, vec3(0.50), max(day.x * 0.85, day.z)) / 0.6, 0.72);
		if (day.x > 0.0) c *= mix(vec3(1.0), vec3(0.86, 0.89, 0.92), day.x);
		if (day.y > 0.0) c *= mix(vec3(1.0), vec3(1.04, 0.90, 0.73), day.y);
		if (day.z > 0.0) c *= mix(vec3(1.0), mix(vec3(0.16, 0.19, 0.27), vec3(1.26, 1.29, 1.34) - 0.16 * smoothstep(2.0, 10.0, length(at * vec2(0.5, 1.0))), exp(-out_ * 0.16)), day.z); // the lamps reach the court and not much further
		if (day.w > 0.0) { vec3 v = CAMERA_POSITION_WORLD - all; float f = pow(1.0 - clamp(v.y / length(v), 0.0, 1.0), 3.0); float pool = smoothstep(0.50, 0.68, mid_ * 0.6 + big * 0.4); c = mix(c * mix(1.0, 0.70, day.w), vec3(0.62, 0.66, 0.70), day.w * (0.10 + 0.55 * pool) * (0.15 + f)); } // wet, with water standing where it is low
		c = unfilm(c);
	}
	ALBEDO = far > 0.0 ? mix(c, around(all), far) : c;
}
