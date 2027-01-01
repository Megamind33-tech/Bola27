// A 360 degree photograph thrown on what stands round the court. eye = where it was taken, mid = the part of the picture that lies straight ahead (-z).
uniform sampler2D pano : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 eye = vec3(0.0, 1.7, 0.0);
uniform float mid = 0.5;
uniform float lift = 1.0; // below 1 = a photograph taken on a dull day is made lighter
uniform vec3 warm = vec3(1.0); // the ground in it, below the horizon, in a warmer light
const float TOP = 0.25; const float LOW = 0.70; // art/places.py cuts it there
// the way back through the film curve, so that the photograph comes out as it was taken (this renderer keeps screen colours until the end)
vec3 unfilm(vec3 c) {
	const float KA = 0.88; const float KB = 0.60; const float KC = 0.10; const float KD = 0.20; const float KE = 0.01; const float KF = 0.30;
	float w = (KA + KC * KB + KD * KE) / (KA + KB + KD * KF) - KE / KF; vec3 y = min(mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045))), vec3(0.98)) * w + KE / KF;
	vec3 a = KA * (1.0 - y); vec3 b = KB * (KC - y); vec3 d = KD * (vec3(KE) - y * KF); vec3 x = max((-b + sqrt(max(b * b - 4.0 * a * d, vec3(0.0)))) / (2.0 * a), vec3(0.0)); return mix(1.055 * pow(x, vec3(1.0 / 2.4)) - 0.055, x * 12.92, step(x, vec3(0.0031308)));
}
vec3 plain(vec3 c) { return unfilm(pow(max(c, vec3(0.0)), vec3(1.0 / 2.2))); }
global uniform vec4 day; // what the day is like: grey, golden, night, wet (scripts/weather.gd)
// The light of the day on what was lit for a clear one. near: how much of the lamps of the court reaches it at night.
vec3 daylight(vec3 c, float near) {
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	if (day.x > 0.0) c = mix(c, mix(c, vec3(l), 0.35) * vec3(0.72, 0.78, 0.85) / (0.60 + 1.1 * l), day.x);
	if (day.y > 0.0) c = mix(c, c * vec3(1.12, 0.84, 0.56), day.y);
	if (day.z > 0.0) c = mix(c, mix(mix(c, vec3(l), 0.45) * vec3(0.045, 0.062, 0.11) / (0.5 + 1.5 * l), c * vec3(0.66, 0.70, 0.76) / (0.75 + 0.5 * l), near), day.z);
	return c;
}
float lamps(vec3 at) { return exp(-max(length(max(abs(at.xz) - vec2(20.0, 10.5), vec2(0.0))), 0.0) * 0.12 - max(at.y - 5.0, 0.0) * 0.16); } // how much of their light comes so far
vec3 seen(vec3 c) { return plain(daylight(c, 0.0)); } // a colour worked out in light: shown as it is
vec3 around(vec3 at) {
	vec3 d = normalize(at - eye); vec2 uv = vec2(mid + atan(d.x, -d.z) / 6.2831853, (0.5 - asin(clamp(d.y, -1.0, 1.0)) / 3.14159265 - TOP) / (LOW - TOP));
	vec2 gx = dFdx(uv); vec2 gy = dFdy(uv); gx.x -= round(gx.x); gy.x -= round(gy.x); uv.y = clamp(uv.y, 0.004, 0.996);
	return unfilm(pow(textureGrad(pano, uv, gx, gy).rgb, vec3(lift)) * mix(vec3(1.0), warm, smoothstep(0.0, -0.035, d.y)));
}
