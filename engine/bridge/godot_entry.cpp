// Bola27: makes the match engine a class in Godot, `MatchCore`, through Godot's plain C interface.
#include <cstdint>
#include <cstring>
#include "gdextension_interface.h"
#include "match_api.h"

static GDExtensionClassLibraryPtr lib;
static GDExtensionInterfaceStringNameNewWithLatin1Chars name_new;
static GDExtensionInterfaceStringNewWithLatin1Chars string_new;
static GDExtensionInterfaceClassdbConstructObject2 construct;
static GDExtensionInterfaceObjectSetInstance set_instance;
static GDExtensionInterfacePackedFloat32ArrayOperatorIndex floats_at;
static GDExtensionInterfacePackedByteArrayOperatorIndex bytes_at;
static GDExtensionTypeFromVariantConstructorFunc to_float, to_int, to_bool, to_floats, to_bytes;
static GDExtensionVariantFromTypeConstructorFunc from_floats, from_string;
static GDExtensionPtrConstructor new_floats;
static GDExtensionPtrDestructor free_floats, free_bytes, free_string;
static GDExtensionPtrBuiltInMethod floats_resize, bytes_size, floats_size;

struct Name { void* p = nullptr; Name(const char* s) { name_new(&p, s, false); } operator GDExtensionConstStringNamePtr() const { return &p; } GDExtensionStringNamePtr raw() { return &p; } };
struct Pack { uint64_t d[2] = {0, 0}; };

enum Call { DATA, BODY, TEAM, START, INPUT, RUN, READ, MOVE, STOP, KICK, TOSS, SHAPE, SWAP, PIECE, ONLY };
static double F(GDExtensionConstVariantPtr v) { double d = 0; to_float(&d, const_cast<void*>(v)); return d; }
static int64_t I(GDExtensionConstVariantPtr v) { int64_t d = 0; to_int(&d, const_cast<void*>(v)); return d; }
static int64_t Size(GDExtensionPtrBuiltInMethod m, Pack& a) { int64_t n = 0; m(&a, nullptr, &n, 0); return n; }

static void call(void* what, GDExtensionClassInstancePtr, const GDExtensionConstVariantPtr* a, GDExtensionInt n, GDExtensionVariantPtr ret, GDExtensionCallError* e) {
  static const int needs[] = {1, 1, 2, 5, 3, 1, 0, 1, 0, 2, 1, 2, 3, 5, 1};
  int id = int(intptr_t(what));
  if (n != needs[id]) { e->error = n < needs[id] ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS; e->expected = needs[id]; return; }
  e->error = GDEXTENSION_CALL_OK;
  switch (id) {
    case DATA: { Pack p; to_bytes(&p, const_cast<void*>(a[0])); int64_t s = Size(bytes_size, p); if (s) match_data(bytes_at(&p, 0), size_t(s)); free_bytes(&p); break; }
    case BODY: { Pack p; to_floats(&p, const_cast<void*>(a[0])); if (Size(floats_size, p) >= M_BONES * 3) match_body(floats_at(&p, 0)); free_floats(&p); break; }
    case TEAM: { Pack p; to_floats(&p, const_cast<void*>(a[1])); if (Size(floats_size, p) >= 11 * 25) match_team(int(I(a[0])) & 1, floats_at(&p, 0)); free_floats(&p); break; }
    case START: { uint8_t human = 0; to_bool(&human, const_cast<void*>(a[4])); match_start(unsigned(I(a[0])), float(F(a[1])), float(F(a[2])), float(F(a[3])), human); break; }
    case INPUT: match_input(float(F(a[0])), float(F(a[1])), unsigned(I(a[2]))); break;
    case RUN: match_run(float(F(a[0]))); break;
    case READ: { Pack p; new_floats(&p, nullptr); int64_t s = M_STATE, r = 0; const void* args[] = {&s}; floats_resize(&p, args, &r, 1); match_read(floats_at(&p, 0)); from_floats(ret, &p); free_floats(&p); break; }
    case MOVE: { void* s = nullptr; string_new(&s, match_move(int(I(a[0])))); from_string(ret, &s); free_string(&s); break; }
    case TOSS: { Pack p; to_floats(&p, const_cast<void*>(a[0])); if (Size(floats_size, p) >= 6) match_toss(floats_at(&p, 0)); free_floats(&p); break; }
    case STOP: match_stop(); break;
    case SHAPE: { Pack p; to_floats(&p, const_cast<void*>(a[1])); if (Size(floats_size, p) >= 33) match_shape(int(I(a[0])) & 1, floats_at(&p, 0)); free_floats(&p); break; }
    case SWAP: { Pack p; to_floats(&p, const_cast<void*>(a[2])); int64_t k = I(a[1]); if (Size(floats_size, p) >= 23 && k >= 0 && k < 11) match_swap(int(I(a[0])) & 1, int(k), floats_at(&p, 0)); free_floats(&p); break; }
    case PIECE: match_piece(int(I(a[0])), int(I(a[1])) & 1, float(F(a[2])), float(F(a[3])), float(F(a[4]))); break;
    case ONLY: match_only(int(I(a[0]))); break;
    case KICK: match_kick(unsigned(I(a[0])), float(F(a[1]))); break;
  }
}

static GDExtensionObjectPtr create(void*, GDExtensionBool) { static char self; Name parent("Object"), cls("MatchCore"); GDExtensionObjectPtr o = construct(parent); set_instance(o, cls, &self); return o; }
static void destroy(void*, GDExtensionClassInstancePtr) {}

static GDExtensionInterfaceClassdbUnregisterExtensionClass unreg;
static void finish(void*, GDExtensionInitializationLevel level) {
  if (level == GDEXTENSION_INITIALIZATION_SCENE) { Name cls("MatchCore"); unreg(lib, cls); }
}
static GDExtensionInterfaceClassdbRegisterExtensionClass4 reg;
static GDExtensionInterfaceClassdbRegisterExtensionClassMethod reg_method;
static void start(void*, GDExtensionInitializationLevel level) {
  if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
  Name cls("MatchCore"), parent("Object");
  GDExtensionClassCreationInfo4 c; memset(&c, 0, sizeof(c)); c.is_exposed = true; c.create_instance_func = create; c.free_instance_func = destroy;
  reg(lib, cls, parent, &c);
  static const char* names[] = {"data", "body", "team", "start", "input", "run", "read", "move", "stop", "kick", "toss", "shape", "swap", "piece", "only"};
  for (int i = 0; i < int(sizeof(names) / sizeof(names[0])); i++) {
    Name n(names[i]); GDExtensionClassMethodInfo m; memset(&m, 0, sizeof(m)); m.name = n.raw(); m.method_userdata = (void*)intptr_t(i); m.call_func = call;
    m.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL | GDEXTENSION_METHOD_FLAG_VARARG; m.has_return_value = i == READ || i == MOVE;
    Name none(""); void* hint = nullptr; string_new(&hint, "");
    GDExtensionPropertyInfo r = {i == READ ? GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY : GDEXTENSION_VARIANT_TYPE_STRING, none.raw(), none.raw(), 0, &hint, 6};
    m.return_value_info = &r; reg_method(lib, cls, &m);
  }
}

extern "C" __attribute__((visibility("default"))) GDExtensionBool bola27_match_init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr l, GDExtensionInitialization* out) {
  lib = l;
#define GET(var, type, fn) var = (type)get(fn)
  GET(name_new, GDExtensionInterfaceStringNameNewWithLatin1Chars, "string_name_new_with_latin1_chars");
  GET(string_new, GDExtensionInterfaceStringNewWithLatin1Chars, "string_new_with_latin1_chars");
  GET(construct, GDExtensionInterfaceClassdbConstructObject2, "classdb_construct_object2");
  GET(set_instance, GDExtensionInterfaceObjectSetInstance, "object_set_instance");
  GET(floats_at, GDExtensionInterfacePackedFloat32ArrayOperatorIndex, "packed_float32_array_operator_index");
  GET(bytes_at, GDExtensionInterfacePackedByteArrayOperatorIndex, "packed_byte_array_operator_index");
  GET(reg, GDExtensionInterfaceClassdbRegisterExtensionClass4, "classdb_register_extension_class4");
  GET(unreg, GDExtensionInterfaceClassdbUnregisterExtensionClass, "classdb_unregister_extension_class");
  GET(reg_method, GDExtensionInterfaceClassdbRegisterExtensionClassMethod, "classdb_register_extension_class_method");
  auto to = (GDExtensionInterfaceGetVariantToTypeConstructor)get("get_variant_to_type_constructor"); auto from = (GDExtensionInterfaceGetVariantFromTypeConstructor)get("get_variant_from_type_constructor");
  to_float = to(GDEXTENSION_VARIANT_TYPE_FLOAT); to_int = to(GDEXTENSION_VARIANT_TYPE_INT); to_bool = to(GDEXTENSION_VARIANT_TYPE_BOOL); to_floats = to(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY); to_bytes = to(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
  from_floats = from(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY); from_string = from(GDEXTENSION_VARIANT_TYPE_STRING);
  new_floats = ((GDExtensionInterfaceVariantGetPtrConstructor)get("variant_get_ptr_constructor"))(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY, 0);
  auto kill = (GDExtensionInterfaceVariantGetPtrDestructor)get("variant_get_ptr_destructor"); free_floats = kill(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY); free_bytes = kill(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY); free_string = kill(GDEXTENSION_VARIANT_TYPE_STRING);
  auto method = (GDExtensionInterfaceVariantGetPtrBuiltinMethod)get("variant_get_ptr_builtin_method"); Name resize("resize"), size("size");
  floats_resize = method(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY, resize, 848867239); floats_size = method(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY, size, 3173160232); bytes_size = method(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, size, 3173160232);
  out->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE; out->initialize = start; out->deinitialize = finish;
  return name_new && string_new && construct && set_instance && floats_at && bytes_at && reg && reg_method && floats_resize && floats_size && bytes_size;
}
