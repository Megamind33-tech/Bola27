// The little of Godot that is needed here: its vectors and turns, worked out exactly as the engine does, and the calls into it. No engine library and no phone kit is needed to build this.
#pragma once
#include "gdextension_interface.h"
extern "C" { double sin(double); double cos(double); double acos(double); double asin(double); double atan2(double, double); double exp(double); double log(double); double pow(double, double); double tanh(double); double fmod(double, double); float sinf(float); float cosf(float); float acosf(float); float atan2f(float, float); void *memset(void *, int, size_t); void *memcpy(void *, const void *, size_t); int memcmp(const void *, const void *, size_t); }
typedef double D;
static const D PI = 3.14159265358979323846;
#define IN static inline __attribute__((always_inline))
IN D sq(D x) { return __builtin_sqrt(x); }
IN D absd(D x) { return __builtin_fabs(x); }
IN D mind(D a, D b) { return a < b ? a : b; }
IN D maxd(D a, D b) { return a > b ? a : b; }
IN D clampd(D x, D a, D b) { return x < a ? a : x > b ? b : x; }
IN D lerpd(D a, D b, D t) { return a + (b - a) * t; }
IN D toward(D a, D b, D d) { return absd(b - a) <= d ? b : a + (b > a ? d : -d); }
IN D smooth(D a, D b, D x) { D s = clampd((x - a) / (b - a), 0.0, 1.0); return s * s * (3.0 - 2.0 * s); }
IN bool about(D a, D b) { if (a == b) return true; D t = 1e-5 * absd(a); if (t < 1e-5) t = 1e-5; return absd(a - b) < t; }
IN D wrapd(D v, D a, D b) { D r = b - a, x = v - r * __builtin_floor((v - a) / r); return about(x, b) ? a : x; }
IN float sqf(float x) { return __builtin_sqrtf(x); }

struct V { float x, y, z; };
IN V v3(D x, D y, D z) { return {(float)x, (float)y, (float)z}; }
IN V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
IN V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
IN V operator-(V a) { return {-a.x, -a.y, -a.z}; }
IN V operator*(V a, D k) { float f = (float)k; return {a.x * f, a.y * f, a.z * f}; }
IN V operator/(V a, D k) { float f = (float)k; return {a.x / f, a.y / f, a.z / f}; }
IN void operator+=(V &a, V b) { a = a + b; }
IN void operator-=(V &a, V b) { a = a - b; }
IN void operator*=(V &a, D k) { a = a * k; }
IN bool operator==(V a, V b) { return a.x == b.x && a.y == b.y && a.z == b.z; }
IN bool operator!=(V a, V b) { return !(a == b); }
IN float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
IN V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
IN float len2(V a) { return dot(a, a); }
IN float len(V a) { return sqf(dot(a, a)); }
IN float dist(V a, V b) { return len(a - b); }
IN V norm(V a) { float l = len2(a); if (l == 0) return {0, 0, 0}; l = sqf(l); return {a.x / l, a.y / l, a.z / l}; }
IN V lerpv(V a, V b, D t) { float f = (float)t; return {a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f, a.z + (b.z - a.z) * f}; }
IN V limit(V a, D m) { float l = len(a), k = (float)m; if (l > 0 && k < l) { a = a / l; a = a * k; } return a; }
IN D angle_to(V a, V b) { return atan2f(len(cross(a, b)), dot(a, b)); }
static const V O3 = {0, 0, 0}, UP = {0, 1, 0};

struct Q { float x, y, z, w; };
static const Q Q1 = {0, 0, 0, 1};
IN Q operator*(Q a, Q b) { return {a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y, a.w * b.y + a.y * b.w + a.z * b.x - a.x * b.z, a.w * b.z + a.z * b.w + a.x * b.y - a.y * b.x, a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z}; }
IN Q inv(Q q) { return {-q.x, -q.y, -q.z, q.w}; }
IN Q neg(Q q) { return {-q.x, -q.y, -q.z, -q.w}; }
IN float dotq(Q a, Q b) { return a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w; }
IN Q normq(Q q) { float l = sqf(dotq(q, q)); return {q.x / l, q.y / l, q.z / l, q.w / l}; }
static Q turn(V axis, D angle) { float d = len(axis); if (d == 0) return {0, 0, 0, 0}; float a = (float)angle * 0.5f, s = sinf(a) / d; return {axis.x * s, axis.y * s, axis.z * s, cosf(a)}; }
static Q arc(V a, V b) { // the shortest turn from one direction to another
	float d = dot(a, b); if (d < -1.0f + 0.00001f) { V p = __builtin_fabsf(a.x) <= __builtin_fabsf(a.y) && __builtin_fabsf(a.x) <= __builtin_fabsf(a.z) ? V{1, 0, 0} : V{0, 1, 0}; p = norm(cross(a, p)); return {p.x, p.y, p.z, 0}; }
	V c = cross(a, b); float s = sqf((1.0f + d) * 2.0f), r = 1.0f / s; return {c.x * r, c.y * r, c.z * r, s * 0.5f}; }
IN D angle(Q q) { float w = q.w; return w >= 1 ? 0.0f : w <= -1 ? 2.0f * (float)PI : 2.0f * acosf(w); }
IN V axis(Q q) { if (__builtin_fabsf(q.w) > 1 - 0.00001f) return {q.x, q.y, q.z}; float r = 1.0f / sqf(1 - q.w * q.w); return {q.x * r, q.y * r, q.z * r}; }
static Q slerp(Q a, Q b, D t_) { float t = (float)t_, c = dotq(a, b); if (c < 0) { c = -c; b = neg(b); } float k0, k1; if (1.0f - c > 0.00001f) { float o = acosf(c), s = sinf(o); k0 = sinf((1.0f - t) * o) / s; k1 = sinf(t * o) / s; } else { k0 = 1.0f - t; k1 = t; }
	return {k0 * a.x + k1 * b.x, k0 * a.y + k1 * b.y, k0 * a.z + k1 * b.z, k0 * a.w + k1 * b.w}; }

struct B { V r[3]; }; // rows, as the engine has it
IN V col(const B &b, int i) { return i == 0 ? V{b.r[0].x, b.r[1].x, b.r[2].x} : i == 1 ? V{b.r[0].y, b.r[1].y, b.r[2].y} : V{b.r[0].z, b.r[1].z, b.r[2].z}; }
IN B cols(V x, V y, V z) { return {{{x.x, y.x, z.x}, {x.y, y.y, z.y}, {x.z, y.z, z.z}}}; }
IN V operator*(const B &b, V v) { return {dot(b.r[0], v), dot(b.r[1], v), dot(b.r[2], v)}; }
IN B operator*(const B &a, const B &b) { V x = col(b, 0), y = col(b, 1), z = col(b, 2); return {{{dot(a.r[0], x), dot(a.r[0], y), dot(a.r[0], z)}, {dot(a.r[1], x), dot(a.r[1], y), dot(a.r[1], z)}, {dot(a.r[2], x), dot(a.r[2], y), dot(a.r[2], z)}}}; }
IN B flip(const B &b) { return {{col(b, 0), col(b, 1), col(b, 2)}}; }
IN float det(const B &b) { return dot(b.r[0], cross(b.r[1], b.r[2])); }
static B inv(const B &b) { V a = cross(b.r[1], b.r[2]), c = cross(b.r[2], b.r[0]), d = cross(b.r[0], b.r[1]); float s = 1.0f / dot(b.r[0], a); return cols(a * s, c * s, d * s); }
static B orth(const B &b) { V x = norm(col(b, 0)), y = col(b, 1), z = col(b, 2); y = norm(y - x * dot(x, y)); z = norm(z - x * dot(x, z) - y * dot(y, z)); return cols(x, y, z); }
static B bq(Q q) { float s = 2.0f / dotq(q, q), xs = q.x * s, ys = q.y * s, zs = q.z * s, wx = q.w * xs, wy = q.w * ys, wz = q.w * zs, xx = q.x * xs, xy = q.x * ys, xz = q.x * zs, yy = q.y * ys, yz = q.y * zs, zz = q.z * zs;
	return {{{1.0f - (yy + zz), xy - wz, xz + wy}, {xy + wz, 1.0f - (xx + zz), yz - wx}, {xz - wy, yz + wx, 1.0f - (xx + yy)}}}; }
static B ba(V a, D angle) { float t = (float)angle, c = cosf(t), s = sinf(t), u = 1 - c; float xx = a.x * a.x, yy = a.y * a.y, zz = a.z * a.z; B r; r.r[0].x = xx + c * (1 - xx); r.r[1].y = yy + c * (1 - yy); r.r[2].z = zz + c * (1 - zz);
	float m = a.x * a.y * u, n = a.z * s; r.r[0].y = m - n; r.r[1].x = m + n; m = a.x * a.z * u; n = a.y * s; r.r[0].z = m + n; r.r[2].x = m - n; m = a.y * a.z * u; n = a.x * s; r.r[1].z = m - n; r.r[2].y = m + n; return r; }
IN V spun(V v, V a, D angle) { return ba(a, angle) * v; }
IN V scale(const B &b) { float s = det(b) < 0 ? -1.0f : 1.0f; return V{len(col(b, 0)), len(col(b, 1)), len(col(b, 2))} * s; }
static Q quat(const B &b) { // of a pure turn
	const V *m = b.r; float t = m[0].x + m[1].y + m[2].z; if (t > 0) { float s = sqf(t + 1.0f), w = s * 0.5f; s = 0.5f / s; return {(m[2].y - m[1].z) * s, (m[0].z - m[2].x) * s, (m[1].x - m[0].y) * s, w}; }
	if (m[0].x >= m[1].y && m[0].x >= m[2].z) { float s = sqf(m[0].x - m[1].y - m[2].z + 1.0f), x = s * 0.5f; s = 0.5f / s; return {x, (m[1].x + m[0].y) * s, (m[2].x + m[0].z) * s, (m[2].y - m[1].z) * s}; }
	if (m[1].y >= m[2].z) { float s = sqf(m[1].y - m[2].z - m[0].x + 1.0f), y = s * 0.5f; s = 0.5f / s; return {(m[0].y + m[1].x) * s, y, (m[2].y + m[1].z) * s, (m[0].z - m[2].x) * s}; }
	float s = sqf(m[2].z - m[0].x - m[1].y + 1.0f), z = s * 0.5f; s = 0.5f / s; return {(m[0].z + m[2].x) * s, (m[1].z + m[2].y) * s, z, (m[1].x - m[0].y) * s}; }
IN Q rotq(const B &b) { B m = orth(b); if (det(m) < 0) { m.r[0] = -m.r[0]; m.r[1] = -m.r[1]; m.r[2] = -m.r[2]; } return quat(m); }

struct T { B b; V o; };
IN V operator*(const T &t, V v) { return t.b * v + t.o; }
IN T operator*(const T &a, const T &c) { return {a.b * c.b, a * c.o}; }
IN T inv(const T &t) { B i = inv(t.b); return {i, i * -t.o}; }
static B qs(Q q, V s) { B b = bq(q); for (int i = 0; i < 3; i++) { b.r[i].x *= s.x; b.r[i].y *= s.y; b.r[i].z *= s.z; } return b; }
static T between(const T &a, const T &c, D k) { return {qs(normq(slerp(rotq(a.b), rotq(c.b), k)), lerpv(scale(a.b), scale(c.b), k)), lerpv(a.o, c.o, k)}; }
