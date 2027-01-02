// The seven corrections of a man's bones, in the phone's own machine code: settle, gaze, swing, plant, arms, solid, twist.
// scripts/<the same name>.gd is the readable original of each, with the reasons; both must do the same (tools/native.gd compares them bone by bone). Change one, change the other.
#include "godot.h"
typedef void *Obj;
static GDExtensionInterfaceGetProcAddress get_proc; static GDExtensionClassLibraryPtr lib;
static GDExtensionInterfaceObjectMethodBindPtrcall pcall; static GDExtensionInterfaceMemAlloc2 alloc; static GDExtensionInterfaceMemFree2 release; static GDExtensionInterfaceClassdbConstructObject3 construct; static GDExtensionInterfaceObjectSetInstance set_instance; static GDExtensionInterfaceObjectGetInstanceId instance_id;
static GDExtensionInterfaceVariantGetType vtype; static GDExtensionInterfaceVariantNewCopy vcopy; static GDExtensionInterfaceVariantDestroy vfree; static GDExtensionInterfaceArrayOperatorIndex aindex; static GDExtensionInterfaceStringNameNewWithLatin1Chars sname; static GDExtensionInterfaceStringNewWithLatin1Chars snew; static GDExtensionInterfaceStringToLatin1Chars stext; static GDExtensionInterfaceClassdbGetMethodBind mbind; static GDExtensionPtrDestructor sfree;
static GDExtensionTypeFromVariantConstructorFunc to_f, to_i, to_b, to_v, to_o; static GDExtensionVariantFromTypeConstructorFunc of_f, of_i, of_b, of_v, of_o, of_a; static GDExtensionInterfaceVariantConstruct vmake;
typedef void *Name; typedef struct { uint64_t w[3]; } Var; // a StringName is one pointer; a Variant is 24 bytes when numbers are single precision
static Name name(const char *s) { Name n = nullptr; sname(&n, s, 0); return n; }

// ---- calls into the skeleton
static GDExtensionMethodBindPtr m_find, m_count, m_parent, m_rest, m_grest, m_gpos, m_grot, m_gscl, m_spos, m_srot, m_sscl, m_name, m_skel, m_world, m_place, m_keys, m_when, m_apos, m_arot;
template <class R> IN R ask(GDExtensionMethodBindPtr m, Obj o) { R r; pcall(m, o, nullptr, &r); return r; }
template <class R> IN R ask(GDExtensionMethodBindPtr m, Obj o, int64_t i) { R r; const void *a[1] = {&i}; pcall(m, o, a, &r); return r; }
template <class A> IN void tell(GDExtensionMethodBindPtr m, Obj o, int64_t i, const A &v) { const void *a[2] = {&i, &v}; pcall(m, o, a, nullptr); }

enum { Pelvis, Spine, Spine1, Spine2, Neck, Head, LThigh, RThigh, LCalf, RCalf, LFoot, RFoot, LToe, RToe, LUpper, RUpper, LFore, RFore, LHand, RHand, LF0, RF0, LF1, RF1, LF2, RF2, LF4, RF4, LF02, RF02, LF12, RF12, LF22, RF22, LF42, RF42, LF21, RF21, LForeT, RForeT, LUpT, RUpT, LHip, RHip, LKnee, RKnee, LSh, RSh, LElb, RElb, NB };
static const char *const BONES[NB] = {"Pelvis", "Spine", "Spine1", "Spine2", "Neck", "Head", "L Thigh", "R Thigh", "L Calf", "R Calf", "L Foot", "R Foot", "L Toe0", "R Toe0", "L UpperArm", "R UpperArm", "L Forearm", "R Forearm", "L Hand", "R Hand", "L Finger0", "R Finger0", "L Finger1", "R Finger1", "L Finger2", "R Finger2", "L Finger4", "R Finger4", "L Finger02", "R Finger02", "L Finger12", "R Finger12", "L Finger22", "R Finger22", "L Finger42", "R Finger42", "L Finger21", "R Finger21", "L ForeTwist", "R ForeTwist", "L UpTwist", "R UpTwist", "L HipHalf", "R HipHalf", "L KneeHalf", "R KneeHalf", "L ShoulderHalf", "R ShoulderHalf", "L ElbowHalf", "R ElbowHalf"};
static const int MAX = 128;

// ---- one man's bones while they are worked on: each is read from the engine once, turned here as often as it takes, and written back once
struct Work {
	Obj sk; int n; const short *par; V pos[MAX]; Q rot[MAX]; V scl[MAX]; T g[MAX]; uint8_t have[MAX], good[MAX], dp[MAX], dr[MAX], ds[MAX];
	void begin(Obj s, int count, const short *p) { sk = s; n = count; par = p; memset(have, 0, n); memset(good, 0, n); memset(dp, 0, n); memset(dr, 0, n); memset(ds, 0, n); }
	void need(int i) { if (!have[i]) { pos[i] = ask<V>(m_gpos, sk, i); rot[i] = ask<Q>(m_grot, sk, i); scl[i] = ask<V>(m_gscl, sk, i); have[i] = 1; } }
	T local(int i) { need(i); return {qs(rot[i], scl[i]), pos[i]}; }
	const T &at(int i) { if (!good[i]) { int p = par[i]; if (p >= 0) { T l = local(i); g[i] = at(p) * l; } else g[i] = local(i); good[i] = 1; } return g[i]; }
	void stale(int i) { if (!good[i]) return; good[i] = 0; for (int j = i + 1; j < n; j++) if (good[j] && par[j] >= 0 && !good[par[j]]) good[j] = 0; }
	void put_pos(int i, V v) { need(i); pos[i] = v; dp[i] = 1; stale(i); }
	void put_rot(int i, Q q) { need(i); rot[i] = q; dr[i] = 1; stale(i); }
	void put(int i, const T &t) { need(i); int p = par[i]; T l = p >= 0 ? inv(at(p)) * t : t; pos[i] = l.o; rot[i] = rotq(l.b); V s = scale(l.b); dp[i] = dr[i] = 1; if (len2(s - scl[i]) > 1e-10f) { scl[i] = s; ds[i] = 1; } stale(i); }
	void put(int i, const B &b, V o) { T t = {b, o}; put(i, t); }
	static bool fine(V v) { return len2(v) < 1e12f; } // false for what is not a number as well
	void end() { for (int i = 0; i < n; i++) if (have[i]) { if (dp[i] && fine(pos[i])) tell(m_spos, sk, i, pos[i]); if (dr[i] && dotq(rot[i], rot[i]) < 4.0f) tell(m_srot, sk, i, rot[i]); if (ds[i]) tell(m_sscl, sk, i, scl[i]); } }
};
static Work W;

struct Mod { Obj me; int kind; Obj sk; int n; short par[MAX]; short id[NB];
	Obj look() { Obj s = ask<Obj>(m_skel, me); if (!s || s == sk) return s; sk = s; n = (int)ask<int64_t>(m_count, s); if (n > MAX) n = MAX; for (int i = 0; i < n; i++) par[i] = (short)ask<int64_t>(m_parent, s, i);
		for (int i = 0; i < NB; i++) { char b[40] = "Bip01 "; int k = 6; for (const char *c = BONES[i]; *c; c++) b[k++] = *c; b[k] = 0; void *str = nullptr; snew(&str, b); const void *a[1] = {&str}; int64_t r = -1; pcall(m_find, s, a, &r); sfree(&str); id[i] = (short)r; } return s; }
	T grest(int bone) { return ask<T>(m_grest, sk, id[bone]); }
	const T &at(int bone) { return W.at(id[bone]); }
	void spin(int bone, const B &b) { int i = id[bone]; T t = W.at(i); t.b = b * t.b; W.put(i, t); }
};

// ---- the recordings: every man shows one of them, or two gaits mixed. The engine's own tree would work out all of them for each man
struct Track { int bone, n; bool turns; float *t; V *p; Q *q; };
struct Clip { D length; bool loop; int n, room; Track *tr; };
static Clip clips[256]; static int nclips;
static void learn(Obj anim, int64_t track, bool turns, int bone) { Clip &c = clips[nclips - 1]; if (c.n == c.room) { int r = c.room ? c.room * 2 : 128; Track *t = (Track *)alloc(sizeof(Track) * r, 0); if (c.n) memcpy(t, c.tr, sizeof(Track) * c.n); if (c.tr) release(c.tr, 0); c.tr = t; c.room = r; }
	int n = (int)ask<int64_t>(m_keys, anim, track); if (n < 1 || bone < 0 || bone >= MAX) return; Track &t = c.tr[c.n++]; t = {bone, n, turns, (float *)alloc(sizeof(float) * n, 0), nullptr, nullptr}; if (turns) t.q = (Q *)alloc(sizeof(Q) * n, 0); else t.p = (V *)alloc(sizeof(V) * n, 0);
	for (int64_t k = 0; k < n; k++) { const void *a[2] = {&track, &k}; D when = 0; pcall(m_when, anim, a, &when); t.t[k] = (float)when; GDExtensionBool back = 0; const void *b[3] = {&track, &when, &back}; if (turns) pcall(m_arot, anim, b, &t.q[k]); else pcall(m_apos, anim, b, &t.p[k]); } }
IN int key(const Clip &c, const Track &t, D at, int &next, D &k) { int lo = 0, hi = t.n; while (lo < hi) { int m = (lo + hi) / 2; if (t.t[m] <= at) lo = m + 1; else hi = m; } int i = lo - 1; k = 0.0; next = i; if (t.n == 1) return next = 0; // the last key at or before this moment
	if (i < 0) { if (!c.loop) return next = 0; i = t.n - 1; next = 0; D gap = c.length - t.t[i] + t.t[0]; k = gap > 1e-6 ? (c.length - t.t[i] + at) / gap : 0.0; return i; }
	if (i == t.n - 1) { if (!c.loop) return i; next = 0; D gap = c.length - t.t[i] + t.t[0]; k = gap > 1e-6 ? (at - t.t[i]) / gap : 0.0; return i; }
	next = i + 1; D gap = t.t[next] - t.t[i]; k = gap > 1e-6 ? (at - t.t[i]) / gap : 0.0; return i; }

// ---- settle
struct Settle : Mod { bool far; D low; bool first, was_far, live; int stage; D rate, last; V pos_, pos_speed, raw_pos; uint8_t finger[MAX]; Q was[MAX], before[MAX], raw[MAX]; V off[MAX + 1], vel[MAX + 1]; Q set_q[MAX]; V set_p[MAX]; uint8_t set_[MAX];
	void init() { first = true; rate = 14.0; last = 0.016; for (int i = 0; i < MAX; i++) was[i] = before[i] = raw[i] = Q1; }
	void change(D s) { if (first) return; stage = 1; rate = 3.6 / maxd(s, 0.08); }
	void pose(int a, int b, D w, D at) { if (a < 0 || a >= nclips || b < 0 || b >= nclips || !look()) return; Q q[MAX]; V p[MAX]; uint8_t hq[MAX], hp[MAX]; memset(hq, 0, n); memset(hp, 0, n); if (w <= 0.0) b = a; if (w >= 1.0) a = b;
		for (int pass = 0; pass < (a == b ? 1 : 2); pass++) { const Clip &c = clips[pass ? b : a]; D t = c.loop && c.length > 0 && at > c.length ? fmod(at, c.length) : clampd(at, 0.0, c.length); for (int i = 0; i < c.n; i++) { const Track &r = c.tr[i]; int o = r.bone, j; D k; if (o >= n) continue; int e = key(c, r, t, j, k);
			if (r.turns) { Q v = j == e || k <= 0.0 ? r.q[e] : slerp(r.q[e], r.q[j], k); q[o] = pass && hq[o] ? slerp(q[o], v, w) : v; hq[o] = 1; } else { V v = j == e ? r.p[e] : lerpv(r.p[e], r.p[j], k); p[o] = pass && hp[o] ? lerpv(p[o], v, w) : v; hp[o] = 1; } } }
		for (int i = 0; i < n; i++) { if (hq[i] && !((set_[i] & 1) && !memcmp(&q[i], &set_q[i], sizeof(Q)))) { set_q[i] = q[i]; set_[i] |= 1; tell(m_srot, sk, i, q[i]); } if (hp[i] && !((set_[i] & 2) && p[i] == set_p[i])) { set_p[i] = p[i]; set_[i] |= 2; tell(m_spos, sk, i, p[i]); } } }
	static V vec(Q q) { if (q.w < 0) q = neg(q); V v = {q.x, q.y, q.z}; float l = len(v); return v * (l < 1e-5 ? 2.0 : 2.0 * atan2(l, q.w) / l); }
	static Q rot(V v) { float a = len(v); return a < 1e-6 ? Q1 : turn(v / a, a); }
	void back() { // a back bends all the way up
		int a = id[Spine]; Q r = rotq(ask<T>(m_rest, sk, a).b); W.need(a); Q q = inv(r) * W.rot[a]; D w = angle(q); if (w > PI) { q = neg(q); w = angle(q); } if (w < 0.5) return;
		int leg[2] = {id[LThigh], id[RThigh]}; T was_[2] = {W.at(leg[0]), W.at(leg[1])}; D k = (0.5 + (w - 0.5) * 0.3) / w; Q part = slerp(Q1, q, (1.0 - k) * 0.5); int b = id[Spine1], c = id[Spine2]; W.need(b); W.need(c); Q q1 = W.rot[b];
		W.put_rot(a, r * slerp(Q1, q, k)); W.put_rot(b, part * q1); W.put_rot(c, inv(q1) * part * q1 * W.rot[c]);
		T g = inv(W.at(a)); for (int i = 0; i < 2; i++) { T t = g * was_[i]; W.put_pos(leg[i], t.o); W.put_rot(leg[i], quat(orth(t.b))); } }
	void lower(D how) { V up = flip(orth(ask<T>(m_world, sk).b)) * UP; for (int s = 0; s < 2; s++) { int i = id[LUpper + s]; T t = W.at(i); V d = norm(at(LFore + s).o - t.o); D h = asin(clampd(dot(d, up), -1.0, 1.0)); if (h < 0.0) continue;
		V ax = cross(d, up); if (len(ax) < 0.05) ax = cross(col(at(Spine2).b, 1), up); t.b = ba(norm(ax), -(h - 0.15 * tanh(h / 0.15)) * how) * t.b; B p = orth(W.at(par[i]).b); W.put_rot(i, quat(flip(p) * orth(t.b))); } }
	void run(D dt) { if (dt <= 0.0 || !look()) return; W.begin(sk, n, par); back(); if (low > 0.0) lower(low); W.need(0); V root = W.pos[0];
		if (first) { first = false; for (int i = 0; i < n; i++) { W.need(i); was[i] = before[i] = raw[i] = W.rot[i]; void *str = nullptr; const int64_t bi = i; const void *a[1] = {&bi}; snew(&str, ""); pcall(m_name, sk, a, &str); char t[48]; int64_t l = stext(&str, t, 47); sfree(&str); if (l > 47) l = 47; finger[i] = 0; for (int k = 0; k + 6 <= l; k++) if (!memcmp(t + k, "Finger", 6)) finger[i] = 1; } pos_ = root; raw_pos = root; was_far = far; W.end(); return; }
		if (was_far != far) { was_far = far; if (!far) for (int i = 0; i < n; i++) if (finger[i]) { W.need(i); was[i] = before[i] = raw[i] = W.rot[i]; off[i] = vel[i] = O3; } }
		if (!live && stage == 0) { for (int i = 0; i < n; i++) if (!far || !finger[i]) { before[i] = was[i]; was[i] = W.have[i] ? W.rot[i] : ask<Q>(m_grot, sk, i); } last = dt; raw_pos = root; pos_speed = (root - pos_) / dt; pos_ = root; W.end(); return; }
		D most = 0.0, fall = exp(-rate * dt);
		for (int i = 0; i < n; i++) { if (far && finger[i]) continue; W.need(i); Q q = W.rot[i], w = was[i];
			if (stage == 1) off[i] = vec(rot(vec(w * inv(before[i])) * (mind(dt, 0.034) / maxd(last, 0.008))) * w * inv(q)); // a long picture does not throw his joints on by all of its length
			else { if (stage == 2) vel[i] = limit(vec(w * inv(before[i])) / last - vec(q * inv(raw[i])) / dt, 12.0); V o = off[i], v = vel[i], k = v + o * rate; o = (o + k * dt) * fall; v = (v - k * (rate * dt)) * fall; off[i] = o; vel[i] = v; }
			if (stage) raw[i] = q;
			V f = off[i]; q = rot(f) * q; W.put_rot(i, q); most = maxd(most, len(f) + len(vel[i]) * 0.05); before[i] = w; was[i] = q; }
		last = dt; V &on = off[MAX], &vn = vel[MAX];
		if (stage == 1) on = pos_ + pos_speed * mind(dt, 0.05) - root; else { if (stage == 2) vn = pos_speed - (root - raw_pos) / dt; V k = vn + on * rate; on = (on + k * dt) * fall; vn = (vn - k * (rate * dt)) * fall; }
		raw_pos = root; root += on; W.put_pos(0, root); pos_speed = (root - pos_) / dt; pos_ = root;
		if (stage == 1) { stage = 2; live = true; } else if (stage == 2) stage = 0; else if (most < 0.002) { live = false; for (int i = 0; i <= MAX; i++) off[i] = vel[i] = O3; }
		W.end(); }
};

// ---- gaze
struct Gaze : Mod { D yaw, down, lean, stoop, eyes, pitch, eyes_, by; V ahead, side; bool far;
	void init() { ahead = {0, 0, 1}; side = {1, 0, 0}; }
	void run(D dt) { eyes_ = toward(eyes_, eyes, dt * 4.0); bool rest = absd(yaw) < 0.01 && absd(lean) < 0.004 && absd(down) < 0.01 && stoop < 0.01; if ((eyes_ <= 0.0 && rest && far) || !look()) return; W.begin(sk, n, par);
		if (eyes_ > 0.0) { V f = norm(at(Head).b * (inv(grest(Head).b) * ahead)), up = norm(inv(ask<T>(m_world, sk).b) * UP); by = lerpd(by, clampd(pitch - asin(clampd(dot(f, up), -1.0, 1.0)), -0.9, 0.9), 1.0 - exp(-14.0 * dt)); V ax = cross(f, up);
			if (len(ax) >= 0.2) { ax = norm(ax); spin(Spine2, ba(ax, by * 0.12 * eyes_)); spin(Neck, ba(ax, by * 0.36 * eyes_)); spin(Head, ba(ax, by * 0.52 * eyes_)); } }
		if (!rest) { static const int BO[5] = {Spine, Spine1, Spine2, Neck, Head}; static const D Y[5] = {0.0, 0.0, 0.22, 0.3, 0.4}, L[5] = {0.16, 0.16, 0.16, 0.15, 0.2};
			for (int k = far ? 3 : 0; k < 5; k++) spin(BO[k], ba(UP, yaw * Y[k]) * ba(side, down * Y[k] + stoop * (Y[k] < 0.25 ? 0.1 : -0.07)) * ba(ahead, lean * L[k])); }
		if (!far) hold(); W.end(); }
	void hold() { B chest = at(Spine2).b * inv(grest(Spine2).b), head = at(Head).b * inv(grest(Head).b); V u = norm(inv(chest) * (head * UP)); D x = dot(u, side), z = dot(u, ahead), l = __builtin_sqrt(x * x + z * z); if (l < 0.1) return; // a neck bends so far and no further
		D a = x / l / 0.24, b = z / l / (z > 0.0 ? 0.72 : 0.62), d = atan2(l, (D)u.y) - 1.0 / __builtin_sqrt(a * a + b * b); if (d <= 0.0) return; V ax = norm(chest * cross(u, UP)); spin(Neck, ba(ax, d * 0.5)); spin(Head, ba(ax, d * 0.5)); }
};

// ---- swing
struct Swing : Mod { D over, force, strain, falls, carry, tap, round, free, quick; int64_t foot, tap_foot; V side, ahead; D mean[4]; bool known;
	void init() { over = 9.0; foot = 1; falls = 1.0; side = {1, 0, 0}; ahead = {0, 0, 1}; tap = 9.0; tap_foot = 1; }
	static D hump(D x, D a, D b, D c, D d) { return smooth(a, b, x) * (1.0 - smooth(c, d, x)); }
	void tilt(int bone, D a) { if (absd(a) >= 0.001) spin(bone, ba(side, a)); }
	void set(int bone, const B &o, const B &b) { W.put_rot(id[bone], rotq(flip(orth(o)) * orth(b))); }
	void work(D dt) { static const int L[12] = {Pelvis, Neck, LUpper, RUpper, LThigh, RThigh, LFore, RFore, Spine1, Spine2, Head, Spine}; T g[12]; for (int i = 0; i < 12; i++) g[i] = at(L[i]);
		V up = norm(cross(ahead, side)), neck = g[1].o - g[0].o; if (dot(up, neck) < 0.0) up = -up; V s = g[2].o - g[3].o, h = g[4].o - g[5].o;
		D now[4] = {wrapd(atan2(dot(s, ahead), dot(s, side)) - atan2(dot(h, ahead), dot(h, side)), -PI, PI), atan2(dot(neck, ahead), dot(neck, up)), 0, 0}; for (int i = 0; i < 2; i++) { V e = g[6 + i].o - g[2 + i].o; now[2 + i] = atan2(dot(e, ahead), -dot(e, up)); }
		if (!known) { known = true; mean[0] = 0.0; for (int i = 1; i < 4; i++) mean[i] = now[i]; } for (int i = 0; i < 4; i++) mean[i] += wrapd(now[i] - mean[i], -PI, PI) * (1.0 - exp(-dt / 0.7));
		D tw = clampd(wrapd(now[0] - mean[0], -PI, PI) * lerpd(0.9, 1.2, quick), -0.3, 0.3) * free, nod = (clampd((now[1] - mean[1]) * (1.1 - 0.7 * carry), -0.09, 0.09) - 0.085 * quick) * free;
		V about_ = up * (dot(cross(side, ahead), up) > 0.0 ? 1.0 : -1.0); B half = ba(about_, tw / 2.0) * ba(side, nod / 2.0), full = half * half; B arm[2] = {W.at(par[id[LUpper]]).b, W.at(par[id[RUpper]]).b}, low = W.at(par[id[Spine1]]).b;
		set(Spine1, low, half * g[8].b); set(Spine2, half * g[8].b, full * g[9].b); set(Head, full * g[1].b, ba(about_, -tw) * ba(side, -nod * 0.8) * full * g[10].b);
		for (int i = 0; i < 2; i++) set(LUpper + i, full * arm[i], ba(side, -(clampd(wrapd(now[2 + i] - mean[2 + i], -PI, PI) * lerpd(0.25, 0.65, quick), -0.4, 0.4) + (i == 1 ? 0.12 : 0.0) * (0.5 + 0.5 * quick)) * free) * full * g[2 + i].b); }
	void run(D dt) { bool kick = !(force < 0.01 || over > 0.6 || over < -0.5), odd = strain > 0.05 && over > -0.4 && over < 0.95; if (free <= 0.01) known = false; if (!(free > 0.01 || carry > 0.01 || round > 0.01 || kick || odd) || !look()) return; W.begin(sk, n, par);
		if (free > 0.01) work(dt);
		if (carry > 0.01) { D push = hump(tap, -0.14, -0.02, 0.02, 0.16) * carry; tilt(Spine, 0.035 * carry + 0.03 * push); tilt(Spine1, 0.03 * push); tilt(Spine2, 0.03 * push); tilt(Head, -0.03 * carry); for (int i = 0; i < 2; i++) spin(LUpper + i, ba(ahead, (0.2 + (i == tap_foot ? 0.12 : 0.2) * push) * carry * (i == 0 ? 1.0 : -1.0))); int f = (int)tap_foot; tilt(LThigh + f, -0.1 * push); tilt(LFoot + f, 0.45 * push); }
		if (round > 0.01) { tilt(Spine, 0.07 * round); tilt(Spine1, 0.07 * round); tilt(Head, -0.05 * round); for (int i = 0; i < 2; i++) { D s = i == 0 ? 1.0 : -1.0; spin(LUpper + i, ba(ahead, 0.5 * round * s)); spin(LFore + i, ba(ahead, 0.25 * round * s)); } }
		if (odd) { D w = hump(over, -0.3, 0.02, 0.2, 0.9) * strain, after = hump(over, 0.1, 0.32, 0.4, 0.9) * strain, away = foot == 1 ? 1.0 : -1.0; for (int b = Spine; b <= Spine2; b++) spin(b, ba(ahead, -away * 0.13 * w) * ba(side, -0.11 * w + 0.17 * after)); tilt(Head, 0.2 * w - 0.3 * after);
			for (int i = 0; i < 2; i++) { D s = i == 0 ? 1.0 : -1.0; spin(LUpper + i, ba(ahead, (i != foot ? 0.75 : 0.5) * w * s)); spin(LFore + i, ba(ahead, 0.35 * w * s)); } }
		if (kick) { int f = (int)foot; D chest = hump(over, -0.3, -0.05, 0.12, 0.5) * 0.12 * force; for (int b = Spine; b <= Spine2; b++) tilt(b, chest); tilt(Head, hump(over, -0.02, 0.06, 0.12, 0.45) * 0.3 * force - chest);
			D back = hump(over, -0.32, -0.17, -0.15, -0.04) * force, through = hump(over, 0.02, 0.14, 0.17, 0.44) * force; tilt(LThigh + f, 0.16 * back - 0.42 * through);
			V hip = at(LThigh + f).o, knee = at(LCalf + f).o, ankle = at(LFoot + f).o; D bent = angle_to(knee - hip, ankle - knee); tilt(LCalf + f, 0.3 * back - maxd(bent - 0.2, 0.0) * 0.8 * through); tilt(LFoot + f, 0.5 * hump(over, -0.16, -0.04, 0.1, 0.36) * force); }
		W.end(); }
};

// ---- plant
struct Plant : Mod { V toes[2]; bool down[2]; Obj ball, any; D back[2], round[2]; V raw[2], hold[2], off[2]; bool fresh; V ahead; int64_t kick; V kick_off; D kick_in; bool quick, strike, swing; V expect; bool trap_on; D slow; int64_t trap_foot; V trap_at; bool sole; int64_t sole_foot; D sole_in; bool over; V follow; D follow_for; int64_t follow_foot;
	V line[2]; D high, top[2], lift[2]; V aside; bool brace; bool hard; V lead; D on_, alert, wide; bool standing; D crouch, deep, game, own, beat; V trap_in; D trap, sink, soft; V bp, stood; bool steps[2]; T w2, s2; Var out[2]; // out: `toes` and `down` as the scripts see them
	void init() { fresh = true; ahead = {0, 0, 1}; kick = -1; kick_in = 9.0; trap_foot = 1; sole_foot = 1; follow_foot = -1; own = fmod((D)instance_id(me) * 0.618, 1.0) * 2.0 * PI; }
	D clear(V p, V f, bool held) { V b = bp; D h = p.y + 0.02 - b.y; if (absd(h) > 0.24) return 0.0; D soon = 1.0 - smooth(0.1, 0.24, absd(h)), need = (0.09 + sq(maxd(0.0121 - h * h, 0.0))) * soon; V d = {b.x - p.x, 0, b.z - p.z}; D on = dot(d, f), sd = absd(cross(d, f).y);
		return sd >= need || on < (held ? -0.2 : -0.1) ? 0.0 : clampd(sq(need * need - sd * sd) - on, 0.0, 0.3) * (held && on > -0.02 ? 1.0 : smooth(-0.12, 0.0, on)); }
	static D ease(D want, D full, D was) { D fr = full * 0.965, give = full * 0.034; return want > fr ? maxd(fr + give * (1.0 - exp(-(want - fr) / give)), mind(want, was)) : want; }
	void bend(int s, V shift, V turned = O3) { T hip = at(LThigh + s), knee = at(LCalf + s), ankle = at(LFoot + s), toe = at(LToe + s); V a = hip.o, b = knee.o, c = ankle.o; D l1 = dist(a, b), l2 = dist(b, c); V t = c + shift, d = t - a; D l = ease(len(d), l1 + l2, dist(a, c)); d = norm(d); t = a + d * l;
		V front = orth(hip.b) * (flip(orth(rest[s])) * ahead) + turned, was = norm(c - a), side = (b - a) - was * dot(b - a, was); side += front * (4.0 - mind(dot(side, front), 0.0)); side -= d * dot(side, d); if (len2(side) < 1e-8) return;
		side = norm(side); D x = (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); V b2 = a + d * x + side * sq(maxd(l1 * l1 - x * x, 0.0)); hip.b = bq(arc(norm(b - a), norm(b2 - a))) * hip.b; knee.b = bq(arc(norm(c - b), norm(t - b2))) * knee.b; knee.o = b2; toe.o += t - c; ankle.o = t;
		W.put(id[LThigh + s], hip); W.put(id[LCalf + s], knee); W.put(id[LFoot + s], ankle); W.put(id[LToe + s], toe); }
	B rest[2]; bool measured;
	void hips(V d) { W.need(0); W.put_pos(0, W.pos[0] + d); }
	void balance(D w, D wi) { int tf = (int)trap_foot; V a = w2 * at(LToe + tf).o, b = w2 * at(LToe + 1 - tf).o, d = (b - a) * 0.5; d.y = 0; d = limit(d, 0.09) * w * 0.8; D soft = smooth(0.0, 1.0, wi);
		d.y = (float)(-lerpd((0.055 + 0.04 * game) * soft, 0.07 + lerpd(0.045, 0.1, slow) * game, w) + 0.007 * sin(beat * 7.5) * soft * (1.0 - w)); D ov = sin(beat * 2.1 + own + 0.9 * sin(beat * 0.63 + own)) * game * soft * (1.0 - w); V u = norm(orth(s2.b) * UP);
		if (game > 0.0) { V r = orth(w2.b) * cross(ahead, u); r.y = 0; d += r * (0.045) * ov; } hips(s2.b * d); V across = norm(cross(ahead, u));
		for (int i = 0; i < 2; i++) { D s = i == 0 ? 1.0 : -1.0; spin(LUpper + i, ba(across, 0.22 * maxd(w, soft) + 0.1 * ov * s) * ba(ahead, maxd((i == trap_foot ? 0.24 : 0.16) * w, (0.13 + 0.07 * game) * soft) * s)); spin(LFore + i, ba(across, maxd((i == trap_foot ? 0.62 : 0.5) * w, (0.42 + 0.25 * game) * soft) + 0.12 * ov)); } }
	void ready_low(D w) { hips(s2.b * v3(0, -0.12 * w + 0.008 * sin(beat * 6.5) * w, 0)); V across = norm(cross(ahead, norm(orth(s2.b) * UP))); for (int i = 0; i < 2; i++) { D s = i == 0 ? 1.0 : -1.0; spin(LUpper + i, ba(across, 0.3 * w) * ba(ahead, 0.2 * w * s)); spin(LFore + i, ba(across, 0.45 * w)); } }
	void foot_round(int i, const B &r) { T a = at(LFoot + i), t = at(LToe + i); t = {r * t.b, a.o + r * (t.o - a.o)}; a.b = r * a.b; W.put(id[LFoot + i], a); W.put(id[LToe + i], t); toes[i] = w2 * t.o; down[i] = false; }
	void open_(int i, D w, V from) { V f = orth(w2.b) * ahead; f.y = 0; f = norm(f); D tu = (i == 1 ? -1.15 : 1.15) * w; V d = spun(f, UP, tu), ankle = w2 * at(LFoot + i).o, goal = trap_at - d * 0.075; goal.y = 0.135f; V ou = cross(f, UP) * (i == 1 ? 1.0 : -1.0); B so = orth(s2.b);
		bend(i, s2.b * ((goal - ankle) * w + from), so * ou * 0.8 * w); foot_round(i, ba(norm(so * UP), tu)); }
	void tread(int i, D w, V from) { V ankle = w2 * at(LFoot + i).o, f = orth(w2.b) * ahead; f.y = 0; f = spun(norm(f), UP, i == 1 ? -0.2 : 0.2); V goal = bp + v3(0, 0.215, 0) - f * 0.085; bend(i, s2.b * ((goal - ankle) * w + from * (1.0 - w)));
		V a = at(LFoot + i).o, t = at(LToe + i).o, now = norm(w2.b * (t - a)), flat = norm(f - v3(0, 0.42, 0)); Q r = slerp(Q1, arc(now, flat), w); B rb = {{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}}}; if (angle(r) > 0.001) rb = bq(turn(norm(orth(s2.b) * axis(r)), angle(r))); foot_round(i, rb); off[i] = O3; }
	// what an ankle can do (see _ankle in scripts/plant.gd)
	B foot0[2]; V shin0[2], toe0[2];
	static D give(D v, D most) { D fr = most * 0.72, more = most - fr; return absd(v) <= fr ? v : (v < 0.0 ? -1.0 : 1.0) * (fr + more * (1.0 - exp(-(absd(v) - fr) / more))); }
	void ankle(int i) { const B &b0 = foot0[i]; V s = shin0[i], x = norm(cross(b0 * toe0[i], s)), y = cross(s, x);
		if (soft > 0.0) { T a = at(LFoot + i), t = at(LToe + i); V d = norm(w2.b * (t.o - a.o)), f = orth(w2.b) * ahead; f.y = 0; f = norm(f);
			if (absd(d.y) < 0.95) { V e = {d.x, 0, d.z}; e = norm(e); D off_ = angle_to(f, e); if (cross(f, e).y < 0) off_ = -off_; e = spun(f, UP, give(off_, 0.5)); D high = mind(PI / 2.0 - acos(clampd(d.y, -1.0, 1.0)), -0.60 - 0.45 * smooth(0.03, 0.14, (w2 * t.o).y)); Q q = arc(d, norm(e * cos(high) + UP * sin(high)));
				if (angle(q) > 0.01) { B r = ba(norm(flip(orth(w2.b)) * axis(q)), angle(q) * soft); V to = a.o + r * (t.o - a.o), shift = t.o - to; a.b = r * a.b; t = {r * t.b, to}; W.put(id[LFoot + i], a); W.put(id[LToe + i], t); bend(i, shift); } } }
		for (int k = 0; k < 2; k++) { T calf = at(LCalf + i), a = at(LFoot + i), t = at(LToe + i); B c = orth(calf.b), fo = orth(a.b); Q q = rotq(flip(c) * fo * flip(b0)); if (q.w < 0) q = {-q.x, -q.y, -q.z, -q.w}; D an = angle(q); if (an < 0.2) return;
			V v = axis(q) * an; D up = -dot(v, x), sd = dot(v, y), tu = dot(v, s), up2 = give(up, up > 0.0 ? 0.50 : 0.95), sd2 = give(sd, 0.46), tu2 = give(tu, lerpd(0.62, 0.24, soft)), sh = (tu - tu2) * (1.0 - soft);
			if (absd(sh) > 0.01) { calf.b = ba(norm(c * s), sh) * calf.b; W.put(id[LCalf + i], calf); W.put(id[LFoot + i], a); W.put(id[LToe + i], t); c = orth(calf.b); }
			if (absd(up - up2) + absd(sd - sd2) + absd(tu - tu2 - sh) < 0.01) return;
			V w = x * -up2 + y * sd2 + s * tu2; D wl = len(w); B want = wl > 0.001 ? c * ba(norm(w), wl) * b0 : c * b0, d = want * flip(fo); V to = a.o + d * (t.o - a.o), shift = t.o - to; a.b = d * a.b; t = {d * t.b, to}; W.put(id[LFoot + i], a); W.put(id[LToe + i], t); bend(i, shift); }
		toes[i] = w2 * at(LToe + i).o; }
	// the whole shoe goes round the ball (see _beside in scripts/plant.gd)
	V push[2];
	void beside(int i, D dt) { V need = O3;
		if (any && !(i == kick && kick_in < 0.1 && kick_in > -0.05) && !(i == sole_foot && (sole || on_ > 0.0))) { V bp = ask<V>(m_place, any); V a = w2 * at(LFoot + i).o, b = w2 * at(LToe + i).o, d = b - a; d.y = 0; d = norm(d); V h = {a.x - d.x * 0.02f, (float)maxd(a.y - 0.06, 0.03), a.z - d.z * 0.02f}, e = b + d * 0.05 + v3(0, 0.01, 0);
			V l = e - h, p = h + l * clampd(dot(bp - h, l) / maxd(len2(l), 0.0001), 0.0, 1.0), o = p - bp; D y = o.y; o.y = 0; D far = len(o), room = sq(maxd(0.0225 - y * y, 0.0)) - far;
			if (room > 0.0) need = (far > 0.02 ? o * (1.0 / far) : cross(d, UP) * (i == 1 ? 1.0 : -1.0)) * mind(room, 0.16); V q = p - bp; D off_ = len(q); if (soft > 0.5 && off_ < 0.15 && q.y > 0.02) need = q * ((0.15 - off_) / off_); }
		push[i] = lerpv(push[i], need, 1.0 - exp(-(len(need) > len(push[i]) ? 180.0 : 16.0) * dt)); if (len(push[i]) > 0.002) { bend(i, s2.b * push[i]); toes[i] += push[i]; } }
	void run(D dt) { if (dt <= 0.0 || !look()) return; W.begin(sk, n, par); if (!measured) { measured = true; for (int i = 0; i < 2; i++) { rest[i] = grest(LThigh + i).b; T cr = grest(LCalf + i), fr = grest(LFoot + i), tr = grest(LToe + i), fl = inv(cr) * fr, tl = inv(fr) * tr; foot0[i] = orth(fl.b); shin0[i] = norm(fl.o); toe0[i] = norm(tl.o); } } w2 = ask<T>(m_world, sk); s2 = inv(w2); if (ball) bp = ask<V>(m_place, ball);
		if (trap_on) trap_in = s2 * trap_at; else trap_at = w2 * trap_in;
		trap = toward(trap, trap_on ? 1.0 : 0.0, dt * (trap_on ? 3.4 : 2.8)); D open = smooth(0.0, 1.0, trap); wide = toward(wide, alert, dt * 2.2); if (open > 0.0 || wide > 0.0) { beat += dt; balance(open, wide); }
		deep = toward(deep, crouch, dt * (crouch > deep ? 3.2 : 5.5)); if (deep > 0.0) { beat += dt; ready_low(smooth(0.0, 1.0, deep)); }
		on_ = sole && ball ? mind(on_ + (1.0 - on_) * dt / maxd(sole_in + dt, dt), 1.0) : toward(on_, 0.0, dt * 6.0); D press = smooth(0.0, 1.0, on_);
		if (!brace && aside != O3) { int o = 1 - (int)sole_foot; off[o] += aside * round[o]; hold[o] += aside * round[o]; round[o] = 0.0; aside = O3; }
		D low = sink * (1.0 - maxd(open, press)); if (low != 0.0) hips(s2.b * v3(0, -low, 0));
		if (trap_on && trap < 0.15) slow = standing ? 1.0 : 0.0;
		follow_for -= dt; bool hits = kick_in < 0.2 && kick_in > -0.04;
		D goes = fresh ? 0.0 : mind(sqf((w2.o.x - stood.x) * (w2.o.x - stood.x) + (w2.o.z - stood.z) * (w2.o.z - stood.z)) / dt, 9.0), lim = mind(goes * 1.0 + 0.3, 5.5); stood = w2.o; // how fast he goes: while two movements are mixed his boot drifts along with him, and has to take hold all the same
		for (int i = 0; i < 2; i++) { V toe = w2 * at(LToe + i).o, far = i != sole_foot ? limit(lead, 0.36) : O3; far.y = (float)(far.y + low); toe += far; V v = fresh ? O3 : (toe - raw[i]) / dt; raw[i] = toe;
			D flat = sqf(v.x * v.x + v.z * v.z); bool gone = goes > 0.5; D low_ = mind(toe.y, (w2 * at(LFoot + i).o).y + low - (gone ? 0.105 : 0.0)); bool lone = gone && !down[1 - i] && !brace && !(i == kick && kick_in < 0.35), eases = lone && v.y < 0.15;
			bool on = low_ < (down[i] ? 0.055 : gone ? 0.038 : 0.03) && flat < (brace && down[i] ? 9.0 : down[i] ? maxd(hard ? 5.5 : 3.2, lone ? lim + 0.5 : 0.0) : maxd(hard ? 4.0 : 2.0, eases ? lim : 0.0)) && v.y < (down[i] ? 1.5 : 0.7);
			if (steps[i]) { if (len(off[i]) < 0.03 || low_ > 0.055 || brace) steps[i] = false; else on = false; }
			if (i == kick && hits) on = false;
			if (on && !down[i]) hold[i] = toe + off[i];
			if (on) { V o = hold[i] - toe; o.y = 0; if (len(o) > (brace ? 0.42 : hard ? 0.30 : 0.2)) { on = false; steps[i] = !brace; } else off[i] = brace ? lerpv(off[i], o, 1.0 - exp(-45.0 * dt)) : o; }
			if (!on) { if (i == kick && hits) { V tb = lerpv(off[i], kick_off + limit(expect - toe, strike ? 0.15 : 0.34), clampd(dt / maxd(kick_in, dt), 0.0, 1.0)); if (strike) off[i] = tb; else { V d = tb - off[i]; float l = len(d); D st = (quick ? 5.0 : 2.5) * dt; off[i] = l <= st || l < 0.00001f ? tb : off[i] + d / l * st; } }
				else off[i] *= exp(-(follow_for > 0.0 && i == follow_foot && ball ? 6.0 : steps[i] || brace ? 13.0 : lerpd(2.0, 13.0, smooth(0.03, 0.07, low_))) * dt); } // as long as his toes are on the ground nothing pulls them back
			else off[i].y = 0;
			D most = ((hard ? 0.06 : 0.05) - mind(low_, 0.0)) * smooth(0.5, 2.0, goes); if (any) { V bp_ = ask<V>(m_place, any); D ex = toe.x - bp_.x, ez = toe.z - bp_.z; most *= smooth(0.2, 0.45, sqf(ex * ex + ez * ez)); } // a boot busy with the ball is left alone
			lift[i] = lerpd(lift[i], brace && !on && i != sole_foot ? clampd((flat - 1.5) / 5.0, 0.0, 1.0) * 0.08 : steps[i] ? mind(len(off[i]) * 0.45, 0.07) : on || (i == kick && kick_in < 0.2 && kick_in > -0.3) || (i == sole_foot && (brace || sole || over || press > 0.0)) ? 0.0 : clampd(0.065 - low_, 0.0, most) * smooth(0.3, 0.8, flat), 1.0 - exp(-(steps[i] ? 40.0 : on || i == kick || i == sole_foot ? 22.0 : hard ? 50.0 : 35.0) * dt)); toe.y = (float)(toe.y + lift[i]); // pulled too far it is lifted to its new place, not dragged
			down[i] = on; V o = off[i]; o.y = (float)maxd(0.006 - toe.y, o.y);
			V f = orth(w2.b) * ahead, ln = follow_for > 0.0 && i == follow_foot ? follow : f; if (line[i] == O3 || back[i] < 0.005) line[i] = ln;
			line[i] = lerpv(line[i], ln, 1.0 - exp(-30.0 * dt)); if (len(line[i]) > 0.1) line[i] = norm(line[i]);
			D ho = ball && !brace && !(over && i == sole_foot) && !(strike && i == kick && swing) ? clear(toe + o, line[i], back[i] > 0.01) : 0.0; back[i] = mind(lerpd(back[i], ho, 1.0 - exp(-(ho > back[i] ? 70.0 : 22.0) * dt)), back[i] + 5.0 * dt); o -= line[i] * back[i];
			toe -= far; o += far; toe.y = (float)(toe.y - lift[i]); o.y = (float)(o.y + lift[i]);
			if (press > 0.0 && ball) strike = true;
			if (i == sole_foot) { V e = toe + o; D near = ball && over ? sqf((e.x - bp.x) * (e.x - bp.x) + (e.z - bp.z) * (e.z - bp.z)) : 9.0; high = lerpd(high, maxd(0.265 - e.y, 0.0) * (1.0 - smooth(0.12, 0.3, near)), 1.0 - exp(-30.0 * dt)); o.y = (float)(o.y + high); }
			if (ball && !(i == sole_foot && (over || sole)) && (i != kick || kick_in > 0.2)) { V e = toe + o - bp; D fo = sqf(e.x * e.x + e.z * e.z); top[i] = lerpd(top[i], e.y > 0.05 ? maxd(sq(maxd(0.0289 - fo * fo, 0.0)) - e.y, 0.0) : 0.0, 1.0 - exp(-60.0 * dt)); o.y = (float)(o.y + top[i] * (i == sole_foot ? 1.0 - press : 1.0)); }
			D away = 0.0; V ou = cross(f, UP) * (i == 1 ? 1.0 : -1.0);
			if (brace && i != sole_foot) { if (aside == O3) aside = ou; ou = aside; away = round[i]; if (ball && !on) { V d = toe + o - bp; away = maxd(0.2 - dot(d, ou), 0.0) * (1.0 - smooth(0.2, 0.6, absd(dot(d, cross(ou, UP))))); } }
			if (ball && strike && i != kick && !brace) { V d = toe + o - bp; away = maxd(0.21 - dot(d, ou), 0.0) * (1.0 - smooth(0.14, 0.55, absd(dot(d, f)))); }
			round[i] = lerpd(round[i], away, 1.0 - exp(-28.0 * dt)); o += ou * round[i];
			if (wide > 0.0) { D w = clampd(wide * 2.0 - (trap_foot == 0 ? 1 - i : i), 0.0, 1.0); o += ou * 0.075 * smooth(0.0, 1.0, w); if (!about(wide, alert)) o.y = (float)(o.y + 0.12 * w * (1.0 - w)); }
			if (deep > 0.0) o += ou * 0.07 * smooth(0.0, 1.0, deep);
			if (open > 0.0 && game > 0.0 && i != trap_foot) { o += (ou * 0.19 - f * 0.05) * open * game * slow; if (trap_on) o.y = (float)(o.y + 0.16 * open * (1.0 - open) * slow); }
			if (i == sole_foot && press > 0.0 && ball) { tread(i, press, o); ankle(i); continue; }
			if (i == trap_foot && open > 0.0) { open_(i, open, o * (1.0 - open)); ankle(i); continue; }
			toes[i] = toe + o; if (len2(o) >= 0.000004) bend(i, s2.b * o); ankle(i); beside(i, dt); }
		fresh = false; W.end(); show(); }
	void show() { for (int i = 0; i < 2; i++) { of_v(aindex((char *)&out[0] + 8, i), &toes[i]); GDExtensionBool b = down[i]; of_b(aindex((char *)&out[1] + 8, i), &b); } } // plain values: nothing to free first
};

// ---- arms
struct Arms : Mod { bool on, measured; V ahead; T chest_in, waist_in; V mid, across, up_, was[2][2];
	void init() { on = true; ahead = {0, 0, 1}; }
	V clear(V p, D thick, const T &c, const T &ci, const T &w, D side) { V q = ci * p - mid; T fr = c; if (dot(q, up_) < -12.0) { fr = between(c, w, smooth(-12.0, -24.0, dot(q, up_))); q = inv(fr) * p - mid; } D u = dot(q, up_), x = dot(q, across) * side, f = dot(q, ahead) - 3.5, reach = 1.0 - smooth(9.0, 19.0, u); if (reach <= 0.0) return p;
		D wi = 17.2 + thick, de = (f > 0.0 ? 11.3 : 12.3) + thick; { D m = maxd(absd(x) / wi, absd(f) / de); if (m > 1.2) return p; } // (g is never less than either part: spares the powers)
		D g = pow(pow(absd(x) / wi, 2.3) + pow(absd(f) / de, 2.3), 1.0 / 2.3); if (g > 1.2) return p; D push = (absd(1.0 - g) > 0.2 ? maxd(1.0 - g, 0.0) : 0.04 * log(1.0 + exp((1.0 - g) / 0.04)) * (1.0 - smooth(0.1, 0.2, g - 1.0))) * reach;
		float wx = (float)(x + 4.0), wy = (float)(f + 5.0), l = sqf(wx * wx + wy * wy); if (l > 0.5) { wx /= l; wy /= l; } else { wx = 0; wy = 1; } D fa = lerpd(de, wi, absd(wx)); return p + orth(fr.b) * ((across * wx * side + ahead * wy) * push * fa); }
	V round(V from, V bone, const D (*pt)[2], int k, const T &c, const T &ci, const T &w, D side) { V d = bone; D l = len(bone); for (int i = 0; i < k; i++) { V p = from + d * pt[i][0], o = clear(p, pt[i][1], c, ci, w, side); if (o != p) d = norm(o - from) * l; } return d; }
	V ease(int i, int part, V bone, V cl, const B &view, D dt) { Q q = cl != bone ? arc(norm(bone), norm(cl)) : Q1; D t = angle(q); V need = t > 0.0005 ? inv(view) * (axis(q) * t) : O3, wa = was[i][part], now = lerpv(wa, need, 1.0 - exp(-(len(need) > len(wa) ? 45.0 : 9.0) * dt)); was[i][part] = now; D l = len(now); return l > 0.0005 ? spun(bone, norm(view * now), l) : bone; }
	void run(D dt) { static const D UPP[3][2] = {{1.0, 4.4}, {0.8, 4.8}, {0.6, 5.2}}, FOR[4][2] = {{0.3, 4.2}, {0.6, 3.4}, {1.0, 3.2}, {1.35, 2.6}}; if (!on || !look()) return; W.begin(sk, n, par);
		if (!measured) { measured = true; chest_in = inv(grest(Spine2)); waist_in = inv(grest(Spine1)); across = norm(grest(LUpper).o - grest(RUpper).o); up_ = norm(cross(across, ahead)); if (dot(up_, grest(Neck).o - grest(Spine).o) < 0.0) up_ = -up_; mid = grest(Spine2).o; }
		T c = at(Spine2) * chest_in, ci = inv(c), w = at(Spine1) * waist_in;
		for (int i = 0; i < 2; i++) { D side = i == 0 ? 1.0 : -1.0; T up = at(LUpper + i), fo = at(LFore + i), ha = at(LHand + i); V a = up.o, b = fo.o, h = ha.o, arm = b - a, low = h - b; B view = orth(c.b); V arm2 = ease(i, 0, arm, round(a, arm, UPP, 3, c, ci, w, side), view, dt), b2 = a + arm2;
			D front = smooth(-8.0, 4.0, dot(ci * b - mid, ahead)); V low2 = arm2 != arm ? norm(h + (b2 - b) * (1.0 - front) - b2) * len(low) : low; low2 = ease(i, 1, low, round(b2, low2, FOR, 4, c, ci, w, side), view, dt);
			if (arm2 == arm && low2 == low) continue;
			up.b = bq(arc(norm(arm), norm(arm2))) * up.b; B q = bq(arc(norm(low), norm(low2))); fo.b = q * fo.b; fo.o = b2; ha.b = q * ha.b; ha.o = b2 + low2; W.put(id[LUpper + i], up); W.put(id[LFore + i], fo); W.put(id[LHand + i], ha); }
		W.end(); }
};

// ---- solid
static const D THIGH[6] = {11.0, 12.2, 10.0, 10.2, 9.4, 6.6}, CALF[6] = {6.6, 7.4, 7.2, 6.0, 5.2, 4.6}, FOOT[6] = {5.0, 5.0, 5.0, 5.0, 4.6, 4.4}, UPPER[6] = {7.6, 8.4, 8.0, 7.2, 6.2, 5.2}, FORE[6] = {5.2, 5.8, 4.6, 3.8, 3.6, 3.4}, PALM[6] = {3.4, 3.6, 3.8, 3.8, 3.4, 3.0};
static const int NR = 14; static const D RINGS[NR][4] = {{-6.0, 18.0, 14.5, 12.8}, {0.0, 17.9, 15.5, 12.4}, {8.0, 16.9, 14.9, 10.9}, {20.0, 16.0, 14.7, 9.7}, {30.0, 16.4, 14.4, 9.7}, {40.0, 17.6, 14.3, 11.4}, {48.0, 19.7, 13.9, 12.1}, {54.0, 21.0, 10.6, 11.2}, {60.0, 18.0, 7.2, 9.7}, {64.0, 9.5, 8.5, 8.4}, {70.0, 7.5, 13.2, 6.8}, {77.0, 9.5, 14.8, 9.0}, {84.0, 9.2, 12.6, 9.9}, {92.0, 6.0, 8.0, 7.0}};
static const int RINGB[NR] = {Pelvis, Pelvis, Pelvis, Spine, Spine1, Spine1, Spine2, Spine2, Spine2, Neck, Head, Head, Head, Head};
struct Seg { V a, b; const D *r; bool arm; };
struct Solid : Mod { bool on, measured; V ahead, f_, x_, u_, was[2], bent[2]; V rest_at[NR]; B rest_view[NR]; V c[NR]; B view[NR];
	void init() { on = true; ahead = {0, 0, 1}; }
	V out(V p, D thick, const Seg *near, int nn, V mine, V front) { D most = 0.0, t = thick + 3.6; V push = O3;
		for (int k = 0; k < nn; k++) { const Seg &q = near[k]; V ab = q.b - q.a; D z = clampd(dot(p - q.a, ab) / len2(ab), 0.0, 1.0); V d = p - (q.a + ab * z); int i = z > 0.0 ? (int)(z * 5.0) : 0; if (i > 4) i = 4; D r = lerpd(q.r[i], q.r[i + 1], z * 5.0 - i) + t; if (len(d) >= r) continue;
			V o = q.arm ? front : mine; o -= ab * (dot(o, ab) / len2(ab)); V way = norm(d + norm(o) * r * 0.75); D x = dot(d, way), l = sq(maxd(x * x + r * r - len2(d), 0.0)) - x, w = l * l * l; most += w; push += way * l * w; }
		D best = 1e9, part = 0.0; int a = 0; for (int i = 0; i < NR - 1; i++) { V ab = c[i + 1] - c[i]; D k = dot(p - c[i], ab) / len2(ab); if ((k < 0.0 && i == 0) || (k > 1.0 && i == NR - 2)) continue; k = clampd(k, 0.0, 1.0); D l = len2(p - (c[i] + ab * k)); if (l < best) { best = l; a = i; part = k; } }
		if (best > 900.0) return push / maxd(most, 1e-6);
		const B &v = view[a]; V d = p - lerpv(c[a], c[a + 1], part), ax = v * x_, af = v * f_; const D *m = RINGS[a], *n2 = RINGS[a + 1]; D f = dot(d, af); int j = f > 0.0 ? 2 : 3; float sx = (float)(lerpd(m[1], n2[1], part) + t), sy = (float)(lerpd(m[j], n2[j], part) + t), ex = (float)dot(d, ax) / sx, ey = (float)f / sy, e2 = ex * ex + ey * ey; if (e2 >= 1.0) return push / maxd(most, 1e-6);
		D hi = smooth(3.0, 6.0, a + part), side = dot(mine, ax); float wx = ex + (float)(0.4 * (side > 0 ? 1.0 : side < 0 ? -1.0 : 0.0) * (1.0 - hi)), wy = ey + (float)(0.4 * hi), l = sqf(wx * wx + wy * wy); if (l > 0) { wx /= l; wy /= l; } D x = ex * wx + ey * wy; float k = (float)(sq(maxd(x * x + 1.0 - e2, 0.0)) - x); wx = wx * k * sx; wy = wy * k * sy;
		D w2 = wx * wx + wy * wy, w = w2 * sq(w2); return (push + (ax * wx + af * wy) * w) / maxd(most + w, 1e-6); }
	V round(V a, V t, V p, D l1, D l2) { V d = t - a; D l = clampd(len(d), absd(l1 - l2) + 0.5, l1 + l2 - 0.05); d = norm(d); V s = p - a; s = norm(s - d * dot(s, d)); D x = (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); return a + d * x + s * sq(maxd(l1 * l1 - x * x, 0.0)); }
	V elbow(V a, V b, V h, V t, D l1, D l2) { V wa = norm(h - a), d = t - a; D l = clampd(len(d), absd(l1 - l2) + 0.5, l1 + l2 - 0.05); d = norm(d); V s = (b - a) - wa * dot(b - a, wa) - view[6] * f_ * 0.6 * mind(dist(h, t) * 0.2, 1.0); s -= d * dot(s, d); s = norm(s); D x = (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); return a + d * x + s * sq(maxd(l1 * l1 - x * x, 0.0)); }
	V reach(V a, V h, D full, D wa) { V d = h - a; D l = len(d), less = maxd(wa - l, 0.0), fr = clampd((full - wa) * 0.4, 0.0, 6.0); return a + d / l * mind(l + less * 6.0 / (less + 6.0) * (1.0 - fr / 6.0), maxd(full * 0.99, wa)); }
	void arm(int i, const Seg *legs, D dt) { static const D AL[3][2] = {{0.35, 4.4}, {0.7, 3.5}, {1.0, 3.0}}, TH[5] = {2.2, 1.4, 1.4, 1.4, 1.4}; static const int TI[5] = {LF2, LF02, LF12, LF22, LF42}; int o = 1 - i;
		T up = at(LUpper + i), fo = at(LFore + i), ha = at(LHand + i); V a = up.o, b = fo.o, h = ha.o; D l1 = dist(a, b), l2 = dist(b, h); V oa = at(LUpper + o).o, ob = at(LFore + o).o, oh = at(LHand + o).o, mid = lerpv(h, b, 0.25);
		Seg all[9], near[9]; for (int k = 0; k < 6; k++) all[k] = legs[k]; all[6] = {oa, ob, UPPER, true}; all[7] = {ob, oh, FORE, true}; all[8] = {oh, at(LF21 + o).o, PALM, true}; int nn = 0;
		for (int k = 0; k < 9; k++) { V s = all[k].b - all[k].a; float l = len2(s), z = l < 1e-20f ? 0.0f : dot(mid - all[k].a, s) / l; V cl = z <= 0 ? all[k].a : z >= 1 ? all[k].b : all[k].a + s * z; if (dist(cl, mid) < 38.0) near[nn++] = all[k]; }
		V tip[5]; for (int k = 0; k < 5; k++) tip[k] = at(TI[k] + i).o - h; V h2 = h, b2 = b, goal = h; const B &vw = view[6]; V front = vw * f_, mine = vw * x_ * (i == 0 ? 1.0 : -1.0);
		for (int t = 0; t < 8; t++) { D most = 0.0; V push = O3; for (auto &q : AL) { V v = out(lerpv(b2, h2, q[0]), q[1], near, nn, mine, front); v = v / maxd(q[0], 0.5); D w = len2(v) * len(v); most += w; push += v * w; } for (int k = 0; k < 5; k++) { V v = out(h2 + tip[k], TH[k], near, nn, mine, front); D w = len2(v) * len(v); most += w; push += v * w; }
			if (most < 0.01) break; goal += push / most; h2 = reach(a, goal, l1 + l2, dist(a, h)); b2 = elbow(a, b, h, h2, l1, l2); }
		B vi = inv(vw); V need = vi * (h2 - h); need *= len(need) / (len(need) + 3.0); V wa = was[i], now = lerpv(wa, need, 1.0 - exp(-(len(need) > len(wa) ? 55.0 : 10.0) * dt)); was[i] = now; h2 = h; b2 = b;
		if (len(now) >= 0.03) { h2 = a + limit(h + vw * now - a, maxd((l1 + l2) * 0.99, dist(a, h))); b2 = elbow(a, b, h, h2, l1, l2); }
		V b3 = b2; for (int t = 0; t < 5; t++) { V v = out(b3, 1.6, nullptr, 0, mine, front) + out(lerpv(a, b3, 0.6), 2.0, nullptr, 0, mine, front); if (len(v) < 0.15) break; b3 = round(a, h2, b3 + v, l1, l2); }
		V bd = vi * (b3 - b2); wa = bent[i]; bd = lerpv(wa, bd, 1.0 - exp(-(len(bd) > len(wa) ? 40.0 : 9.0) * dt)); bent[i] = bd; if (len(now) < 0.03 && len(bd) < 0.05) return; if (len(bd) >= 0.05) b2 = round(a, h2, b2 + vw * bd, l1, l2);
		up.b = bq(arc(norm(b - a), norm(b2 - a))) * up.b; fo.b = bq(arc(norm(h - b), norm(h2 - b2))) * fo.b; fo.o = b2; ha.o = h2; W.put(id[LUpper + i], up); W.put(id[LFore + i], fo); W.put(id[LHand + i], ha); }
	void run(D dt) { if (!on || !look()) return; W.begin(sk, n, par);
		if (!measured) { measured = true; f_ = norm(ahead); V hi = grest(Pelvis).o; x_ = norm(grest(LUpper).o - grest(RUpper).o); u_ = norm(cross(x_, f_)); if (dot(u_, grest(Neck).o - hi) < 0.0) u_ = -u_; for (int i = 0; i < NR; i++) { T v = inv(grest(RINGB[i])); rest_at[i] = v * (hi + u_ * RINGS[i][0]); rest_view[i] = orth(v.b); } }
		for (int i = 0; i < NR; i++) { if (i && RINGB[i] == RINGB[i - 1]) { c[i] = at(RINGB[i]) * rest_at[i]; view[i] = view[i - 1]; continue; } const T &g = at(RINGB[i]); c[i] = g * rest_at[i]; view[i] = orth(g.b) * rest_view[i]; }
		Seg legs[6]; for (int s = 0; s < 2; s++) { V h = at(LThigh + s).o, k = at(LCalf + s).o, a = at(LFoot + s).o; legs[s * 3] = {h, k, THIGH, false}; legs[s * 3 + 1] = {k, a, CALF, false}; legs[s * 3 + 2] = {a, at(LToe + s).o, FOOT, false}; }
		arm(0, legs, dt); arm(1, legs, dt); W.end(); }
};

// ---- twist
struct TwistN : Mod { bool far, odd, kept, measured, held_[2]; D was[4], held[2]; Q hand_in[2], up_in[2], half_rest[8]; V kp[8]; Q kr[8], kt[4]; struct Tip { int bone; V in; D low; } feet[8];
	static const int HALF[8][3];
	void init() {}
	D roll(int i, Q q) { D a = 2.0 * atan2(q.x, q.w); a = was[i] + wrapd(a - was[i], -PI, PI); if (absd(a) > PI * 1.15) a = wrapd(a, -PI, PI); return was[i] = a; }
	D calm(int i, D v) { held[i] = held_[i] ? toward(held[i], v, 0.3) : v; held_[i] = true; return held[i]; }
	void measure() { measured = true; T g0 = ask<T>(m_world, sk); for (int s = 0; s < 2; s++) { hand_in[s] = inv(rotq(ask<T>(m_rest, sk, id[LHand + s]).b)); up_in[s] = inv(rotq(ask<T>(m_rest, sk, id[LUpper + s]).b)); }
		for (int s = 0; s < 2; s++) { int i = id[LToe + s], up = par[i]; T r = ask<T>(m_grest, sk, i), ru = ask<T>(m_grest, sk, up); V o = g0 * r.o, a = o - g0 * ru.o; a.y = 0; V tip = o + norm(a) * 0.085; tip.y = (float)(o.y - 0.014); feet[s * 2] = {up, inv(g0 * ru) * o, 0.021}; feet[s * 2 + 1] = {i, inv(g0 * r) * tip, 0.018}; }
		for (int s = 0; s < 2; s++) { V a2 = grest(LF2 + s).o, a3 = grest(LF22 + s).o, end = a3 + norm(a3 - a2) * 0.025 / scale(g0.b).x; feet[4 + s * 2] = {id[LFore + s], inv(grest(LFore + s)) * grest(LHand + s).o, 0.034}; feet[5 + s * 2] = {id[LHand + s], inv(grest(LHand + s)) * end, 0.014}; }
		for (int k = 0; k < 8; k++) half_rest[k] = quat(orth((inv(grest(HALF[k][1])) * grest(HALF[k][2])).b)); }
	void ground() { // he stands on the grass, not in it: in every picture, however far away he is
		T g = ask<T>(m_world, sk); V hips = g * W.at(0).o; auto raise = [&](D up) { W.need(0); W.put_pos(0, W.pos[0] + inv(g.b) * v3(0, up, 0)); };
		if (hips.y < 0.45) { static const int LB[8] = {Pelvis, Spine1, Spine2, LUpper, RUpper, Head, LFore, RFore}; static const D LT[8] = {0.115, 0.115, 0.125, 0.085, 0.085, 0.07, 0.045, 0.045}; D up = 0.0; for (int k = 0; k < 8; k++) up = maxd(up, LT[k] - (g * at(LB[k]).o).y); if (up > 0.0) raise(mind(up, 0.09) * (1.0 - smooth(0.35, 0.45, hips.y))); }
		else if (hips.y > 0.6) { D dip = 0.0; for (int k = 0; k < 3; k += 2) { T f = g * W.at(feet[k].bone); dip = maxd(dip, maxd(0.084 - f.o.y, 0.034 - (f * feet[k].in).y)); } if (dip > 0.0) raise(mind(dip, 0.1)); }
		for (int k = 0; k < (hips.y < 0.75 ? 8 : 4); k++) { const Tip &f = feet[k]; T t = g * W.at(f.bone); V tip = t * f.in; if (tip.y > f.low) continue; V way = tip - t.o; D l = len(way); V flat = {way.x, 0, way.z}; if (k == 1 || k == 3) { V top = orth(t.b) * (flip(orth(ask<T>(m_grest, sk, f.bone).b)) * v3(0, l, 0)); flat.x += top.x; flat.z += top.z; } if (len(flat) < l * 0.25) continue;
			D m = mind(t.o.y - f.low, l * 0.9); V to = norm(flat) * sq(maxd(l * l - m * m, 0.0)); to.y = (float)(f.low - t.o.y); Q q = arc(norm(way), norm(to)); q = slerp(Q1, q, mind(1.0, 1.25 / maxd(angle(q), 0.001)) * (f.low != 0.021 ? 1.0 : smooth(0.085, 0.115, t.o.y))); B p = orth((g * W.at(par[f.bone])).b); W.put_rot(f.bone, rotq(flip(p) * bq(q) * orth(t.b))); }
		if (hips.y > 0.6) for (int k = 0; k < 3; k += 2) { const Tip &f = feet[k]; T t = g * W.at(f.bone); V way = t * f.in - t.o, side = orth(t.b) * (flip(orth(ask<T>(m_grest, sk, f.bone).b)) * v3(0, 0, 1)); D may = clampd((t.o.y + way.y - 0.018) / 0.09, 0.03, 1.0); if (absd(side.y) <= may) continue;
			way = norm(way); D lift = cross(way, side).y; if (absd(lift) < 0.3) continue; B q = ba(way, clampd((clampd(side.y, -may, may) - side.y) / lift, -0.7, 0.7)), p = orth((g * W.at(par[f.bone])).b); W.put_rot(f.bone, rotq(flip(p) * q * orth(t.b))); } }
	void run(D) { if (!look()) return; W.begin(sk, n, par);
		if (far) { odd = !odd; if (odd && kept) { for (int k = 0; k < 8; k++) { tell(m_spos, sk, id[HALF[k][0]], kp[k]); tell(m_srot, sk, id[HALF[k][0]], kr[k]); } for (int k = 0; k < 4; k++) { tell(m_spos, sk, id[LForeT + k], O3); tell(m_srot, sk, id[LForeT + k], kt[k]); } ground(); W.end(); return; } }
		if (!measured) measure(); V X = {1, 0, 0};
		for (int i = 0; i < 2; i++) { int h = id[LHand + i], u = id[LUpper + i]; W.need(h); W.need(u); D a = roll(i * 2, W.rot[h] * hand_in[i]); W.put_rot(id[LForeT + i], turn(X, a * 0.5)); a = roll(i * 2 + 1, up_in[i] * W.rot[u]); W.put_rot(id[LUpT + i], turn(X, calm(i, -1.15 * sin(a)))); }
		ground();
		for (int k = 0; k < 8; k++) { int b = id[HALF[k][1]], c = id[HALF[k][2]]; T t = par[c] == b ? W.local(c) : inv(W.at(b)) * W.at(c); Q r = half_rest[k], q = inv(r) * rotq(t.b); if (q.w < 0) q = neg(q); Q ro = {q.x, 0, 0, q.w}; bool rolls = sqf(dotq(ro, ro)) > 0.05; if (rolls) { ro = normq(ro); q = q * inv(ro); }
			Q e = r * slerp(Q1, q, 0.5); e = e * (rolls ? slerp(Q1, ro, 0.3) : Q1); int h = id[HALF[k][0]]; W.put_pos(h, t.o); W.put_rot(h, e); kp[k] = t.o; kr[k] = e; }
		for (int k = 0; k < 4; k++) { W.need(id[LForeT + k]); kt[k] = W.rot[id[LForeT + k]]; } kept = far; W.end(); }
};
const int TwistN::HALF[8][3] = {{LHip, Pelvis, LThigh}, {LKnee, LThigh, LCalf}, {LSh, Spine2, LUpper}, {LElb, LUpper, LFore}, {RHip, Pelvis, RThigh}, {RKnee, RThigh, RCalf}, {RSh, Spine2, RUpper}, {RElb, RUpper, RFore}};

// ---- what the scripts see of them
enum { F_, I_, B_, V_, O_, A_ };
struct Prop { const char *n; int type; size_t off; Name key; };
#define P(C, t, n) {#n, t, __builtin_offsetof(C, n), nullptr}
#define PN(C, t, s, n) {s, t, __builtin_offsetof(C, n), nullptr}
#pragma clang diagnostic ignored "-Winvalid-offsetof"
#pragma GCC diagnostic ignored "-Winvalid-offsetof"
static Prop pSettle[] = {P(Settle, B_, far), P(Settle, F_, low), {}};
static Prop pGaze[] = {P(Gaze, F_, yaw), P(Gaze, F_, down), P(Gaze, F_, lean), P(Gaze, F_, stoop), P(Gaze, F_, eyes), P(Gaze, F_, pitch), P(Gaze, V_, ahead), P(Gaze, V_, side), P(Gaze, B_, far), {}};
static Prop pSwing[] = {P(Swing, F_, over), P(Swing, F_, free), P(Swing, F_, quick), P(Swing, F_, round), P(Swing, F_, carry), P(Swing, F_, tap), P(Swing, F_, strain), P(Swing, I_, tap_foot), P(Swing, I_, foot), P(Swing, F_, force), P(Swing, F_, falls), P(Swing, V_, side), P(Swing, V_, ahead), {}};
static Prop pPlant[] = {PN(Plant, A_, "toes", out[0]), PN(Plant, A_, "down", out[1]), P(Plant, O_, ball), P(Plant, O_, any), P(Plant, I_, kick), P(Plant, V_, kick_off), P(Plant, F_, kick_in), P(Plant, B_, quick), P(Plant, B_, strike), P(Plant, B_, swing), P(Plant, V_, expect), P(Plant, B_, trap_on), P(Plant, I_, trap_foot), P(Plant, V_, trap_at), P(Plant, B_, sole), P(Plant, I_, sole_foot), P(Plant, F_, sole_in), P(Plant, B_, over), P(Plant, V_, follow), P(Plant, F_, follow_for), P(Plant, I_, follow_foot), P(Plant, B_, hard), P(Plant, B_, brace), P(Plant, V_, lead), P(Plant, F_, alert), PN(Plant, F_, "_wide", wide), P(Plant, B_, standing), P(Plant, F_, crouch), P(Plant, F_, game), P(Plant, F_, trap), P(Plant, F_, sink), P(Plant, F_, soft), P(Plant, V_, ahead), PN(Plant, F_, "_own", own), PN(Plant, F_, "_beat", beat), {}};
static Prop pArms[] = {P(Arms, B_, on), P(Arms, V_, ahead), {}};
static Prop pSolid[] = {P(Solid, B_, on), P(Solid, V_, ahead), {}};
static Prop pTwist[] = {P(TwistN, B_, far), {}};
static struct Class { const char *n; Prop *p; size_t size; Name name; } C[7] = {{"BodySettle", pSettle, sizeof(Settle)}, {"BodyGaze", pGaze, sizeof(Gaze)}, {"BodySwing", pSwing, sizeof(Swing)}, {"BodyPlant", pPlant, sizeof(Plant)}, {"BodyArms", pArms, sizeof(Arms)}, {"BodySolid", pSolid, sizeof(Solid)}, {"BodyTwist", pTwist, sizeof(TwistN)}};
static Name s_parent, s_run;

static void go(Mod *m, D dt) { switch (m->kind) { case 0: ((Settle *)m)->run(dt); break; case 1: ((Gaze *)m)->run(dt); break; case 2: ((Swing *)m)->run(dt); break; case 3: ((Plant *)m)->run(dt); break; case 4: ((Arms *)m)->run(dt); break; case 5: ((Solid *)m)->run(dt); break; case 6: ((TwistN *)m)->run(dt); break; } }
static void array2(Var *v, int type) { GDExtensionCallError e; vmake(GDEXTENSION_VARIANT_TYPE_ARRAY, v, nullptr, 0, &e); static GDExtensionPtrBuiltInMethod resize; if (!resize) { Name n = name("resize"); resize = ((GDExtensionInterfaceVariantGetPtrBuiltinMethod)get_proc("variant_get_ptr_builtin_method"))(GDEXTENSION_VARIANT_TYPE_ARRAY, &n, 848867239); } int64_t two = 2, r; const void *a[1] = {&two}; resize((char *)v + 8, a, &r, 1); }
static GDExtensionObjectPtr make(void *u, GDExtensionBool) { Class *c = (Class *)u; Obj o = construct(&s_parent); Mod *m = (Mod *)alloc(c->size, 0); memset((void *)m, 0, c->size); m->me = o; m->kind = (int)(c - C); set_instance(o, &c->name, m);
	switch (m->kind) { case 0: ((Settle *)m)->init(); break; case 1: ((Gaze *)m)->init(); break; case 2: ((Swing *)m)->init(); break; case 3: { Plant *p = (Plant *)m; p->init(); array2(&p->out[0], 0); array2(&p->out[1], 0); p->show(); break; } case 4: ((Arms *)m)->init(); break; case 5: ((Solid *)m)->init(); break; } return o; }
static void unmake(void *, GDExtensionClassInstancePtr i) { Mod *m = (Mod *)i; if (!m) return; if (m->kind == 3) { vfree(&((Plant *)m)->out[0]); vfree(&((Plant *)m)->out[1]); } release(m, 0); }
static Prop *find(Mod *m, GDExtensionConstStringNamePtr n) { Name k = *(Name const *)n; for (Prop *p = C[m->kind].p; p->n; p++) if (p->key == k) return p; return nullptr; }
static GDExtensionBool set(GDExtensionClassInstancePtr i, GDExtensionConstStringNamePtr n, GDExtensionConstVariantPtr v) { Prop *p = find((Mod *)i, n); if (!p) return 0; char *at = (char *)i + p->off; void *x = (void *)v; GDExtensionVariantType t = vtype(v);
	bool num = t == GDEXTENSION_VARIANT_TYPE_FLOAT || t == GDEXTENSION_VARIANT_TYPE_INT || t == GDEXTENSION_VARIANT_TYPE_BOOL; D d = 0; if (num) { if (t == GDEXTENSION_VARIANT_TYPE_FLOAT) to_f(&d, x); else if (t == GDEXTENSION_VARIANT_TYPE_INT) { int64_t k; to_i(&k, x); d = (D)k; } else { GDExtensionBool b; to_b(&b, x); d = b; } }
	switch (p->type) { case F_: if (num) *(D *)at = d; return num; case I_: if (num) *(int64_t *)at = (int64_t)d; return num; case B_: if (num) *(bool *)at = d != 0; return num; case V_: if (t != GDEXTENSION_VARIANT_TYPE_VECTOR3) return 0; to_v(at, x); return 1; case O_: { Obj o = nullptr; if (t == GDEXTENSION_VARIANT_TYPE_OBJECT) to_o(&o, x); *(Obj *)at = o; return 1; } } return 0; }
static GDExtensionBool get(GDExtensionClassInstancePtr i, GDExtensionConstStringNamePtr n, GDExtensionVariantPtr r) { Prop *p = find((Mod *)i, n); if (!p) return 0; char *at = (char *)i + p->off;
	switch (p->type) { case F_: of_f(r, at); break; case I_: of_i(r, at); break; case B_: { GDExtensionBool b = *(bool *)at; of_b(r, &b); break; } case V_: of_v(r, at); break; case O_: of_o(r, at); break; case A_: vcopy(r, at); break; } return 1; }
static void *virt(void *, GDExtensionConstStringNamePtr n, uint32_t) { return *(Name const *)n == s_run ? (void *)1 : nullptr; }
static void vcall(GDExtensionClassInstancePtr i, GDExtensionConstStringNamePtr, void *, const GDExtensionConstTypePtr *a, GDExtensionTypePtr) { go((Mod *)i, *(const D *)a[0]); }
// what is called by name: run(dt) on all, and on settle change(seconds), clip(length, loop) and track(recording, track, turns, bone) to learn the recordings, pose(a, b, how much of b, seconds)
static D num(GDExtensionConstVariantPtr v) { GDExtensionVariantType t = vtype(v); if (t == GDEXTENSION_VARIANT_TYPE_INT) { int64_t k; to_i(&k, (void *)v); return (D)k; } if (t == GDEXTENSION_VARIANT_TYPE_BOOL) { GDExtensionBool b; to_b(&b, (void *)v); return b; } D d = 0; if (t == GDEXTENSION_VARIANT_TYPE_FLOAT) to_f(&d, (void *)v); return d; }
static const int ARGS[6] = {1, 1, 2, 4, 4, 4};
static GDExtensionInterfaceImagePtr iread; static GDExtensionInterfaceImagePtrw iwrite;
// what the people of the crowd do, from what changes between two pictures of it back to half floats (scripts/pic.gd, tools/pack.py)
static void unfold(Obj from, Obj to, int64_t wide, int64_t high) { const uint8_t *b = iread(from); uint8_t *o = iwrite(to); int64_t half = wide * high * 4, i = 0; if (!b || !o) return;
	for (int c = 0; c < 4; c++) for (int64_t x = 0; x < wide; x++) { uint16_t was = 0; uint8_t *at = o + (x * 4 + c) * 2; for (int64_t y = 0; y < high; y++, i++, at += wide * 8) { uint16_t v = (uint16_t)(b[i] | b[half + i] << 8);
		if (c < 3) { was = (uint16_t)(was + (uint16_t)((v >> 1) ^ -(v & 1))); v = was & 0x8000 ? (uint16_t)((~was & 0x7fff) | 0x8000) : was; } at[0] = (uint8_t)v; at[1] = (uint8_t)(v >> 8); } } }
static void act(int what, void *i, const D *x, Obj o, Obj o2) { Settle *s = (Settle *)i; switch (what) { case 0: go((Mod *)i, x[0]); break; case 1: s->change(x[0]); break; case 2: if (nclips < 256) { clips[nclips] = {x[0], x[1] != 0, 0, 0, nullptr}; nclips++; } break; case 3: if (o && nclips) learn(o, (int64_t)x[1], x[2] != 0, (int)x[3]); break; case 4: s->pose((int)x[0], (int)x[1], x[2], x[3]); break; case 5: if (o && o2) unfold(o, o2, (int64_t)x[2], (int64_t)x[3]); break; } }
#define OBJ(w, k) ((w) == 3 ? (k) == 0 : (w) == 5 && (k) < 2)
static void mcall(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstVariantPtr *a, GDExtensionInt n, GDExtensionVariantPtr, GDExtensionCallError *e) { int w = (int)(int64_t)u; if (n != ARGS[w]) { e->error = n < ARGS[w] ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS; e->expected = ARGS[w]; return; } D x[4] = {0, 0, 0, 0}; Obj o[2] = {nullptr, nullptr}; for (int k = 0; k < n; k++) if (OBJ(w, k)) { if (vtype(a[k]) == GDEXTENSION_VARIANT_TYPE_OBJECT) to_o(&o[k], (void *)a[k]); } else x[k] = num(a[k]); act(w, i, x, o[0], o[1]); }
static void mptr(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstTypePtr *a, GDExtensionTypePtr) { int w = (int)(int64_t)u; D x[4] = {0, 0, 0, 0}; Obj o[2] = {nullptr, nullptr}; for (int k = 0; k < ARGS[w]; k++) if (OBJ(w, k)) o[k] = *(const Obj *)a[k]; else x[k] = *(const D *)a[k]; act(w, i, x, o[0], o[1]); }

static void begin(void *, GDExtensionInitializationLevel l) { if (l != GDEXTENSION_INITIALIZATION_SCENE) return;
#define G(v, t, s) v = (t)get_proc(s)
	G(pcall, GDExtensionInterfaceObjectMethodBindPtrcall, "object_method_bind_ptrcall"); G(alloc, GDExtensionInterfaceMemAlloc2, "mem_alloc2"); G(release, GDExtensionInterfaceMemFree2, "mem_free2"); G(construct, GDExtensionInterfaceClassdbConstructObject3, "classdb_construct_object3"); G(set_instance, GDExtensionInterfaceObjectSetInstance, "object_set_instance"); G(instance_id, GDExtensionInterfaceObjectGetInstanceId, "object_get_instance_id"); G(vtype, GDExtensionInterfaceVariantGetType, "variant_get_type"); G(vcopy, GDExtensionInterfaceVariantNewCopy, "variant_new_copy"); G(vfree, GDExtensionInterfaceVariantDestroy, "variant_destroy"); G(vmake, GDExtensionInterfaceVariantConstruct, "variant_construct"); G(aindex, GDExtensionInterfaceArrayOperatorIndex, "array_operator_index"); G(snew, GDExtensionInterfaceStringNewWithLatin1Chars, "string_new_with_latin1_chars"); G(stext, GDExtensionInterfaceStringToLatin1Chars, "string_to_latin1_chars"); G(mbind, GDExtensionInterfaceClassdbGetMethodBind, "classdb_get_method_bind");
	sfree = ((GDExtensionInterfaceVariantGetPtrDestructor)get_proc("variant_get_ptr_destructor"))(GDEXTENSION_VARIANT_TYPE_STRING);
	auto to = (GDExtensionInterfaceGetVariantToTypeConstructor)get_proc("get_variant_to_type_constructor"); auto of = (GDExtensionInterfaceGetVariantFromTypeConstructor)get_proc("get_variant_from_type_constructor");
	to_f = to(GDEXTENSION_VARIANT_TYPE_FLOAT); to_i = to(GDEXTENSION_VARIANT_TYPE_INT); to_b = to(GDEXTENSION_VARIANT_TYPE_BOOL); to_v = to(GDEXTENSION_VARIANT_TYPE_VECTOR3); to_o = to(GDEXTENSION_VARIANT_TYPE_OBJECT); of_f = of(GDEXTENSION_VARIANT_TYPE_FLOAT); of_i = of(GDEXTENSION_VARIANT_TYPE_INT); of_b = of(GDEXTENSION_VARIANT_TYPE_BOOL); of_v = of(GDEXTENSION_VARIANT_TYPE_VECTOR3); of_o = of(GDEXTENSION_VARIANT_TYPE_OBJECT);
	G(iread, GDExtensionInterfaceImagePtr, "image_ptr"); G(iwrite, GDExtensionInterfaceImagePtrw, "image_ptrw");
	auto M = [](const char *c, const char *m, int64_t h) { Name a = name(c), b = name(m); return mbind(&a, &b, h); }; const char *S = "Skeleton3D";
	m_find = M(S, "find_bone", 1321353865); m_count = M(S, "get_bone_count", 3905245786); m_parent = M(S, "get_bone_parent", 923996154); m_rest = M(S, "get_bone_rest", 1965739696); m_grest = M(S, "get_bone_global_rest", 1965739696); m_gpos = M(S, "get_bone_pose_position", 711720468); m_grot = M(S, "get_bone_pose_rotation", 476865136); m_gscl = M(S, "get_bone_pose_scale", 711720468); m_spos = M(S, "set_bone_pose_position", 1530502735); m_srot = M(S, "set_bone_pose_rotation", 2823819782); m_sscl = M(S, "set_bone_pose_scale", 1530502735); m_name = M(S, "get_bone_name", 844755477); m_skel = M("SkeletonModifier3D", "get_skeleton", 1488626673); m_world = M("Node3D", "get_global_transform", 3229777777); m_place = M("Node3D", "get_position", 3360562783);
	m_keys = M("Animation", "track_get_key_count", 923996154); m_when = M("Animation", "track_get_key_time", 3085491603); m_apos = M("Animation", "position_track_interpolate", 3530011197); m_arot = M("Animation", "rotation_track_interpolate", 2915876792);
	s_parent = name("SkeletonModifier3D"); s_run = name("_process_modification_with_delta");
	auto reg = (GDExtensionInterfaceClassdbRegisterExtensionClass6)get_proc("classdb_register_extension_class6"); auto regm = (GDExtensionInterfaceClassdbRegisterExtensionClassMethod)get_proc("classdb_register_extension_class_method");
	static Name none = name(""), arg = name("x"); static void *hint = nullptr; snew(&hint, "");
	for (int k = 0; k < 7; k++) { C[k].name = name(C[k].n); for (Prop *p = C[k].p; p->n; p++) p->key = name(p->n); GDExtensionClassCreationInfo6 f; memset(&f, 0, sizeof f); f.is_exposed = 1; f.set_func = set; f.get_func = get; f.create_instance_func = make; f.free_instance_func = unmake; f.get_virtual_call_data_func = virt; f.call_virtual_with_data_func = vcall; f.class_userdata = &C[k]; reg(lib, &C[k].name, &s_parent, &f);
		for (int j = 0; j < (k == 0 ? 6 : 1); j++) { GDExtensionPropertyInfo a[4]; GDExtensionClassMethodArgumentMetadata md[4]; memset(a, 0, sizeof a); for (int z = 0; z < 4; z++) { a[z].type = OBJ(j, z) ? GDEXTENSION_VARIANT_TYPE_OBJECT : GDEXTENSION_VARIANT_TYPE_FLOAT; a[z].name = &arg; a[z].class_name = &none; a[z].hint_string = &hint; a[z].usage = 6; md[z] = OBJ(j, z) ? GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE : GDEXTENSION_METHOD_ARGUMENT_METADATA_REAL_IS_DOUBLE; }
			static Name names[6]; if (!names[j]) names[j] = name(j == 0 ? "run" : j == 1 ? "change" : j == 2 ? "clip" : j == 3 ? "track" : j == 4 ? "pose" : "unfold"); GDExtensionClassMethodInfo i; memset(&i, 0, sizeof i); i.name = &names[j]; i.method_userdata = (void *)(int64_t)j; i.call_func = mcall; i.ptrcall_func = mptr; i.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL; i.argument_count = ARGS[j]; i.arguments_info = a; i.arguments_metadata = md; regm(lib, &C[k].name, &i); } } }
static void end(void *, GDExtensionInitializationLevel l) { if (l != GDEXTENSION_INITIALIZATION_SCENE) return; for (int i = 0; i < nclips; i++) { for (int k = 0; k < clips[i].n; k++) { Track &t = clips[i].tr[k]; release(t.t, 0); if (t.p) release(t.p, 0); if (t.q) release(t.q, 0); } if (clips[i].tr) release(clips[i].tr, 0); } nclips = 0; auto un = (GDExtensionInterfaceClassdbUnregisterExtensionClass)get_proc("classdb_unregister_extension_class"); for (int k = 0; k < 7; k++) un(lib, &C[k].name); }
extern "C" __attribute__((visibility("default"))) GDExtensionBool bola_body_init(GDExtensionInterfaceGetProcAddress g, GDExtensionClassLibraryPtr l, GDExtensionInitialization *r) { get_proc = g; lib = l; sname = (GDExtensionInterfaceStringNameNewWithLatin1Chars)g("string_name_new_with_latin1_chars"); r->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE; r->userdata = nullptr; r->initialize = begin; r->deinitialize = end; return 1; }
