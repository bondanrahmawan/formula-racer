// Godot 4.7 C interface. No engine objects or pointers survive a solver call.
#include "gdextension_interface.h"
#include "drivetrain.hpp"
#include "ground.hpp"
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
GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst read_f64;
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
    void (*with_snap_and_line)(double *,const double *,const float *,int) = nullptr;
    bool is_set_ground = false;
    int snap_size = 0;
    int length_field = 0;
};
Solver solvers[] = {{"suspension", Suspension::SIZE, Suspension::solve},
                    {"drivetrain", Tyre::SIZE, Tyre::drivetrain},
                    {"traffic", Traffic::SIZE, Traffic::solve},
                    {"scan", Scan::SIZE, nullptr, nullptr, Traffic::scan, false, Traffic::SIZE, Scan::LINE_SIZE},
                    {"project_grid", GridProjection::SIZE, nullptr, GridProjection::solve, nullptr, false, 0, GridProjection::LENGTH},
                    {"set_ground", 2, nullptr, nullptr, nullptr, true, 0, 0},
                    {"raycast_grid", WheelRays::SIZE, Ground::raycast_grid}};

void call(void *data, GDExtensionClassInstancePtr, const GDExtensionConstVariantPtr *args,
          GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
    const auto &solver = *static_cast<Solver *>(data);
    const int arity = (solver.with_snap_and_line || solver.is_set_ground) ? 3 : (solver.run ? 1 : 2);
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
    } else if (solver.is_set_ground) {
        const double tri_floats = v[0];
        const double box_floats = v[1];
        if (type_of(args[1]) != GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY || tri_floats < 0 || tri_floats > 2147483647) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 1;
            error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
            return;
        }
        if (type_of(args[2]) != GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY || box_floats < 0 || box_floats > 2147483647) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 2;
            error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
            return;
        }
        const int tc = int(tri_floats);
        const int bc = int(box_floats);
        const float *tris = nullptr;
        const float *boxes = nullptr;
        if (tc > 0) {
            alignas(8) unsigned char last[40];
            valid = false;
            read_index(args[1], tc - 1, last, &valid, &outside);
            destroy(last);
            if (!valid || outside) {
                error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
                error->argument = 1;
                error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
                return;
            }
            tris = read_line(line_ptr(const_cast<void *>(args[1])), 0);
        }
        if (bc > 0) {
            alignas(8) unsigned char last[40];
            valid = false;
            read_index(args[2], bc - 1, last, &valid, &outside);
            destroy(last);
            if (!valid || outside) {
                error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
                error->argument = 2;
                error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
                return;
            }
            boxes = read_line(line_ptr(const_cast<void *>(args[2])), 0);
        }
        Ground::build(tris, tc, boxes, bc);
        v[0] = double(tc / 9 + bc / 6);
    } else if (solver.with_snap_and_line) {
        valid = false;
        outside = true;
        if (type_of(args[1]) == packed) {
            alignas(8) unsigned char last[40];
            read_index(args[1], solver.snap_size - 1, last, &valid, &outside);
            destroy(last);
        }
        if (!valid || outside) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 1;
            error->expected = packed;
            return;
        }
        const double *snap = read_f64(array_ptr(const_cast<void *>(args[1])), 0);
        // Bound every lookup by the validated length of the packed input.
        const double length = v[solver.length_field];
        valid = false;
        outside = true;
        if (type_of(args[2]) == GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY &&
                length >= 1 && length <= 2147483647) {
            alignas(8) unsigned char last[40];
            read_index(args[2], int(length)-1, last, &valid, &outside);
            destroy(last);
        }
        if (!valid || outside) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 2;
            error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
            return;
        }
        const float *line = read_line(line_ptr(const_cast<void *>(args[2])), 0);
        solver.with_snap_and_line(v, snap, line, int(length));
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
    read_f64 = api<decltype(read_f64)>("packed_float64_array_operator_index_const");
    read_line = api<decltype(read_line)>("packed_float32_array_operator_index_const");
    line_ptr = api<GDExtensionInterfaceGetVariantGetInternalPtrFunc>("variant_get_ptr_internal_getter")(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);
    name_init = api<decltype(name_init)>("string_name_new_with_latin1_chars");
    name_destroy = api<GDExtensionInterfaceVariantGetPtrDestructor>("variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    *init = {scene, nullptr, initialize, deinitialize};
    return true;
}
