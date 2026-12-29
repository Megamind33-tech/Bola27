// The Compatibility renderer works in screen (sRGB) colour, the Mobile renderer in linear light.
// Shaders here do their maths in linear: to_lin() after reading a colour texture, to_out() when writing ALBEDO.
#define to_lin(c) (OUTPUT_IS_SRGB ? srgb_lin(c) : (c))
#define to_out(c) (OUTPUT_IS_SRGB ? lin_srgb(c) : (c))
vec3 srgb_lin(vec3 c) { return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 lin_srgb(vec3 c) { c = max(c, vec3(0.0)); return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }
