#pragma once
#include "wheels.hpp"

namespace Tyre {
// Source order matches Car.harvested. All tuning values come from the car.
enum Source { NONE = -1, BRAKING, OVERRUN, PART, CLIP };

inline double engine_torque(const double *v, double rpm) {
    if (rpm <= v[CURVE]) return v[CURVE+1];
    for (int i = CURVE+2; i < CURVE_END; i += 2) {
        if (rpm <= v[i]) {
            const double weight = (rpm - v[i-2]) / (v[i] - v[i-2]);
            return v[i-1] + (v[i+1] - v[i-1])*weight;
        }
    }
    return 0;
}

// As in PowerUnit.run, limit shaft torque before applying energy limits.
// Store energy includes both conversion losses. Deployed work is at the shaft.
inline double motor(double *v, double request, double omega) {
    const double h = v[DT];
    v[MOTOR_POWER] = 0;
    if (h <= 0 || request == 0) return 0;
    omega = std::abs(omega);
    if (request > 0) {
        const double limit = v[STORED] <= 0 ? 0 :
            std::min(v[K_TORQUE], v[DEPLOY_POWER]/std::max(omega, 1.0));
        double torque = std::min(request, limit);
        double drawn = torque*omega*h/(v[K_EFF]*v[STORE_EFF]);
        if (drawn > v[STORED]) {
            torque *= v[STORED]/drawn;
            drawn = v[STORED];
        }
        v[STORED] -= drawn;
        v[DEPLOYED_LAP] += torque*omega*h;
        v[MOTOR_POWER] = torque*omega;
        return torque;
    }
    const double room = std::max(0.0, std::min(v[WINDOW]-v[STORED], v[CAP]-v[HARVESTED_LAP]));
    const double limit = omega < v[MIN_OMEGA] || room <= 0 ? 0 :
        std::min(v[K_TORQUE], v[K_POWER]/omega);
    double torque = std::min(-request, limit);
    double gained = torque*omega*h*v[K_EFF]*v[STORE_EFF];
    if (gained > room) {
        torque *= room/gained;
        gained = room;
    }
    v[STORED] += gained;
    v[HARVESTED_LAP] += gained;
    v[MOTOR_POWER] = -torque*omega;
    return -torque;
}

inline double hybrid(double *v, double wheel_rpm, double crank, double full,
                     double &engine, double &drag, double &regen) {
    double request = 0, shaft = crank;
    Source source = NONE;
    if (v[BRAKING_NOW]) {
        const double release = std::min(v[SLIP+2],v[SLIP+3]) < -v[PEAK_RATIO]*1.3 ? v[ABS_FACTOR] : 1;
        request = -v[REAR_REQUEST]*release/(v[RATIO]*v[EFFICIENCY]);
        shaft = std::max(wheel_rpm,0.0)*v[RATIO]*v[TAU_VALUE]/60.0;
        source = BRAKING;
    } else if (v[FLAT_OUT]) {
        if (v[CHOICE] < 0) {
            if (!v[SHIFTING]) request = -std::min(std::min(v[K_TORQUE], v[CLIPPING]/crank),
                                                  engine*v[CLIPPING]/v[ICE_LIMIT]);
            source = CLIP;
        } else if (v[CHOICE] > 0) {
            request = std::min(v[K_TORQUE], v[BOOST]/crank)*v[COMMAND]*v[CUT]*(v[SHIFTING] ? v[FILL] : 1.0);
        }
    } else if (v[OVERLOAD]) {
        request = -(full-engine);
        source = PART;
    } else if (drag > 0) {
        request = -drag;
        source = OVERRUN;
    }
    const double before = v[STORED];
    const double k = motor(v, request, shaft);
    v[SOURCE] = source;
    if (source == CLIP && k < 0) v[CLIPPED_LAP] += v[DT];
    if (source >= 0) v[HARVEST+source] += v[STORED]-before;
    else if (k > 0) v[DEPLOYED] += k*shaft*v[DT];
    if (source == PART) engine -= k;
    else if (source == OVERRUN) drag += k;
    else if (source == BRAKING) regen = -k*v[RATIO]*v[EFFICIENCY];
    v[ERS_POWER] += v[MOTOR_POWER]/v[STEPS];
    return k;
}

inline void drivetrain(double *v) {
    // Never carry a previous tick's accumulated forces or airborne slide.
    std::fill(v+LONG_SUM, v+DT, 0.0);
    v[DISC_WORK] = v[MOST_SLIP] = v[HARD_SLIP] = 0;
    v[ICE_POWER] = v[ERS_POWER] = v[REGEN_SHARE] = 0;
    v[SCRUB_OUT] = 0;
    if (!(v[STEPS] >= 1 && v[STEPS] <= 64)) return;
    if (v[PREP_MODE] != 0.0) {
        const double radius = v[RADIUS];
        const double peak_ratio = v[PEAK_RATIO];
        const double dt = v[DT];
        const double spd_t = std::clamp((v[SPEED_ABS] - 2.0) / (12.0 - 2.0), 0.0, 1.0);
        const double spd_s = spd_t * spd_t * (3.0 - 2.0 * spd_t);
        double scrub = 0.0;
        for (int i = 0; i < 4; ++i) {
            if (v[SURFACE+i] < 0.0) continue;
            const double load_i = v[WHEEL_LOAD+i];
            const double sens = std::clamp(1.0 - v[LOAD_SENS] * (load_i / v[NOM_LOAD] - 1.0), 0.6, 1.2);
            const double peak = float(v[GRIP_CONST] * v[GRIP_MUL+i] * sens * load_i * (i >= 2 ? v[REAR_BIAS] : 1.0));
            const double ref = std::max(std::abs(v[LONG_SPEED+i]), v[SLIP_REF]);
            const double lat = (v[SIDE_SPEED+i] / ref) * v[INV_TAN_PEAK];
            const double roll_t = v[ROLL_RES+i] * radius;
            const double stiff = radius * radius * peak * 2.0 / (peak_ratio * ref);
            v[PEAK+i] = peak;
            v[REFERENCE+i] = ref;
            v[LATERAL+i] = lat;
            v[ROLLING+i] = roll_t;
            v[INERTIA+i] = (i < 2 ? v[WHEEL_INERTIA] : v[REAR_INERTIA]) + dt * stiff;
            if (i < 2 && v[SURFACE+i] < v[GRASS]) {
                const double lt = std::clamp((std::abs(lat) - 0.40) / (1.05 - 0.40), 0.0, 1.0);
                scrub = std::max(scrub, lt * lt * (3.0 - 2.0 * lt) * spd_s);
            }
        }
        v[SCRUB_OUT] = scrub;
    }
    for (int step = 0; step < v[STEPS]; ++step) {
        const double wheel_rpm = (v[SPIN+2]+v[SPIN+3])*0.5*60.0/v[TAU_VALUE];
        const double coupled = wheel_rpm*v[RATIO];
        v[RPM] = std::max(v[MIN_RPM], coupled);
        v[LOAD_OUT] = v[DISCONNECTED] ? 0.0 : v[COMMAND]*v[CUT];
        const double full = engine_torque(v,v[RPM])*v[ICE_SCALE]*v[COOLING]*v[HEAT];
        double engine = v[LOAD_OUT]*full;
        const double crank = v[RPM]*v[TAU_VALUE]/60.0;
        double drag = coupled > v[IDLE] ? (1.0-v[COMMAND])*(30.0+v[RPM]*0.004) : 0.0;
        double regen = 0;
        const double k = v[USE_ERS] ? hybrid(v,wheel_rpm,crank,full,engine,drag,regen) : 0;
        v[REGEN] += (regen-v[REGEN])*v[RESPONSE];
        if (v[PEDAL_TORQUE] > 0) v[REGEN_SHARE] += std::min(1.0,v[REGEN]/v[PEDAL_TORQUE])/v[STEPS];
        v[ICE_POWER] += engine*crank/v[STEPS];
        const double torque = engine+k-drag;
        v[AXLE] = torque*v[RATIO]*v[EFFICIENCY]*v[CLUTCH];
        v[REAR_BRAKE] = std::max(0.0,v[REAR_REQUEST]*0.5-v[REGEN]*0.5)*v[BRAKE_EFF];
        solve(v);

        // Rear slip changes torque on the very next substep.
        double allowed = 1;
        if (v[TRACTION]) {
            const double slip = std::max(v[SLIP+2],v[SLIP+3]);
            if (slip > v[SLIP_LIMIT]) allowed = std::clamp(1.0-(slip-v[SLIP_LIMIT])*8.0,0.05,1.0);
            if (torque > 0 && v[REAR_SLIDE] > v[SLIDE_LIMIT])
                allowed = std::min(allowed,std::clamp(1.0-(v[REAR_SLIDE]-v[SLIDE_LIMIT])*v[SLIDE_GAIN],0.05,1.0));
        }
        v[CUT] = allowed < v[CUT] ? allowed : std::min(1.0,v[CUT]+v[DT]*2.5);
    }
    const double full_dt = v[FULL_DT];
    if (full_dt > 0.0) {
        const double spd = std::max(0.0, v[SPEED]);
        for (int i = 0; i < 4; ++i) {
            double gained = 0.0;
            if (v[SURFACE+i] >= 0.0) {
                const double load = v[WHEEL_LOAD+i] / v[TYRE_LOAD];
                const double slide = std::min(v[SLIDE+i], 3.0);
                gained = (v[ROLL_HEAT] + v[SLIDE_HEAT]*slide*slide*load) * spd * v[HEAT_SHARE];
            }
            const double lost = v[TYRE_COOLING] * (v[TYRE_TEMP+i] - v[ROAD_C]) * v[AIR_COOLING] * (1.0 + v[WATER_COOLING]*v[WHEEL_WATER+i]);
            v[TYRE_TEMP+i] = float(v[TYRE_TEMP+i] + (gained - lost) * full_dt);
        }
        if (v[WEAR_RATE] > 0.0) {
            for (int i = 0; i < 4; ++i) {
                if (v[SURFACE+i] >= 0.0) {
                    const double slide = std::min(v[SLIDE+i], 3.0);
                    const double water = std::clamp(v[WHEEL_WATER+i], 0.0, 1.0);
                    const double wf = (1.0 + std::max(0.0, v[TYRE_TEMP+i] - v[WINDOW_HI]) / v[HOT_WEAR_SPAN]) * (1.0 - v[WATER_WEAR]*water);
                    v[WEAR+i] = float(std::min(1.0, v[WEAR+i] + v[TRAVELLED]*v[WEAR_RATE]*(0.5 + 0.5*slide*slide)*wf));
                }
            }
        }
    }
}

// Reuse the substep accumulators for the final force components. The script
// path rounds through Vector4 and PackedFloat32Array before limiting force.
inline void drive_forces(double *v) {
    drivetrain(v);
    for (int i = 0; i < 4; ++i) {
        if (v[SURFACE+i] < 0) continue;
        const double speed = v[LONG_SPEED+i];
        const double limit = v[CORNER_MASS]*std::abs(v[SIDE_SPEED+i])/v[FULL_DT];
        const double across = float(v[SIDE_SUM+i])/v[STEPS];
        double along = float(v[LONG_SUM+i])/v[STEPS];
        if (along*speed < 0 && std::abs(float(v[SPIN+i])*v[RADIUS]) <= std::abs(speed)) {
            const double stop = v[CORNER_MASS]*std::abs(speed)/v[FULL_DT];
            along = std::clamp(along, -stop, stop);
        }
        v[LONG_SUM+i] = along;
        v[SIDE_SUM+i] = std::clamp(across, -limit, limit);
    }
}

// Match Godot Vector3 operations, including the individual divisions in
// normalize(). Keep the wheel substeps and limits in the existing solver.
struct ContactVector {
    float x, y, z;
    static ContactVector read(const double *p) { return {float(p[0]), float(p[1]), float(p[2])}; }
    ContactVector operator+(ContactVector b) const { return {x+b.x,y+b.y,z+b.z}; }
    ContactVector operator-(ContactVector b) const { return {x-b.x,y-b.y,z-b.z}; }
    ContactVector operator*(float k) const { return {x*k,y*k,z*k}; }
    float dot(ContactVector b) const { return x*b.x+y*b.y+z*b.z; }
    ContactVector cross(ContactVector b) const { return {y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x}; }
    ContactVector normalized() const {
        const float len = std::sqrt(dot(*this));
        if (len == 0) return {};
        return {x/len,y/len,z/len};
    }
};

// The body pose is the same one used by the grid raycast. Read spring
// travel after anti-roll, but use the wing and floor state before kerb hits.
inline void aerodynamics(double *v, const double *rays) {
    if (!(v[RAY_CAR]>=0 && v[RAY_CAR]<Traffic::CAPACITY)) return;
    const int car = int(v[RAY_CAR]);
    const auto up = ContactVector::read(rays+WheelRays::BASIS_Y+3*car);
    const auto forward = ContactVector::read(rays+WheelRays::BASIS_Z+3*car);
    const auto velocity = ContactVector::read(v+VELOCITY);
    const auto air = velocity-ContactVector::read(v+WIND);
    const double speed = air.dot(forward);
    const double flap_down = 1.+(v[STRAIGHT_DOWN]-1.)*v[FLAP];
    double down = v[DOWNFORCE]*v[DF_SCALE]*v[DENSITY]*(1.-v[WAKE])*flap_down*speed*speed;
    double height[2]{};
    for (int axle=0; axle<2; ++axle) {
        const int w = 4*car+2*axle;
        const bool a = rays[WheelRays::HIT+w]!=0, b = rays[WheelRays::HIT+w+1]!=0;
        if (!a && !b) continue;
        const double weight = axle ? 1.-v[WEIGHT_FRONT] : v[WEIGHT_FRONT];
        const double share = axle ? 1.-v[DF_FRONT] : v[DF_FRONT];
        const double settled = v[REST_HEIGHT]-(v[MASS]*v[GRAVITY]*weight+down*share)*0.5/v[SPRING_FRONT+axle];
        const double sum = (a ? rays[WheelRays::LENGTH+w] : 0.)+(b ? rays[WheelRays::LENGTH+w+1] : 0.);
        height[axle] = float(sum/(a+b)-settled);
    }
    const double scale = std::clamp(1.-v[RIDE_GAIN]*(height[0]+height[1])*0.5,1.-v[RIDE_LIMIT],1.+v[RIDE_LIMIT]);
    const double front = v[DF_FRONT]+std::clamp(v[PITCH_SHIFT]*(height[1]-height[0]),-v[PITCH_LIMIT],v[PITCH_LIMIT])-v[WAKE_BALANCE]*v[WAKE];
    v[AERO_SCALE] = scale;
    v[AERO_FRONT] = front;
    down *= scale*(1.-v[FLOOR_LOSS]*v[FLOOR_DAMAGE]);
    // Each scalar multiply in Godot's Vector3 chain rounds independently.
    const auto load = up*float(-down);
    const auto nose = load*float(front)*float(1.-v[WING_F]*v[FRONT_DAMAGE]);
    const auto tail = load*float(1.-front)*float(1.-v[WING_R]*v[REAR_DAMAGE]);
    const double keep = 1.-v[DRAG_F]*v[FRONT_DAMAGE]-v[DRAG_R]*v[REAR_DAMAGE];
    const auto drag = velocity*float(-v[LINEAR_DRAG])-air*std::sqrt(air.dot(air))*float(v[SQUARE_DRAG])*
        float(v[DRAG_SCALE])*float(v[DENSITY])*float(1.-v[TOW])*float(keep)*float(1.+(v[STRAIGHT_DRAG]-1.)*v[FLAP]);
    const auto store = [v](int k, ContactVector f) { v[k]=f.x; v[k+1]=f.y; v[k+2]=f.z; };
    store(NOSE,nose);
    store(TAIL,tail);
    store(DRAG_VECTOR,drag);
}

// The red and green channels start at zero, so untouched rows evaluate
// to 1.0 as in TrackEvolution.sample_dry_grip. Round at the Vector2 and
// PackedFloat32Array boundaries before the grip enters the tyre solve.
inline float dry_grip(const uint8_t *cells, int rows, int width, double row, double lane) {
    if (!std::isfinite(row) || !std::isfinite(lane)) return 1.0f;
    double y = std::fmod(row,double(rows));
    if (y < 0) y += rows;
    if (y >= rows) y = 0;
    const int first = int(y), second = (first+1)%rows;
    const double x = std::clamp(lane+width/2,0.,width-1.-0.001);
    const int left = int(x);
    const double tx = x-left, ty = y-first;
    const int a = (first*width+left)*4, b = (second*width+left)*4;
    constexpr double scale = 1./255.;
    const double w00=(1.-tx)*(1.-ty)*scale, w10=tx*(1.-ty)*scale;
    const double w01=(1.-tx)*ty*scale, w11=tx*ty*scale;
    auto channel = [&](int c) {
        return float(cells[a+c]*w00+cells[a+c+4]*w10+cells[b+c]*w01+cells[b+c+4]*w11);
    };
    return float(1.+channel(0)*0.035-channel(1)*0.12);
}

inline void contact_forces(double *v, const double *rays, const uint8_t *cells) {
    if (!(v[RAY_CAR]>=0 && v[RAY_CAR]<Traffic::CAPACITY)) return;
    const int car_idx = int(v[RAY_CAR]);
    const int base = car_idx*12;
    const auto centre = ContactVector::read(v+CENTRE);
    const auto velocity = ContactVector::read(v+VELOCITY);
    const auto rate = ContactVector::read(v+ROTATION_RATE);
    const bool fast_dry = cells && v[FAST_DRY] != 0.0;
    const auto car_origin = fast_dry ? ContactVector::read(rays+WheelRays::POS+car_idx*3) : ContactVector{};
    const auto road_right = fast_dry ? ContactVector::read(v+ROAD_RIGHT) : ContactVector{};
    const auto across_road = fast_dry ? ContactVector::read(v+ACROSS_ROAD) : ContactVector{};
    const auto steered = fast_dry ? ContactVector::read(v+STEERED) : ContactVector{};
    const auto forward_axis = fast_dry ? ContactVector::read(v+FORWARD_AXIS) : ContactVector{};
    const double car_s = fast_dry ? v[CAR_S] : 0.0;
    const double car_lane = fast_dry ? v[CAR_LANE] : 0.0;
    const double roll_const = fast_dry ? v[ROLL_CONST] : 0.0;
    ContactVector forward[4]{}, left[4]{};
    for (int i=0; i<4; ++i) {
        if (v[SURFACE+i]<0) {
            v[LONG_SPEED+i] = v[SIDE_SPEED+i] = 0;
            continue;
        }
        const auto n = ContactVector::read(rays+WheelRays::NORMAL+base+3*i);
        const auto hit = ContactVector::read(rays+WheelRays::CONTACT+base+3*i);
        const auto heading = fast_dry ? (i < 2 ? steered : forward_axis) : ContactVector::read(v+HEADING+3*i);
        forward[i] = (heading-n*heading.dot(n)).normalized();
        left[i] = n.cross(forward[i]);
        const auto point = velocity+rate.cross(hit-centre);
        v[LONG_SPEED+i] = point.dot(forward[i]);
        v[SIDE_SPEED+i] = point.dot(left[i]);
        if (fast_dry) {
            const ContactVector offset{hit.x-car_origin.x, hit.y-car_origin.y, hit.z-car_origin.z};
            const double signed_lane = car_lane + double(offset.dot(across_road));
            const double station = car_s + double(offset.x)*double(road_right.z) - double(offset.z)*double(road_right.x);
            v[STATION+i] = station;
            v[LANE+i] = signed_lane;
            v[ROLL_RES+i] = double(float(roll_const * v[WHEEL_LOAD+i]));
            v[DRY_GRIP+i] = dry_grip(cells,int(v[ROWS]),int(v[WIDTH]),
                                     station*v[ROWS_PER_METRE],signed_lane);
            v[GRIP_MUL+i] *= v[DRY_GRIP+i];
        } else if (cells && v[DRY_MASK]>=0 && v[DRY_MASK]<=15 && (int(v[DRY_MASK]) & (1<<i))) {
            v[DRY_GRIP+i] = dry_grip(cells,int(v[ROWS]),int(v[WIDTH]),
                                     v[STATION+i]*v[ROWS_PER_METRE],v[LANE+i]);
            v[GRIP_MUL+i] *= v[DRY_GRIP+i];
        }
    }
    drive_forces(v);
    for (int i=0; i<4; ++i) {
        const auto f = forward[i]*float(v[LONG_SUM+i])+left[i]*float(v[SIDE_SUM+i]);
        double *out = v+WORLD_FORCE+3*i;
        out[0]=f.x; out[1]=f.y; out[2]=f.z;
    }
}
}
