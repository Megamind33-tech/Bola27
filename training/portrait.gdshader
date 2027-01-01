// A man's picture in the shirt of any team: he was photographed in blue with white edges, and only that is dyed, in the pattern of the team. whole: he stands there from head to foot.
shader_type canvas_item;
#include "res://design.gdshaderinc"
uniform sampler2D crest : filter_linear_mipmap, repeat_disable;
uniform bool has = false; // there is an emblem to put where the old one was
uniform bool whole = false;
uniform int design = 0;
uniform vec3 shirt = vec3(0.13, 0.27, 0.66);
uniform vec3 second = vec3(0.13, 0.27, 0.66);
uniform vec3 trim = vec3(0.95);
uniform vec3 shorts = vec3(0.1);
uniform vec3 socks = vec3(0.1);
float in_(vec2 p, vec4 r) { vec2 q = smoothstep(r.xy - 0.004, r.xy + 0.004, p) * smoothstep(r.zw + 0.004, r.zw - 0.004, p); return q.x * q.y; }
varying vec4 tone; // how much light the page gives him
void vertex() { tone = COLOR; }
void fragment() {
	vec4 c = COLOR; vec2 p = UV; vec2 from = vec2(0.0); // where his old emblem and name were, cloth from beside them
	if (whole) { if (in_(p, vec4(0.490, 0.280, 0.650, 0.350)) > 0.5) from = vec2(0.0, 0.070); else if (in_(p, vec4(0.600, 0.208, 0.660, 0.272)) > 0.5) from = vec2(-0.065, 0.0); }
	else if (in_(p, vec4(0.570, 0.720, 0.685, 0.850)) > 0.5) from = vec2(-0.115, 0.0); else if (p.y > 0.910 && p.x > 0.19 && p.x < 0.73) from = vec2(0.0, -0.095);
	if (from != vec2(0.0)) c.rgb = texture(TEXTURE, p + from).rgb * tone.rgb;
	if (from.x != 0.0) { vec2 e = whole ? vec2(0.600, 0.660) : vec2(0.570, 0.685); float u = smoothstep(e.x, e.y, p.x); c.rgb = mix(texture(TEXTURE, vec2(2.0 * e.x - p.x, p.y)).rgb, texture(TEXTURE, vec2(2.0 * e.y - p.x, p.y)).rgb, whole ? 0.0 : u) * tone.rgb; } // mirrored from both sides, so that the folds meet
	float k = smoothstep(0.03, 0.13, c.b - max(c.r, c.g)); float grey = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)); float white = smoothstep(0.42, 0.62, min(c.r, min(c.g, c.b))) * smoothstep(0.24, 0.12, grey) * (1.0 - k);
	vec2 m = whole ? vec2((p.x - 0.50) * 1.7, 1.46 - (p.y - 0.16) * 1.45) : vec2((p.x - 0.455) * 0.62, 1.46 - (p.y - 0.57) * 0.70); float sleeve = whole ? step(p.x, 0.40 - (p.y - 0.18) * 0.12) + step(0.655, p.x) : step(0.165 + (1.46 - m.y) * 0.12, abs(m.x)) * step(m.y, 1.43);
	float place = whole ? step(0.13, p.y) * step(p.y, 0.62) : step(0.5, p.y); white *= place; if (whole) white *= max(max(step(p.y, 0.275), step(p.x, 0.385) * step(p.y, 0.36)), step(0.55, p.y)); // elsewhere it is only light on the cloth
	vec3 cloth = shirt; if (whole && p.y > 0.525) cloth = p.y > 0.655 ? socks : shorts; else cloth = mix(shirt, second, dye(design, m, false, min(sleeve, 1.0), max(fwidth(m.x), 0.0008)));
	float light = clamp(c.b / 0.62, 0.0, 1.35); vec3 o = mix(c.rgb, cloth * light, k); o = mix(o, trim * clamp(c.g / 0.86, 0.0, 1.1), white); if (whole) o = mix(o, min(cloth * 1.15 + 0.05, vec3(1.0)), smoothstep(0.42, 0.62, min(c.r, min(c.g, c.b))) * step(0.275, p.y) * step(p.y, 0.55) * step(0.385, p.x) * step(p.x, 0.66) * (1.0 - k));
	if (has) { vec2 q = whole ? (p - vec2(0.600, 0.207)) / vec2(0.060, 0.066) : (p - vec2(0.566, 0.722)) / vec2(0.126, 0.112); if (all(greaterThan(q, vec2(0.0))) && all(lessThan(q, vec2(1.0)))) { vec4 z = texture(crest, vec2(4.0 + 248.0 * q.x, 132.0 + 248.0 * q.y) / vec2(512.0, 384.0)); o = mix(o, z.rgb * 0.95 * tone.rgb, z.a * step(0.05, c.a)); } }
	COLOR = vec4(o, c.a);
}
