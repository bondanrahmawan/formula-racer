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
}
