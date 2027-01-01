#pragma once
#include <algorithm>
#include <cmath>
#include <limits>
#include "layout.hpp"

namespace GridProjection {
// Same local search, first-on-tie rule and Vector2 rounding as Track.progress.
// The last point closes the circuit. Stations themselves stay unwrapped.
inline void solve(double *v, const float *points, int length) {
    if (length<4 || !(v[COUNT]>=1 && v[COUNT]<=Traffic::CAPACITY && v[STEP]>0)) return;
    const int count = length/2-1;
    for (int car=0; car<int(v[COUNT]); ++car) {
        const double previous = v[PREVIOUS+car];
        const double center = std::floor(previous/v[STEP]);
        v[RESULT+car] = previous;
        if (!(std::abs(center)<2147483640)) continue;
        const int mid = int(center);
        const float x = float(v[X+car]), z = float(v[Z+car]);
        for (int reach : {2,6}) {
            double best = std::numeric_limits<double>::infinity();
            int nearest = mid;
            for (int raw=mid-reach; raw<=mid+reach; ++raw) {
                int i = raw%count;
                if (i<0) i += count;
                const float *p = points+2*i;
                const float dx = p[2]-p[0], dz = p[3]-p[1];
                const double dot = (x-p[0])*dx+(z-p[1])*dz;
                const double f = std::clamp(dot/(dx*dx+dz*dz),0.,1.);
                const float ex = x-(p[0]+dx*float(f)), ez = z-(p[1]+dz*float(f));
                const double d = ex*ex+ez*ez;
                if (d<best) {
                    best = d;
                    nearest = raw;
                    v[RESULT+car] = (raw+f)*v[STEP];
                }
            }
            if (best<64 && std::abs(nearest-mid)<reach) break;
        }
    }
}
}

namespace Traffic {
// Match Godot's single-precision Vector3 operations and double station arithmetic.
struct Vec {
    float x, y, z;
    Vec operator-(Vec b) const { return {x-b.x, y-b.y, z-b.z}; }
    float dot(Vec b) const { return x*b.x + y*b.y + z*b.z; }
};
inline Vec read(const double *p) { return {float(p[0]), float(p[1]), float(p[2])}; }
inline double unit(double x) { return std::clamp(x, 0., 1.); }
inline double wrap(double x, double lap) {
    const double half = lap*.5;
    return x < -half || x >= half ? x - lap*std::floor((x+half)/lap) : x;
}
inline void air(double *v, int i, int j, Vec rel) {
    if (v[SPEED+i] < 10 || !v[ACTIVE+j]) return;
    const double s = wrap(double(float(v[STATION+j]))-float(v[STATION+i]), v[LAP]);
    if (s <= 0 || s > v[RANGE_M]+5) return;
    const auto forward = read(v+FRONT+3*i);
    const double ahead = rel.dot(forward);
    if (ahead <= 0 || ahead >= v[RANGE_M]) return;
    const double side = std::abs(rel.dot(read(v+LEFT+3*i)));
    if (side >= v[EDGE]) return;
    const double t = unit(read(v+VELOCITY+3*j).dot(forward)/10.);
    const float flow = float(t*t*(3.-2.*t));
    const float across = float(unit((v[EDGE]-side)/(v[EDGE]-v[WIDTH])));
    auto share = [&](double strength, double range) {
        return double(float(strength*unit((range-ahead)/(range-v[NEAR_M])))*across*flow);
    };
    v[TOW+i] = std::max(v[TOW+i], share(v[DRAG],v[RANGE_M]));
    v[WAKE+i] = std::max(v[WAKE+i], share(v[DOWN],v[WAKE_RANGE]));
}
inline void solve(double *v) {
    if (!(v[COUNT] >= 1 && v[COUNT] <= CAPACITY && v[LAP] > 0)) return;
    const int n = int(v[COUNT]);
    int used[CAPACITY]{};
    for (int i=0; i<n; ++i) v[TOW+i] = v[WAKE+i] = 0;
    // Keep all potential rejoin candidates. Visibility and driver state can
    // change while the commands are applied, so those checks stay live.
    auto add = [&](int i, int j, double gap, double close) {
        if (gap <= -95 || gap > 150) return;
        const int k = i*n+used[i]++;
        v[INDEX+k] = j;
        v[GAP+k] = gap;
        v[CLOSE+k] = close;
    };
    for (int i=0; i<n; ++i) {
        const Vec pos = read(v+POS+3*i);
        for (int j=i+1; j<n; ++j) {
            const double gap = wrap(v[STATION+j]-v[STATION+i], v[LAP]);
            if (std::abs(gap) > std::max(150., v[RANGE_M]+6)) continue;
            const Vec other = read(v+POS+3*j);
            const Vec rel = other-pos;
            double close = gap;
            if (std::abs(gap) < 40)
                close = std::copysign(std::min(std::abs(gap),double(std::sqrt(rel.dot(rel)))),gap);
            add(i,j,gap,close);
            add(j,i,-gap,-close);
            if (std::abs(gap) > v[RANGE_M]+6) continue;
            if (gap >= -1) air(v,i,j,rel);
            if (gap <= 1) air(v,j,i,pos-other);
        }
        v[NEIGHBORS+i] = used[i];
    }
}

// Green-flag rivals. Race.rival_input still owns intent, passing and recovery.
// Keep the nearest blocker separate so a successful pass can change its cap.
// Reads the immutable Traffic snapshot in place and writes only the compact Scan buffer.
inline void scan(double *out, const double *snap, const float *line, int length) {
    if (!(snap[COUNT]>=1 && snap[COUNT]<=CAPACITY && out[Scan::DRIVER]>=0 && out[Scan::DRIVER]<snap[COUNT])) return;
    const int n = int(snap[COUNT]), i = int(out[Scan::DRIVER]);
    if (!(i<n && snap[NEIGHBORS+i]>=0 && snap[NEIGHBORS+i]<=n)) return;
    const double inf = std::numeric_limits<double>::infinity();
    out[Scan::THREAT] = out[Scan::PURSUIT] = out[Scan::OVERLAP] = out[Scan::CROWD] = out[Scan::BESIDE_COUNT] = 0;
    out[Scan::NEAREST] = out[Scan::HOLD] = out[Scan::PASS_HOLD] = inf;
    out[Scan::BLOCKER] = -1;
    int follow[CAPACITY], used = 0, beside = 0;
    const double speed = snap[SPEED+i], lane = snap[LANE+i];
    for (int k=i*n; k<i*n+int(snap[NEIGHBORS+i]); ++k) {
        if (!(snap[INDEX+k]>=0 && snap[INDEX+k]<n)) return;
        const int j = int(snap[INDEX+k]);
        const double along = snap[GAP+k], gap = snap[CLOSE+k];
        if (along<=-40) continue;
        const int flags = int(snap[FLAGS+j]);
        if ((flags & 1) == 0) continue;
        const bool pit0 = (flags & 2) != 0;
        const bool racing = (flags & 4) != 0;
        if (std::abs(along)<11) out[Scan::BESIDE+beside++] = j;
        if (n>6 && std::abs(gap)<22) ++out[Scan::CROWD];
        const double other = snap[LANE+j], apart = other-lane, delta = std::abs(apart);
        const double pace = snap[SPEED+j];
        if (pit0 && racing && gap < -5 && delta<5 && pace>15) {
            const double t = unit((-gap/pace-0.20)/(0.78-0.20));
            out[Scan::PURSUIT] = std::max(out[Scan::PURSUIT],1.-t*t*(3.-2.*t));
        }
        if (std::abs(gap)<8) {
            out[Scan::OVERLAP] = 1;
            const double drift = snap[DRIFT+j];
            const double approach = (snap[DRIFT+i]-drift)*((apart>0)-(apart<0));
            if (delta-std::max(0.,approach)<out[Scan::ROOM]+0.2) {
                if (delta>0.1 ? apart<0 : i>j)
                    out[Scan::LOW] = std::max(out[Scan::LOW],std::max(other,other+drift)+out[Scan::ROOM]);
                else
                    out[Scan::HIGH] = std::min(out[Scan::HIGH],std::min(other,other+drift)-out[Scan::ROOM]);
                if (pit0 && out[Scan::TURN]>snap[YIELD_ANGLE] && gap>0.5)
                    out[Scan::TARGET] = std::min(out[Scan::TARGET],std::max(pace-snap[YIELD_MARGIN],snap[YIELD_SPEED]));
            }
        }
        if (gap < -8 && -gap<out[Scan::DEFEND] && pace>speed+0.5) out[Scan::THREAT] = 1;
        if (gap<=0) continue;
        bool blocked = delta<out[Scan::FOLLOW_WIDTH];
        if (!blocked && gap>7.5) {
            const double t = snap[LINE_T+j];
            if (!(t>=0 && t<=2147483647)) return;
            const int a = int(t)%length;
            const double from = line[a], to = line[(a+1)%length];
            blocked = std::abs(other-(from+(to-from)*(t-std::floor(t)))-out[Scan::BIAS])<out[Scan::FOLLOW_WIDTH];
        }
        const bool converging = pit0 && out[Scan::HAIRPIN] && gap>snap[BODY_LENGTH] && gap<22 &&
            gap-delta*out[Scan::TURN]<out[Scan::ROOM]+snap[BODY_LENGTH];
        if (blocked || converging) follow[used++] = k;
        if (gap<out[Scan::NEAREST] && (blocked || (j==out[Scan::PASSING] && delta<4.5))) {
            out[Scan::NEAREST] = gap;
            out[Scan::BLOCKER] = j;
        }
    }
    out[Scan::BESIDE_COUNT] = beside;
    const double spacing = 7.+((out[Scan::CROWD]>=3 ? 12. : 8.)/out[Scan::GRIP]-7.)*unit(speed/15.);
    for (int m=0; m<used; ++m) {
        const int k = follow[m], j = int(snap[INDEX+k]);
        const double gap = snap[CLOSE+k], r = out[Scan::REACTION], pace = snap[SPEED+j];
        const double hold = std::max(0.,std::sqrt(std::max(0.,r*r+pace*pace+2.*out[Scan::DECEL]*(gap-spacing)))-r);
        out[Scan::HOLD] = std::min(out[Scan::HOLD],hold);
        out[Scan::PASS_HOLD] = std::min(out[Scan::PASS_HOLD],j==out[Scan::BLOCKER] && gap>6.5 ? std::max(hold,5.) : hold);
    }
}

// The traffic snapshot is read in grid order, after each earlier driver has
// updated its speed. Interpolate the original float samples in double precision.
inline void plan(double *v, const double *snap, const float *line, int length) {
    if (!(snap[COUNT]>=1 && snap[COUNT]<=CAPACITY && v[Scan::DRIVER]>=0 &&
          v[Scan::DRIVER]<snap[COUNT])) return;
    const int i = int(v[Scan::DRIVER]);
    const double speed = snap[SPEED+i], turn = v[Scan::TURN];
    const auto sample = [&](double t) {
        if (!(t>=0 && t<=2147483647)) return 0.;
        const int a = int(t)%length;
        const double from = line[a], to = line[(a+1)%length];
        return from+(to-from)*(t-std::floor(t));
    };
    v[Scan::HERE_LINE] = sample(snap[LINE_T+i]);
    v[Scan::AHEAD_LINE] = sample(v[Scan::AHEAD_T]);
    v[Scan::FOLLOW_WIDTH] = v[Scan::APART]+(v[Scan::BENDS]-v[Scan::APART])*unit(turn/0.3);
    v[Scan::HAIRPIN] = turn>0.55 && (v[Scan::WET]>0.05 || speed<v[Scan::HAIRPIN_SPEED]);
    v[Scan::ROOM] = 3.4/std::sqrt(v[Scan::GRIP])+0.5*std::min(turn,2.);
    v[Scan::DECEL] = (v[Scan::BRAKING]+v[Scan::AERO]*speed*speed)*v[Scan::GRIP];
    v[Scan::REACTION] = v[Scan::DECEL]*v[Scan::SECONDS];
    scan(v,snap,line,length);
}
}
