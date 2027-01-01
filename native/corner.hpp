#pragma once
#include <algorithm>
#include <cmath>
#include "layout.hpp"
#include "track_lut.hpp"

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

inline void aim_pair(double *v) {
    float ax = 0.0f, ay = 0.0f, az = 0.0f;
    const auto &tr = TrackLUT::state();
    if (tr.n_pts >= 2) tr.road_point(v[AIM_S], v[AIM_LANE], ax, ay, az);
    const float r00 = float(v[BX_X]), r01 = float(v[BY_X]), r02 = float(v[BZ_X]);
    const float r10 = float(v[BX_Y]), r11 = float(v[BY_Y]), r12 = float(v[BZ_Y]);
    const float r20 = float(v[BX_Z]), r21 = float(v[BY_Z]), r22 = float(v[BZ_Z]);
    const float co0 = r11 * r22 - r12 * r21;
    const float co1 = r12 * r20 - r10 * r22;
    const float co2 = r10 * r21 - r11 * r20;
    const float det = r00 * co0 + r01 * co1 + r02 * co2;
    float lx = 0.0f, lz = 0.0f;
    if (det != 0.0f) {
        const float inv_det = 1.0f / det;
        const float i00 = co0 * inv_det;
        const float i01 = (r02 * r21 - r01 * r22) * inv_det;
        const float i02 = (r01 * r12 - r02 * r11) * inv_det;
        const float i20 = co2 * inv_det;
        const float i21 = (r01 * r20 - r00 * r21) * inv_det;
        const float i22 = (r00 * r11 - r01 * r10) * inv_det;
        const float ox = float(v[POS_X]), oy = float(v[POS_Y]), oz = float(v[POS_Z]);
        const float inv_ox = i00 * (-ox) + i01 * (-oy) + i02 * (-oz);
        const float inv_oz = i20 * (-ox) + i21 * (-oy) + i22 * (-oz);
        lx = (i00 * ax + i01 * ay + i02 * az) + inv_ox;
        lz = (i20 * ax + i21 * ay + i22 * az) + inv_oz;
    }
    v[AIM_ERROR] = std::atan2(-double(lx), double(lz));
    pair(v);
}
}
