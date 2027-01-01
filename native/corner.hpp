#pragma once
#include <algorithm>
#include <cmath>
#include "layout.hpp"

namespace Corner {
// Car.axle_cornering for the two speeds used in a single driver decision.
// GDScript stores the weights and limits in Vector2, even on the scalar path.
inline void solve(double *v, double speed, double *limits) {
    const double mass = v[MASS], g = v[GRAVITY], lean = v[LEAN];
    const double drag_shift = (v[LINEAR]*speed+v[DRAG])*v[HEIGHT]/v[BASE];
    double excess = 0;
    for (int axle=0; axle<2; ++axle) {
        const double m = mass*float(axle ? 1.-v[FRONT] : v[FRONT]);
        const double load = m*g+v[DOWN_F+axle]+(axle ? drag_shift : -drag_shift);
        const double bias = v[GRIP]*v[GRIP_F+axle]*(axle ? v[REAR_BIAS] : 1.);
        const auto tyre_force = [&](double weight) {
            return bias*std::clamp(1.-v[SENSITIVITY]*(weight/v[NOMINAL]-1.),0.6,1.2)*weight;
        };
        double accel = bias*load/m, force = 0;
        for (int pass=0; pass<3; ++pass) {
            const double shift = mass*accel*v[HEIGHT]/v[TRACK_F+axle]*v[ROLL_F+axle];
            const double inner = tyre_force(std::max(0.,load*0.5-shift));
            const double outer = tyre_force(std::max(0.,load*0.5+shift));
            force = inner+outer;
            accel = force/m;
            if (!axle && pass==2) excess = (outer-inner)/std::max(force,1.);
        }
        const double friction = force/std::max(load,1.);
        const double aero = friction*(load-m*g)/m;
        limits[axle] = float(lean<0.1 ? friction*g+aero :
            (friction*g*std::cos(lean)+g*std::sin(lean)+aero)/
            std::max(std::cos(lean)-friction*std::sin(lean),0.5));
    }
    const double low = std::min(limits[0],limits[1]);
    const double use = std::clamp(low/std::max(limits[1],0.1),0.,1.);
    const double slip = (1.-std::sqrt(1.-use))*v[PEAK];
    const double turn = v[BASE]*low/std::max(speed*speed,1.);
    const double lock = std::clamp(v[STEER]*v[PEAK]+turn-slip,0.,0.45);
    limits[0] = float(limits[0]*(std::cos(lock)-excess*std::sin(lock)*v[TRACK_F]*0.5/
        (v[BASE]*(1.-v[FRONT]))));
}

inline void pair(double *v) {
    solve(v,v[AIM_SPEED],v+AIM_F);
    solve(v,v[DRIVE_SPEED],v+DRIVE_F);
}
}
