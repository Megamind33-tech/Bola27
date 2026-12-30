// Every surface of a stand (bowl.gd). COLOR: paint, and how much sky the spot sees. UV: metres along the stand, and rows or metres up. UV2.x: what it is.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "colour.gdshaderinc"
#include "sunshade.gdshaderinc"
uniform sampler2D cast_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stain_tex : filter_linear_mipmap;
uniform sampler2DArray surf : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // photographs: 0 roof steel, 1 glass front, 2 brick with windows, 3 brick, 4 profiled sheet, 5 asphalt, 6 cladding, 7 concrete
uniform float night = 0.0;
vec3 photo(vec2 uv, float k) { return to_lin(texture(surf, vec3(uv, k)).rgb); }
vec3 dyed(vec2 uv, float k, vec3 c) { vec3 t = photo(uv, k); float m = dot(to_lin(textureLod(surf, vec3(0.5, 0.5, k), 9.0).rgb), vec3(0.33)); return c * dot(t, vec3(0.33)) / max(m, 0.01); } // the photograph's grain in another paint
varying vec3 w; varying vec3 n; varying flat float what;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = mat3(MODEL_MATRIX) * NORMAL; what = UV2.x; }
void fragment() {
	vec3 a = COLOR.rgb; float open = COLOR.a; float px = max(fwidth(UV.x), 0.0005), py = max(fwidth(UV.y), 0.0005); float lit = 0.0; vec3 up = normalize(n);
	float grime = texture(stain_tex, vec2(w.x * 0.09 + w.z * 0.09, w.y * 0.03 + w.z * 0.02)).r;
	float shade = 1.0;
	if (what < 0.5) a *= mix(0.80, 1.10, grime); // painted steel, walls
	else if (what < 1.5) { // terrace: treads, risers, seats in club colours, stairs every 8 m, the mouths of the tunnels
		float row = UV.y, f = fract(row); vec3 cast = to_lin(texture(cast_tex, UV * vec2(0.45, 0.36)).rgb) * vec3(0.46, 0.45, 0.44); float m = mod(UV.x, 8.0);
		float seat = smoothstep(0.25, 0.35, f) * (1.0 - smoothstep(0.88, 0.96, f)); float gap = smoothstep(0.42, 0.48, abs(fract(UV.x / 0.52) - 0.5));
		seat = mix(seat * (1.0 - 0.8 * gap), 0.55, clamp(max(px * 1.6, py * 1.6), 0.0, 1.0));
		float stair = 1.0 - smoothstep(1.10 - px, 1.10 + px, m); a = mix(cast * mix(0.35, 0.95, smoothstep(0.0, 0.3, f)), a * mix(0.42, 0.26, night), seat * (1.0 - stair)); a = mix(a, cast * mix(1.25, 0.75, step(0.5, fract(row * 2.0))), stair);
		float s = mod(UV.x, 16.0); float hole = step(1.2, s) * step(s, 4.0) * step(9.0, row) * step(row, 13.0) * UV2.y; a = mix(a, vec3(0.012, 0.011, 0.010), hole);
		float lip = step(1.0, s) * step(s, 4.2) * step(8.7, row) * step(row, 13.3) * UV2.y * (1.0 - hole); a = mix(a, vec3(0.13, 0.125, 0.12), lip); up = vec3(0.0, 1.0, 0.0);
	}
	else if (what < 2.5) { a = dyed(UV / 2.6, 4.0, a) * mix(0.80, 1.10, grime) * (1.0 - 0.18 * smoothstep(0.42, 0.5, abs(fract(UV.x / 1.0) - 0.5)) * clamp(1.0 - px * 2.0, 0.0, 1.0)); } // roof from above: sheets
	else if (what < 3.5) { float rib = smoothstep(0.44, 0.47, abs(fract(UV.x / 4.0) - 0.5)); float purlin = smoothstep(0.42, 0.46, abs(fract(UV.y / 2.5) - 0.5)); if (a.r > 0.3) a *= 0.8 + 0.5 * rib + 0.4 * purlin; else { vec3 t = photo(vec2(UV.x / 8.0, 1.0 - UV.y / 13.0), 0.0); a = mix(vec3(dot(t, vec3(0.33))), t, 0.45) * 1.5; } } // from below: rafters and purlins
	else if (what < 4.5) { // glass front with the lights on behind it
		float bar = smoothstep(0.44, 0.47, abs(fract(UV.x / 2.4) - 0.5)); float room = fract(sin(floor(UV.x / 2.4) * 12.9898) * 43758.5); vec3 inside = vec3(0.75, 0.50, 0.26) * (0.15 + 0.85 * step(0.35, room)) * mix(0.30, 0.55, night) * (0.6 + 0.4 * smoothstep(0.2, 0.9, UV.y));
		vec3 t = photo(vec2(UV.x / 9.0, 1.0 - UV.y), 1.0); float pane = smoothstep(0.02, 0.16, t.b - t.r * 0.86); a = mix(t * mix(0.55, 0.16, night), mix(vec3(0.05, 0.07, 0.09), inside, 0.75), pane * mix(0.55, 0.9, night)); lit = 1.0;
	}
	else if (what < 5.5) { lit = 1.0; a *= mix(2.0, 5.0, night); } // lamps
	else if (what > 6.5 && what < 7.5) { bool brick = a.r > a.b * 1.55; a = brick ? mix(dyed(UV / 1.7, 3.0, a), photo(UV / 1.7, 3.0) * 1.3, 0.35) : dyed(UV / 3.4, 6.0, a); a *= mix(0.72, 1.08, grime) * mix(0.75, 1.0, smoothstep(0.0, 1.5, UV.y)); }
	else if (what > 7.5) { vec3 t = photo(vec2(UV.x / 13.0, 1.0 - UV.y), 2.0); float pane = smoothstep(0.10, 0.25, t.b); a = mix(mix(t * 0.75, dyed(vec2(UV.x / 13.0, 1.0 - UV.y), 2.0, a) * 0.6, a.r > a.b * 1.55 ? 0.35 : 0.85), mix(t * 0.35, vec3(0.75, 0.50, 0.26) * 0.6 * step(0.45, fract(sin(floor(UV.x / 3.25) * 12.9898) * 43758.5)), night), pane); }
	else { float cell = length(vec2(fract(UV.x / 4.0 + floor(UV.y / 4.0) * 0.5) - 0.5, fract(UV.y / 4.0) - 0.5)); a *= mix(1.1, 0.7, smoothstep(0.2, 0.6, cell)) * mix(1.0, 1.1, night); lit = night; } // cushions that glow after dark
	bool roof = what > 1.5 && what < 2.5; float sun = roof ? 1.0 : sunlit(w); vec3 light;
	if (night > 0.5) light = vec3(0.80, 0.82, 0.86) * (roof ? 0.10 : mix(0.22, 0.78, open)) * (0.7 + 0.3 * up.y);
	else light = vec3(0.34, 0.41, 0.52) * mix(0.28, 1.0, open) * (0.75 + 0.25 * up.y) + vec3(1.62, 1.55, 1.42) * sun * max(dot(up, sun_dir.xyz), 0.0) * step(0.02, open);
	ALBEDO = to_out(a * mix(light, vec3(1.0), lit));
}
