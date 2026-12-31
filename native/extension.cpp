// Godot 4.7 C interface. No engine objects or pointers survive a solver call.
#include "gdextension_interface.h"
#include "drivetrain.hpp"
#include "traffic.hpp"

namespace {
GDExtensionInterfaceGetProcAddress resolve;
GDExtensionClassLibraryPtr library;
GDExtensionInterfaceVariantGetType type_of;
GDExtensionInterfaceVariantGetIndexed read_index;
GDExtensionInterfaceVariantDestroy destroy;
GDExtensionInterfaceVariantDuplicate duplicate;
GDExtensionVariantGetInternalPtrFunc array_ptr;
GDExtensionInterfacePackedFloat64ArrayOperatorIndex write_index;
GDExtensionInterfacePackedFloat32ArrayOperatorIndexConst read_line;
GDExtensionVariantGetInternalPtrFunc line_ptr;
GDExtensionInterfaceStringNameNewWithLatin1Chars name_init;
GDExtensionPtrDestructor name_destroy;
constexpr auto packed = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY;
constexpr auto scene = GDEXTENSION_INITIALIZATION_SCENE;

template<class T> T api(const char *name) {
    return reinterpret_cast<T>(resolve(name));
}

struct Name {
    void *value;
    explicit Name(const char *text) { name_init(&value, text, false); }
    ~Name() { name_destroy(&value); }
};

struct Solver {
    const char *name;
    int size;
    void (*run)(double *);
    void (*with_line)(double *,const float *,int) = nullptr;
    int length_field = 0;
};
Solver solvers[] = {{"suspension", Suspension::SIZE, Suspension::solve},
                    {"drivetrain", Tyre::SIZE, Tyre::drivetrain},
                    {"traffic", Traffic::SIZE, Traffic::solve},
                    {"scan", Traffic::SIZE, nullptr, Traffic::scan, Traffic::LINE_SIZE},
                    {"project_grid", GridProjection::SIZE, nullptr, GridProjection::solve, GridProjection::LENGTH}};

void call(void *data, GDExtensionClassInstancePtr, const GDExtensionConstVariantPtr *args,
          GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
    const auto &solver = *static_cast<Solver *>(data);
    const int arity = solver.run ? 1 : 2;
    if (count != arity) {
        error->error = count > arity ? GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS;
        error->expected = arity;
        return;
    }
    GDExtensionBool valid = false, outside = true;
    if (type_of(args[0]) == packed) {
        // Space for a Godot Variant, including double precision engine builds.
        alignas(8) unsigned char last[40];
        read_index(args[0], solver.size - 1, last, &valid, &outside);
        destroy(last);
    }
    if (!valid || outside) {
        error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
        error->argument = 0;
        error->expected = packed;
        return;
    }
    // Use Godot's copy-on-write API. Never mutate the caller's input.
    duplicate(args[0], result, false);
    double *v = write_index(array_ptr(result), 0);
    if (solver.run) {
        solver.run(v);
    } else {
        // Bound every lookup by the validated length of the packed input.
        const double length = v[solver.length_field];
        valid = false;
        if (type_of(args[1]) == GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY &&
                length >= 1 && length <= 2147483647) {
            alignas(8) unsigned char last[40];
            read_index(args[1], int(length)-1, last, &valid, &outside);
            destroy(last);
        }
        if (!valid || outside) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 1;
            error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
            return;
        }
        const float *line = read_line(line_ptr(const_cast<void *>(args[1])), 0);
        solver.with_line(v, line, int(length));
    }
    error->error = GDEXTENSION_CALL_OK;
}

void initialize(void *, GDExtensionInitializationLevel level) {
    if (level != scene) return;
    Name cls("FormulaWheels"), parent("Object"), empty("");
    GDExtensionClassCreationInfo6 info{};
    info.is_abstract = true;
    info.is_exposed = true;
    info.free_instance_func = [](void *, void *) {};
    api<GDExtensionInterfaceClassdbRegisterExtensionClass6>("classdb_register_extension_class6")(
        library, &cls, &parent, &info);
    void *hint = nullptr;
    api<GDExtensionInterfaceStringNewWithLatin1Chars>("string_new_with_latin1_chars")(&hint, "");
    GDExtensionPropertyInfo output{packed, &empty, &empty, 0, &hint, 6};
    for (auto &solver : solvers) {
        Name method(solver.name);
        GDExtensionClassMethodInfo binding{};
        binding.name = &method;
        binding.method_userdata = &solver;
        binding.call_func = call;
        binding.method_flags = GDEXTENSION_METHOD_FLAG_STATIC | GDEXTENSION_METHOD_FLAG_VARARG;
        binding.has_return_value = true;
        binding.return_value_info = &output;
        api<GDExtensionInterfaceClassdbRegisterExtensionClassMethod>("classdb_register_extension_class_method")(
            library, &cls, &binding);
    }
    api<GDExtensionInterfaceVariantGetPtrDestructor>("variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING)(&hint);
}

void deinitialize(void *, GDExtensionInitializationLevel level) {
    if (level != scene) return;
    Name cls("FormulaWheels");
    api<GDExtensionInterfaceClassdbUnregisterExtensionClass>("classdb_unregister_extension_class")(library, &cls);
}
}

extern "C" __declspec(dllexport) GDExtensionBool formula_wheels_init(
    GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
    resolve = get;
    library = lib;
    if (!get("classdb_register_extension_class6")) return false;
    type_of = api<decltype(type_of)>("variant_get_type");
    read_index = api<decltype(read_index)>("variant_get_indexed");
    destroy = api<decltype(destroy)>("variant_destroy");
    duplicate = api<decltype(duplicate)>("variant_duplicate");
    array_ptr = api<GDExtensionInterfaceGetVariantGetInternalPtrFunc>("variant_get_ptr_internal_getter")(packed);
    write_index = api<decltype(write_index)>("packed_float64_array_operator_index");
    read_line = api<decltype(read_line)>("packed_float32_array_operator_index_const");
    line_ptr = api<GDExtensionInterfaceGetVariantGetInternalPtrFunc>("variant_get_ptr_internal_getter")(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);
    name_init = api<decltype(name_init)>("string_name_new_with_latin1_chars");
    name_destroy = api<GDExtensionInterfaceVariantGetPtrDestructor>("variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    *init = {scene, nullptr, initialize, deinitialize};
    return true;
}
