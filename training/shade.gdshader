shader_type spatial;
// The shadow on the ground: the same body again, laid flat along the sunlight. The stencil lets every spot darken only once.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, skip_vertex_transform;
stencil_mode read, write, compare_not_equal, 1;
uniform vec3 sun = vec3(0.0, -1.0, 0.0);
uniform float dark = 0.36;
void vertex() { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; w += sun * (max(w.y, 0.0) / -sun.y); w.y = 0.0; VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz * 0.997; }
void fragment() { ALBEDO = vec3(0.004, 0.010, 0.012); ALPHA = dark; }
