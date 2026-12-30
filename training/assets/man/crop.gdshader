// Short curly hair wearing its own photograph: soft, dark between the curls, a dull shine.
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
void fragment() { vec3 c = texture(color_map, UV).rgb; float l = dot(c, vec3(0.33)); ALBEDO = c * 0.8 * mix(0.75, 1.25, smoothstep(0.004, 0.04, l)); ROUGHNESS = 0.9; }
void light() { float nl = dot(NORMAL, LIGHT); float d = clamp((nl + 0.35) / 1.35, 0.0, 1.0); vec3 h = normalize(LIGHT + VIEW); float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 6.0); DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * (d + s * 0.12 * clamp(nl, 0.0, 1.0)); }
