// Godot 4.7 C interface. No engine objects or pointers survive a solver call.
#include "gdextension_interface.h"
#include "drivetrain.hpp"
#include "corner.hpp"
#include "ground.hpp"
#include "traffic.hpp"
#include "parts.hpp"
#include "track_lut.hpp"

namespace {
GDExtensionInterfaceGetProcAddress resolve;
GDExtensionClassLibraryPtr library;
GDExtensionInterfaceVariantGetType type_of;
GDExtensionInterfaceVariantGetIndexed read_index;
GDExtensionInterfaceVariantDestroy destroy;
GDExtensionInterfaceVariantDuplicate duplicate;
GDExtensionVariantGetInternalPtrFunc array_ptr;
GDExtensionVariantGetInternalPtrFunc slot_ptr;
GDExtensionInterfaceArrayOperatorIndex slot_at;
GDExtensionInterfaceVariantNewNil new_nil;
GDExtensionInterfacePackedFloat64ArrayOperatorIndex write_index;
GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst read_f64;
GDExtensionInterfacePackedFloat32ArrayOperatorIndexConst read_line;
GDExtensionInterfacePackedFloat32ArrayOperatorIndex write_line;
GDExtensionTypeFromVariantConstructorFunc unpack_pose, unpack_color, unpack_vector;
GDExtensionInterfacePackedByteArrayOperatorIndexConst read_bytes;
GDExtensionVariantGetInternalPtrFunc bytes_ptr;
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

bool fits(GDExtensionVariantPtr v, int n) {
    alignas(8) unsigned char last[40];
    GDExtensionBool ok=false, outside=true;
    read_index(v,n-1,last,&ok,&outside);
    destroy(last);
    return ok && !outside;
}

bool pack_shadows(GDExtensionVariantPtr input) {
    using V = Tyre::ContactVector;
    constexpr int stride = 9;
    if (type_of(input)!=GDEXTENSION_VARIANT_TYPE_ARRAY || !fits(input,1+stride*Parts::cars)) return false;
    auto *slots = slot_ptr(input);
    auto *buffer = slot_at(slots,0);
    if (type_of(buffer)!=GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY ||
        !fits(buffer,Parts::cars*5*16)) return false;
    float *out = write_line(line_ptr(buffer),0);
    auto vector = [&](int index, V &v) {
        auto *item = slot_at(slots,index);
        if (type_of(item)!=GDEXTENSION_VARIANT_TYPE_VECTOR3) return false;
        alignas(8) unsigned char bytes[24];
        unpack_vector(bytes,item);
        std::memcpy(&v,bytes,sizeof(v));
        return true;
    };
    for (int car=0; car<Parts::cars; ++car) {
        const int base = 1+car*stride;
        V heading{}, centre{}, normal{};
        if (!vector(base,heading)) break;
        auto emit = [&](V up, V point, bool floor) {
            const V right = up.cross(heading).normalized();
            const V x = floor ? right*3.1f : right;
            const V z = right.cross(up)*(floor ? 5.4f : 1.f);
            const float row[16] = {x.x,up.x,z.x,point.x,x.y,up.y,z.y,point.y,
                                   x.z,up.z,z.z,point.z,1,1,1,floor ? 0.54f : 1.f};
            std::memcpy(out,row,sizeof(row));
            out += 16;
        };
        int grounded=0;
        for (int w=0; w<4; ++w) {
            V up{}, point{};
            if (!vector(base+1+w,up)) continue;
            if (!vector(base+5+w,point)) return false;
            point = point+up*0.029f;
            normal = normal+up;
            centre = centre+point;
            emit(up,point,false);
            ++grounded;
        }
        if (grounded==4) emit(normal.normalized(),centre*0.25f,true);
    }
    return true;
}

// The script retains ownership of all seven buffers. Only acquire their
// writable addresses during this call, after checking the full capacity.
bool pack_parts(GDExtensionVariantPtr input) {
    using namespace Parts;
    if (type_of(input)!=GDEXTENSION_VARIANT_TYPE_ARRAY || !fits(input,header+cars*stride)) return false;
    auto *slots = slot_ptr(input);
    auto at = [slots](int i) { return slot_at(slots,i); };
    Batches batches{};
    float *sizes = nullptr;
    for (int i=0; i<8; ++i) {
        auto *v = at(i);
        if (type_of(v)!=GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY ||
            !fits(v,i==7 ? 7 : capacities[i]*width(i))) return false;
        auto *p = write_line(line_ptr(v),0);
        if (i==7) sizes=p;
        else batches.buffers[i]=p;
    }
    auto pose = [&](int index, Pose &out) {
        auto *v = at(index);
        if (type_of(v)!=GDEXTENSION_VARIANT_TYPE_TRANSFORM3D) return false;
        // Room for a double build too. The script enables only float builds.
        alignas(16) unsigned char storage[96];
        unpack_pose(storage,v);
        std::memcpy(&out,storage,sizeof(out));
        return true;
    };
    Pose rotation{};
    if (!pose(8,rotation) || type_of(at(9))!=GDEXTENSION_VARIANT_TYPE_COLOR) return false;
    float offset[4];
    unpack_color(offset,at(9));
    for (int car=0; car<cars; ++car) {
        const int base = header+stride*car;
        Pose body{}, lamp{};
        if (!pose(base,body)) break;
        const bool rims = type_of(at(base+1))==GDEXTENSION_VARIANT_TYPE_COLOR;
        float finish[8];
        if (rims) {
            if (type_of(at(base+2))!=GDEXTENSION_VARIANT_TYPE_COLOR) return false;
            unpack_color(finish,at(base+1));
            unpack_color(finish+4,at(base+2));
        }
        for (int i=0; i<4; ++i) {
            Pose hub{}, spin{}, link{};
            if (pose(base+5+i,hub)) {
                if (!pose(base+9+i,spin)) return false;
                const auto wheel = body*hub*spin;
                auto mesh = wheel*rotation;
                batches.emit(i/2,mesh);
                if (rims) {
                    for (int j=0; j<3; ++j) mesh.origin[j] = wheel.row[j][0]*offset[i]+wheel.origin[j];
                    batches.emit(2+i%2,mesh,finish);
                }
            }
            if (rims && pose(base+13+i,link)) batches.emit(4,body*link);
        }
        if (pose(base+3,lamp)) batches.emit(5,body*lamp);
        if (pose(base+4,lamp)) batches.emit(6,body*lamp);
    }
    for (int i=0; i<7; ++i) sizes[i]=float(batches.counts[i]);
    return true;
}

struct Solver {
    const char *name;
    int size;
    void (*run)(double *);
    void (*with_line)(double *,const float *,int) = nullptr;
    void (*with_snap_and_line)(double *,const double *,const float *,int) = nullptr;
    bool is_set_ground = false;
    int snap_size = 0;
    int length_field = 0;
    bool in_place = false;
    void (*with_rays)(double *,const double *,const uint8_t *) = nullptr;
    bool dry_map = false;
    bool aero = false;
    bool is_set_track = false;
    bool is_set_plans = false;
    bool (*pack)(GDExtensionVariantPtr) = nullptr;
};
Solver solvers[] = {{"suspension", Suspension::SIZE, Suspension::solve},
                    {"pack_parts", 0, nullptr, nullptr, nullptr, false, 0, 0, true, nullptr, false, false, false, false, pack_parts},
                    {"pack_shadows", 0, nullptr, nullptr, nullptr, false, 0, 0, true, nullptr, false, false, false, false, pack_shadows},
                    {"set_track", 13, nullptr, nullptr, nullptr, false, 0, 0, false, nullptr, false, false, true},
                    {"set_plans", 2 + Traffic::CAPACITY, nullptr, nullptr, nullptr, false, 0, 0, false, nullptr, false, false, false, true},
                    {"frames_slot", TrackFrame::SIZE, TrackLUT::solve_frames, nullptr, nullptr, false, 0, 0, true},
                    {"corner_pair", Corner::LEGACY_SIZE, Corner::pair},
                    {"corner_slot", Corner::LEGACY_SIZE, Corner::pair, nullptr, nullptr, false, 0, 0, true},
                    {"aim_corner_slot", Corner::SIZE, Corner::aim_pair, nullptr, nullptr, false, 0, 0, true},
                    {"drivetrain", Tyre::LEGACY_SIZE, Tyre::drivetrain},
                    {"traffic", Traffic::SIZE, Traffic::solve},
                    {"scan", Scan::LEGACY_SIZE, nullptr, nullptr, Traffic::scan, false, Traffic::SIZE, Scan::LINE_SIZE},
                    {"plan", Scan::SIZE, nullptr, nullptr, Traffic::plan, false, Traffic::SIZE, Scan::LINE_SIZE},
                    {"plan_slot", Scan::SIZE, nullptr, nullptr, Traffic::plan, false, Traffic::SIZE, Scan::LINE_SIZE, true},
                    {"drive_slot", Tyre::LEGACY_SIZE, Tyre::drivetrain, nullptr, nullptr, false, 0, 0, true},
                    {"force_slot", Tyre::FORCE_SIZE, Tyre::drive_forces, nullptr, nullptr, false, 0, 0, true},
                    {"contact_slot", Tyre::CONTACT_SIZE, nullptr, nullptr, nullptr, false, 0, 0, true, Tyre::contact_forces},
                    {"dry_contact_slot", Tyre::DRY_SIZE, nullptr, nullptr, nullptr, false, 0, 0, true, Tyre::contact_forces, true},
                    {"aero_slot", Tyre::SIZE, nullptr, nullptr, nullptr, false, 0, 0, true, Tyre::contact_forces, false, true},
                    {"dry_aero_slot", Tyre::SIZE, nullptr, nullptr, nullptr, false, 0, 0, true, Tyre::contact_forces, true, true},
                    {"traffic_slot", Traffic::SIZE, Traffic::solve, nullptr, nullptr, false, 0, 0, true},
                    {"rays_slot", WheelRays::SIZE, Ground::raycast_grid, nullptr, nullptr, false, 0, 0, true},
                    {"project_grid", GridProjection::SIZE, nullptr, GridProjection::solve, nullptr, false, 0, GridProjection::LENGTH},
                    {"project_slot", GridProjection::SIZE, nullptr, GridProjection::solve, nullptr, false, 0, GridProjection::LENGTH, true},
                    {"set_ground", 2, nullptr, nullptr, nullptr, true, 0, 0},
                    {"raycast_grid", WheelRays::SIZE, Ground::raycast_grid}};

void call(void *data, GDExtensionClassInstancePtr, const GDExtensionConstVariantPtr *args,
          GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
    const auto &solver = *static_cast<Solver *>(data);
    const int arity = (solver.with_snap_and_line || solver.is_set_ground || solver.dry_map) ? 3 : (solver.run || solver.pack ? 1 : 2);
    if (count != arity) {
        error->error = count > arity ? GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS;
        error->expected = arity;
        return;
    }
    GDExtensionBool valid = false, outside = true;
    auto input = args[0];
    if (solver.pack) {
        const bool success = solver.pack(const_cast<void *>(input));
        if (result) new_nil(result);
        error->error = success ? GDEXTENSION_CALL_OK : GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
        error->argument = 0;
        error->expected = GDEXTENSION_VARIANT_TYPE_ARRAY;
        return;
    }
    // New single-buffer entry points take a mutable Array containing the
    // solver's packed state. Leave the original value-returning API intact.
    GDExtensionVariantPtr slot = nullptr;
    if (solver.in_place) {
        if (type_of(input) == GDEXTENSION_VARIANT_TYPE_ARRAY) {
            alignas(8) unsigned char first[40];
            read_index(input, 0, first, &valid, &outside);
            destroy(first);
            if (valid && !outside) slot = slot_at(slot_ptr(const_cast<void *>(input)), 0);
        }
        if (!slot || type_of(slot) != packed) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 0;
            error->expected = GDEXTENSION_VARIANT_TYPE_ARRAY;
            return;
        }
        input = slot;
    }
    if (type_of(input) == packed) {
        // Space for a Godot Variant, including double precision engine builds.
        alignas(8) unsigned char last[40];
        read_index(input, solver.size - 1, last, &valid, &outside);
        destroy(last);
    }
    if (!valid || outside) {
        error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
        error->argument = 0;
        error->expected = packed;
        return;
    }
    if (slot) {
        if (solver.with_rays) {
            alignas(8) unsigned char last[40];
            valid = false;
            if (type_of(args[1]) == packed) {
                read_index(args[1], WheelRays::SIZE-1, last, &valid, &outside);
                destroy(last);
            }
            if (!valid || outside) {
                error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
                error->argument = 1;
                error->expected = packed;
                return;
            }
            auto *state = write_index(array_ptr(slot), 0);
            const uint8_t *cells = nullptr;
            if (solver.dry_map) {
                const double rows = state[Tyre::ROWS], width = state[Tyre::WIDTH];
                valid = false;
                if (type_of(args[2]) == GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY &&
                    rows>=1 && width>=3 && rows*width<=INT32_MAX/4) {
                    read_index(args[2],int(rows)*int(width)*4-1,last,&valid,&outside);
                    destroy(last);
                }
                if (!valid || outside) {
                    error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
                    error->argument = 2;
                    error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY;
                    return;
                }
                cells = read_bytes(bytes_ptr(const_cast<void *>(args[2])),0);
            }
            const auto *rays = read_f64(array_ptr(const_cast<void *>(args[1])),0);
            if (solver.aero) Tyre::aerodynamics(state,rays);
            solver.with_rays(state,rays,cells);
        } else if (solver.with_snap_and_line) {
            alignas(8) unsigned char last[40];
            valid = false;
            outside = true;
            if (type_of(args[1]) == packed) {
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
            const double length = read_f64(array_ptr(slot), solver.length_field)[0];
            valid = false;
            outside = true;
            if (type_of(args[2]) == GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY &&
                    length >= 1 && length <= 2147483647) {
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
            solver.with_snap_and_line(write_index(array_ptr(slot), 0), snap, line, int(length));
        } else if (solver.with_line) {
            alignas(8) unsigned char last[40];
            const double length = read_f64(array_ptr(slot), solver.length_field)[0];
            valid = false;
            outside = true;
            if (type_of(args[1]) == GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY &&
                    length >= 1 && length <= 2147483647) {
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
            solver.with_line(write_index(array_ptr(slot), 0), line, int(length));
        } else {
            solver.run(write_index(array_ptr(slot), 0));
        }
        if (result) new_nil(result);
        error->error = GDEXTENSION_CALL_OK;
        return;
    }
    // Use Godot's copy-on-write API. Never mutate the caller's input.
    duplicate(args[0], result, false);
    double *v = write_index(array_ptr(result), 0);
    if (solver.is_set_track) {
        if (type_of(args[1]) != GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 1;
            error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
            return;
        }
        const double *hdr = read_f64(array_ptr(const_cast<void *>(args[0])), 0);
        const int64_t need = int64_t(hdr[3]) * 4 + int64_t(hdr[4]) + int64_t(hdr[5]) +
                             int64_t(hdr[6]) + int64_t(hdr[7]) + int64_t(hdr[8]) +
                             int64_t(hdr[9]) * 2 + int64_t(hdr[10]) * 2;
        valid = false;
        outside = true;
        if (need >= 1 && need <= 2147483647) {
            alignas(8) unsigned char last[40];
            read_index(args[1], int(need) - 1, last, &valid, &outside);
            destroy(last);
        }
        if (!valid || outside) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 1;
            error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
            return;
        }
        const float *data = read_line(line_ptr(const_cast<void *>(args[1])), 0);
        v[0] = TrackLUT::build(hdr, data, int(need)) ? 1.0 : 0.0;
    } else if (solver.is_set_plans) {
        if (type_of(args[1]) != GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 1;
            error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
            return;
        }
        const double *hdr = read_f64(array_ptr(const_cast<void *>(args[0])), 0);
        const int64_t total = int64_t(hdr[1]);
        const float *data = nullptr;
        if (total > 0) {
            valid = false;
            outside = true;
            if (total <= 2147483647) {
                alignas(8) unsigned char last[40];
                read_index(args[1], int(total) - 1, last, &valid, &outside);
                destroy(last);
            }
            if (!valid || outside) {
                error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
                error->argument = 1;
                error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
                return;
            }
            data = read_line(line_ptr(const_cast<void *>(args[1])), 0);
        } else if (total < 0) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = 1;
            error->expected = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;
            return;
        }
        v[0] = TrackLUT::build_plans(hdr, data, int(total)) ? 1.0 : 0.0;
    } else if (solver.run) {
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
        binding.has_return_value = !solver.in_place;
        binding.return_value_info = solver.in_place ? nullptr : &output;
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
    slot_ptr = api<GDExtensionInterfaceGetVariantGetInternalPtrFunc>("variant_get_ptr_internal_getter")(GDEXTENSION_VARIANT_TYPE_ARRAY);
    slot_at = api<decltype(slot_at)>("array_operator_index");
    new_nil = api<decltype(new_nil)>("variant_new_nil");
    write_index = api<decltype(write_index)>("packed_float64_array_operator_index");
    read_f64 = api<decltype(read_f64)>("packed_float64_array_operator_index_const");
    read_line = api<decltype(read_line)>("packed_float32_array_operator_index_const");
    write_line = api<decltype(write_line)>("packed_float32_array_operator_index");
    const auto unpack = api<GDExtensionInterfaceGetVariantToTypeConstructor>("get_variant_to_type_constructor");
    unpack_pose = unpack(GDEXTENSION_VARIANT_TYPE_TRANSFORM3D);
    unpack_color = unpack(GDEXTENSION_VARIANT_TYPE_COLOR);
    unpack_vector = unpack(GDEXTENSION_VARIANT_TYPE_VECTOR3);
    read_bytes = api<decltype(read_bytes)>("packed_byte_array_operator_index_const");
    bytes_ptr = api<GDExtensionInterfaceGetVariantGetInternalPtrFunc>("variant_get_ptr_internal_getter")(GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY);
    line_ptr = api<GDExtensionInterfaceGetVariantGetInternalPtrFunc>("variant_get_ptr_internal_getter")(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY);
    name_init = api<decltype(name_init)>("string_name_new_with_latin1_chars");
    name_destroy = api<GDExtensionInterfaceVariantGetPtrDestructor>("variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    *init = {scene, nullptr, initialize, deinitialize};
    return true;
}
