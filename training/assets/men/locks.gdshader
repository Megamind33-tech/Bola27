// Short hair: the scalp again, six times, each a little further out and with fewer hairs on it. His outline ends in hair, not in a cut edge.
shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never, specular_disabled, shadows_disabled;
uniform sampler2DArray heads : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray heads_relief : filter_linear_mipmap, repeat_disable; // blue = how much hair grows there
uniform float head = 0.0;
uniform float long_ = 0.005; // metres
uniform vec3 dye : source_color = vec3(0.1); // the colour of his hair
uniform float curl = 0.0; // 1 = tight curls, 0 = it lies back
uniform float sunlit = 1.0;
varying flat float up;
void vertex() { up = COLOR.a; VERTEX += NORMAL * long_ * up / length(MODEL_MATRIX[0].xyz); }
float dot_(vec2 p, out float id) { vec2 c = floor(p); vec2 f = fract(p) - 0.5; vec3 h = fract(vec3(c.xyx) * vec3(0.1031, 0.1030, 0.0973)); h += dot(h, h.yzx + 33.33); h = fract((h.xxy + h.yzz) * h.zyx); id = h.z; return length(f + (h.xy - 0.5) * 0.55); }
void fragment() {
	float grow = texture(heads_relief, vec3(UV, head)).b; float soft = textureLod(heads_relief, vec3(UV, head), 3.6).b; grow = min(grow, smoothstep(0.30, 0.98, soft) * 1.05); float id; vec2 p = UV * mix(vec2(330.0, 250.0), vec2(210.0, 190.0), curl); p += vec2(0.0, mix(-2.2, 0.0, curl)) * up + curl * 0.45 * vec2(sin(up * 9.0 + p.y), cos(up * 8.0 + p.x)); // it lies back, or it curls
	float r = dot_(p, id); float wide = mix(0.62, 0.30, up); float far = max(fwidth(p.x), fwidth(p.y)); float one = 1.0 - smoothstep(wide - 0.16 - far * 0.3, wide + 0.10 + far * 0.3, r); float some = mix(0.85, 0.30, up); // from afar single hairs are a mist
	float full = smoothstep(0.25, 0.9, grow); float tall = step(up * 0.72, 0.5 * id + 0.5 * full); float a = mix(one, some, smoothstep(0.7, 1.6, far)) * tall * smoothstep(up * 0.55, up * 0.55 + 0.45, full) * mix(0.55, 0.95, full); // thinner and shorter towards his forehead
	vec3 c = texture(heads, vec3(UV, head)).rgb; c = mix(c, dye, clamp(dot(c, vec3(0.3, 0.59, 0.11)) / max(dot(dye, vec3(0.3, 0.59, 0.11)), 0.004) * 0.62 - 0.95, 0.0, 1.0)); ALBEDO = c * mix(mix(1.15, 0.72, smoothstep(0.55, 1.0, soft)), 1.22, up) * mix(0.8, 1.25, id) * mix(0.62, 1.1, sunlit); ALBEDO *= 1.0 - 0.45 * smoothstep(0.25, 0.75, dot(ALBEDO, vec3(0.3, 0.59, 0.11))); ALPHA = a; ROUGHNESS = 0.9;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.3)); AO = mix(mix(1.0, 0.6, smoothstep(0.55, 1.0, soft)), 1.1, up); AO_LIGHT_AFFECT = 0.0;
}
