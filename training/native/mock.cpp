// native/mock.cpp : stands in for the engine, so that the very library made for the phone can be run on an emulated phone processor. mock <library> <file of poses>: prints what the seven corrections make of them.
#include "gdextension_interface.h"
#include <dlfcn.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <map>
#include <string>
#include <vector>
struct V { float x, y, z; }; struct Q { float x, y, z, w; }; struct T { V r[3], o; }; struct Var { uint64_t type, d[2]; };
static int n; static std::vector<std::string> names; static std::vector<int> par; static std::vector<T> rest, grest; static std::vector<V> pos, scl; static std::vector<Q> rot; static T world; static V ball = {0.3f, 0.11f, 0.4f};
static const char *intern(const char *s) { static std::map<std::string, char *> m; auto &p = m[s]; if (!p) p = strdup(s); return p; }
static void sname(void *d, const char *s, GDExtensionBool) { *(const char **)d = intern(s); }
static void snew(void *d, const char *s) { *(char **)d = strdup(s); } static void sfree(void *d) { free(*(char **)d); }
static GDExtensionInt stext(const void *s, char *o, GDExtensionInt m) { const char *p = *(char *const *)s; int l = strlen(p); memcpy(o, p, l < m ? l : m); return l; }
static void *mbind(const void *, const void *m, GDExtensionInt) { return *(void *const *)m; }
static void pcall(void *b, void *o, const void *const *a, void *r) { std::string m = (const char *)b; int i = a && a[0] ? (int)*(const int64_t *)a[0] : 0;
	if (m == "find_bone") { int64_t k = -1; for (int j = 0; j < n; j++) if (names[j] == *(char *const *)a[0]) k = j; *(int64_t *)r = k; } else if (m == "get_bone_count") *(int64_t *)r = n; else if (m == "get_bone_parent") *(int64_t *)r = par[i]; else if (m == "get_bone_rest") *(T *)r = rest[i]; else if (m == "get_bone_global_rest") *(T *)r = grest[i];
	else if (m == "get_bone_pose_position") *(V *)r = pos[i]; else if (m == "get_bone_pose_rotation") *(Q *)r = rot[i]; else if (m == "get_bone_pose_scale") *(V *)r = scl[i]; else if (m == "set_bone_pose_position") pos[i] = *(const V *)a[1]; else if (m == "set_bone_pose_rotation") rot[i] = *(const Q *)a[1]; else if (m == "set_bone_pose_scale") scl[i] = *(const V *)a[1];
	else if (m == "get_bone_name") { free(*(char **)r); *(char **)r = strdup(names[i].c_str()); } else if (m == "get_skeleton") *(void **)r = (void *)&world; else if (m == "get_global_transform") *(T *)r = world; else if (m == "get_position") *(V *)r = ball; else { printf("unknown call %s\n", m.c_str()); exit(1); } }
static std::map<std::string, GDExtensionClassCreationInfo6> cls; static void *made;
static void reg(void *, const void *c, const void *, const GDExtensionClassCreationInfo6 *i) { cls[*(char *const *)c] = *i; } static void regm(void *, const void *, const GDExtensionClassMethodInfo *) {}
static void setinst(void *, const void *, void *i) { made = i; }
static GDExtensionVariantType vtype(const void *v) { return (GDExtensionVariantType)((const Var *)v)->type; }
template <int K, int Z> static void of(void *v, void *p) { Var *x = (Var *)v; x->type = K; memcpy(x->d, p, Z); } template <int Z> static void to(void *p, void *v) { memcpy(p, ((Var *)v)->d, Z); }
static GDExtensionVariantFromTypeConstructorFunc getof(GDExtensionVariantType t) { return t == GDEXTENSION_VARIANT_TYPE_BOOL ? of<1, 1> : t == GDEXTENSION_VARIANT_TYPE_INT ? of<2, 8> : t == GDEXTENSION_VARIANT_TYPE_FLOAT ? of<3, 8> : t == GDEXTENSION_VARIANT_TYPE_VECTOR3 ? of<9, 12> : of<24, 8>; }
static GDExtensionTypeFromVariantConstructorFunc getto(GDExtensionVariantType t) { return t == GDEXTENSION_VARIANT_TYPE_BOOL ? to<1> : t == GDEXTENSION_VARIANT_TYPE_VECTOR3 ? to<12> : to<8>; }
static void resize(void *b, const void *const *, void *, int) { *(Var **)b = (Var *)calloc(2, sizeof(Var)); } static GDExtensionPtrBuiltInMethod getbuiltin(GDExtensionVariantType, const void *, GDExtensionInt) { return resize; } static GDExtensionPtrDestructor getdes(GDExtensionVariantType) { return sfree; }
static void *aindex(void *s, GDExtensionInt i) { return *(Var **)s + i; } static void vmake(GDExtensionVariantType, void *r, const void *const *, int32_t, GDExtensionCallError *) { memset(r, 0, sizeof(Var)); }
static void *alloc2(size_t z, GDExtensionBool) { return malloc(z); } static void free2(void *p, GDExtensionBool) { free(p); } static void *construct(const void *) { return malloc(8); } static uint64_t iid(const void *) { return 27346863609ull; } static void nothing() {}
static GDExtensionInterfaceFunctionPtr get(const char *s) { std::string m = s;
#define F(k, f) if (m == k) return (GDExtensionInterfaceFunctionPtr)f
	F("string_name_new_with_latin1_chars", sname); F("string_new_with_latin1_chars", snew); F("string_to_latin1_chars", stext); F("classdb_get_method_bind", mbind); F("object_method_bind_ptrcall", pcall); F("classdb_register_extension_class6", reg); F("classdb_register_extension_class_method", regm); F("object_set_instance", setinst); F("variant_get_type", vtype); F("get_variant_from_type_constructor", getof); F("get_variant_to_type_constructor", getto); F("variant_get_ptr_builtin_method", getbuiltin); F("variant_get_ptr_destructor", getdes); F("array_operator_index", aindex); F("variant_construct", vmake); F("mem_alloc2", alloc2); F("mem_free2", free2); F("classdb_construct_object3", construct); F("object_get_instance_id", iid); return (GDExtensionInterfaceFunctionPtr)nothing; }
int main(int, char **a) { void *h = dlopen(a[1], RTLD_NOW); if (!h) { puts(dlerror()); return 1; } auto init = (GDExtensionInitializationFunction)dlsym(h, "bola_body_init"); GDExtensionInitialization in; if (!init(get, nullptr, &in)) return 1; in.initialize(nullptr, GDEXTENSION_INITIALIZATION_SCENE); printf("%d classes\n", (int)cls.size());
	FILE *f = fopen(a[2], "rb"); auto rd = [&](void *p, size_t z) { return fread(p, 1, z, f) == z; }; int32_t c; rd(&c, 4); n = c; for (int i = 0; i < n; i++) { char b[33] = {0}; rd(b, 32); names.push_back(b); int32_t p; rd(&p, 4); par.push_back(p); T t; rd(&t, 48); rest.push_back(t); rd(&t, 48); grest.push_back(t); } pos.resize(n); rot.resize(n); scl.resize(n);
	const char *K[7] = {"BodySettle", "BodyGaze", "BodySwing", "BodyPlant", "BodyArms", "BodySolid", "BodyTwist"}; void *m[7]; for (int k = 0; k < 7; k++) { cls[K[k]].create_instance_func(cls[K[k]].class_userdata, 1); m[k] = made; }
	auto set = [&](int k, const char *p, double v) { Var x = {3, {0, 0}}; memcpy(x.d, &v, 8); const char *s = intern(p); if (!cls[K[k]].set_func(m[k], &s, &x)) printf("cannot set %s\n", p); };
	int frame = 0; double sum = 0; while (rd(&world, 48)) { for (int i = 0; i < n; i++) { rd(&pos[i], 12); rd(&rot[i], 16); rd(&scl[i], 12); } double u = frame / 60.0; set(1, "yaw", 0.5 * sin(u)); set(1, "lean", 0.2 * cos(u)); set(1, "down", 0.3); set(1, "eyes", frame % 200 > 150); set(2, "free", 1); set(2, "quick", 0.5); set(2, "carry", 0.5 + 0.5 * sin(u)); set(2, "round", frame % 90 > 60); set(2, "over", fmod(u, 2.0) - 0.5); set(2, "force", 0.8); set(2, "strain", 0.5);
		set(3, "alert", frame % 240 > 120); set(3, "game", 1); set(3, "crouch", frame % 300 > 250); set(3, "sink", 0.03); set(3, "trap_on", frame % 180 > 150); set(3, "brace", frame % 130 > 110); set(3, "kick", frame % 100 > 80 ? 1 : -1); set(3, "kick_in", 0.1); set(3, "sole", frame % 170 > 140); { static int o; Var x = {24, {0, 0}}; void *p = &o; memcpy(x.d, &p, 8); const char *s = intern("ball"); cls[K[3]].set_func(m[3], &s, &x); }
		ball = {world.o.x + 0.2f, 0.11f, world.o.z + 0.3f}; double dt = 1.0 / 60.0; const void *arg[1] = {&dt}; const char *run = intern("_process_modification_with_delta"); for (int k = 0; k < 7; k++) { void *d = cls[K[k]].get_virtual_call_data_func(nullptr, &run, 0); cls[K[k]].call_virtual_with_data_func(m[k], &run, d, arg, nullptr); }
		for (int i = 0; i < n; i++) sum += fabs(pos[i].x) + fabs(pos[i].y) + fabs(rot[i].x) + fabs(rot[i].w) * 2; if (++frame % 40 == 0) { printf("%d %.3f", frame, sum); for (int i = 0; i < n; i += 9) printf(" %.4f %.4f", rot[i].x, pos[i].y); puts(""); } }
	for (int k = 0; k < 7; k++) cls[K[k]].free_instance_func(cls[K[k]].class_userdata, m[k]); in.deinitialize(nullptr, GDEXTENSION_INITIALIZATION_SCENE); puts("done"); }
