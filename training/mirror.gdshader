shader_type spatial;
// A wet court gives back who runs over it: his body again, upside down, laid on the floor where the eye would see it. Clearer in the puddles, and fading with his height. COLOR.g = what it is of him, as in man.gdshader.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, skip_vertex_transform;
stencil_mode read, write, compare_not_equal, 2;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform vec3 shirt : source_color; uniform vec3 shorts : source_color; uniform vec3 socks : source_color; uniform vec3 skin_ = vec3(0.3); uniform vec3 hands = vec3(0.3);
varying vec3 dye; varying vec2 at; varying float much;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = max(w.y, 0.0); vec3 e = CAMERA_POSITION_WORLD; vec3 f = mix(vec3(w.x, -h, w.z), e, h / (e.y + h)); f.y = 0.0; at = f.xz;
	float g = COLOR.g; dye = g < 0.1 ? skin_ : g < 0.3 ? shirt : g < 0.5 ? shorts : g < 0.7 ? socks : g < 0.9 ? vec3(0.05) : hands; vec3 v = normalize(e - f); much = (0.28 + 0.6 * pow(1.0 - v.y, 3.0)) * (1.0 - smoothstep(0.5, 2.1, h)); VERTEX = (VIEW_MATRIX * vec4(f, 1.0)).xyz * 0.9975; }
void fragment() { float pool = smoothstep(0.46, 0.68, texture(wear, at * 0.11).r * 0.6 + texture(wear, at.yx * 0.031 + 0.2).r * 0.4); ALBEDO = dye * 0.75 + 0.02; ALPHA = much * (0.45 + 0.55 * pool); }
