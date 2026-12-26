#pragma once
#include <algorithm>
#include <cmath>
#include "layout.hpp"

// Match the PackedFloat32Array and Vector2/3/4 stores in car.gd.
// Intermediate calculations in GDScript are double precision.
namespace Suspension {
inline void solve(double *v) {
    for (int i = 0; i < 4; ++i) {
        if (v[DISTANCE+i] < 0) {
            v[LENGTH+i] = float(v[REST]);
            v[LOAD+i] = 0;
            continue;
        }
        const double length = float(std::max(0.0, v[DISTANCE+i] - v[RADIUS]));
        v[LENGTH+i] = length;
        const double closing = (v[PREVIOUS+i] - length) / v[DT];
        const double t = std::clamp((closing - 0.35) / (2.6 - 0.35), 0.0, 1.0);
        v[BUMP] = std::max(v[BUMP], t*t*(3.0 - 2.0*t));
        double force = v[i < 2 ? FRONT : REAR] * (v[REST] - length)
                     + closing * v[closing > 0 ? COMPRESSION : REBOUND];
        if (length < v[STOP_LENGTH]) force += v[STOP_RATE] * (v[STOP_LENGTH] - length);
        v[LOAD+i] = float(force);
    }
    for (int i : {0, 2}) {
        if (v[DISTANCE+i] < 0 || v[DISTANCE+i+1] < 0) continue;
        const double roll = (v[LENGTH+i] - v[LENGTH+i+1]) * v[i == 0 ? FRONT_ROLL : REAR_ROLL];
        v[LOAD+i] = float(v[LOAD+i] - roll);
        v[LOAD+i+1] = float(v[LOAD+i+1] + roll);
    }
    for (int i = 0; i < 4; ++i) v[LOAD+i] = std::max(0.0, v[LOAD+i]);
}
}

namespace Tyre {
inline double toward_zero(double spin, double delta) {
    return std::abs(spin) <= delta ? 0.0 : spin - std::copysign(delta, spin);
}
inline double grip(double slip, double sliding) {
    if (slip <= 1) return slip * (2.0 - slip);
    return sliding + (1.0 - sliding) * std::exp(-(slip - 1.0)*2.0);
}

// One substep across all wheels. Engine and hybrid control see the updated
// rear spin and slip before they supply the next axle torque.
inline void solve(double *v) {
    const double h = v[DT], radius = v[RADIUS], ratio = v[PEAK_RATIO];
    const double limit = std::abs(v[AXLE])*0.4 + 60.0;
    const double lock = std::clamp(v[LOCKING]*(v[SPIN+2] - v[SPIN+3])*0.5, -limit, limit);
    v[REAR_SLIDE] = 0;
    for (int i = 0; i < 4; ++i) {
        const double drive = i < 2 ? 0.0 : v[AXLE]*0.5 + (i == 2 ? -lock : lock);
        const double previous = v[SPIN+i];
        double brake = v[i == 0 ? LEFT_BRAKE : i == 1 ? RIGHT_BRAKE : REAR_BRAKE];
        if (brake != 0) {
            if (v[SLIP+i] < -ratio*1.3) brake *= v[ABS_FACTOR];
            v[DISC_WORK] += brake*std::abs(previous)*h;
        }
        if (v[SURFACE+i] < 0) {
            const double inertia = v[i < 2 ? WHEEL_INERTIA : REAR_INERTIA];
            v[SPIN+i] = float(toward_zero(previous + h*drive/inertia, h*(brake+5.0)/inertia));
            v[SLIP+i] = float((v[SPIN+i]*radius - v[SPEED])/v[AIR_REFERENCE]);
            continue;
        }
        const double ref = v[REFERENCE+i], longitudinal = v[LONG_SPEED+i];
        const double lateral = v[LATERAL+i], peak = v[PEAK+i];
        double sx = ((previous*radius - longitudinal)/ref)/ratio;
        double combined = std::sqrt(sx*sx + lateral*lateral);
        const double predicted = combined < 0.000001 ? 0.0 :
            float(peak*grip(combined, v[SLIDING])*sx/combined);
        const double rolling = v[ROLLING+i]*((previous > 0) - (previous < 0));
        const double effective = v[INERTIA+i];
        const double free_spin = previous + h*(drive - predicted*radius - rolling)/effective;
        v[SPIN+i] = float(brake == 0 ? free_spin : toward_zero(free_spin, h*brake/effective));
        v[SLIP+i] = float((v[SPIN+i]*radius - longitudinal)/ref);
        sx = v[SLIP+i]/ratio;
        combined = std::sqrt(sx*sx + lateral*lateral);
        v[SLIDE+i] = 0;
        if (combined < 0.000001) continue;
        const double total = peak*grip(combined, v[SLIDING]);
        v[LONG_SUM+i] = float(v[LONG_SUM+i] + float(total*sx/combined));
        v[SIDE_SUM+i] = float(v[SIDE_SUM+i] + float(-total*lateral/combined));
        const double slide = float(combined);
        v[SLIDE+i] = slide;
        v[MOST_SLIP] = std::max(v[MOST_SLIP], slide);
        if (v[SURFACE+i] < v[GRASS]) v[HARD_SLIP] = std::max(v[HARD_SLIP], slide);
        if (i >= 2) v[REAR_SLIDE] = std::max(v[REAR_SLIDE], slide);
    }
}
}
