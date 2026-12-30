// Plain training clothes: folds, a weave, and light that wraps softly round the cloth.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 dye : source_color = vec3(0.05, 0.13, 0.42);
uniform float folds = 1.0;
void fragment() { ALBEDO = dye * (FRONT_FACING ? 1.0 : 0.35); ROUGHNESS = 0.9; NORMAL_MAP = texture(normal_map, UV).rgb; NORMAL_MAP_DEPTH = folds; }
void light() { float d = clamp((dot(NORMAL, LIGHT) + 0.18) / 1.18, 0.0, 1.0); float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * d * (1.0 + 0.5 * rim); }
