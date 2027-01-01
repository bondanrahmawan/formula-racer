#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>
#include "layout.hpp"

namespace TrackLUT {
constexpr double GD_TAU = 6.2831853071795864769252867666;

inline double fposmod_gd(double x, double y) {
    double value = std::fmod(x, y);
    if ((value < 0.0 && y > 0.0) || (value > 0.0 && y < 0.0)) value += y;
    return value;
}

inline double lerp_angle_gd(double from, double to, double weight) {
    double diff = std::fmod(to - from, GD_TAU);
    double d = std::fmod(2.0 * diff, GD_TAU) - diff;
    return from + d * weight;
}

struct State {
    double length_m = 0.0;
    double step = 8.0;
    double inv_step = 0.125;
    double bank_reach = 0.0;
    double line_limit = 7.2;
    double line_margin = 1.3;
    int n_pts = 0;
    int n_line = 0;
    int n_banks = 0;
    int n_edges = 0;
    int n_folds = 0;
    bool has_profile = false;
    bool has_lift = false;
    std::vector<float> centres;
    std::vector<float> headings;
    std::vector<float> lift;
    std::vector<float> slopes;
    std::vector<float> crown;
    std::vector<float> banks;
    std::vector<float> line;
    std::vector<float> edges;
    std::vector<float> folds;
    int n_plans = 0;
    int plan_offsets[Traffic::CAPACITY]{};
    int plan_sizes[Traffic::CAPACITY]{};
    std::vector<float> plans;

    inline void sample_limits(double t, double &lo, double &hi) const {
        if (n_edges < 2) {
            lo = double(float(-line_limit));
            hi = double(float(line_limit));
            return;
        }
        const int n_seg = n_edges - 1;
        int i = int(t) % n_seg;
        if (i < 0) i += n_seg;
        const float fw = float(t - std::floor(t));
        const float x0 = edges[i * 2], y0 = edges[i * 2 + 1];
        const float x1 = edges[(i + 1) * 2], y1 = edges[(i + 1) * 2 + 1];
        const float lx = x0 + (x1 - x0) * fw;
        const float ly = y0 + (y1 - y0) * fw;
        const float m = float(line_margin);
        lo = double(float(lx + m));
        hi = double(float(ly - m));
    }

    inline double sample_plan(int c, double st) const {
        const int sz = plan_sizes[c];
        if (sz < 1 || length_m <= 0.0 || step <= 0.0) return 0.0;
        const double t = fposmod_gd(st, length_m) / step;
        int i = int(t) % sz;
        if (i < 0) i += sz;
        const int off = plan_offsets[c];
        const float v0 = plans[off + i];
        const float v1 = plans[off + ((i + 1) % sz)];
        return double(v0) + (double(v1) - double(v0)) * (t - std::floor(t));
    }

    inline void road_point(double st, double lane, float &px, float &py, float &pz) const {
        const int n_seg = n_pts - 1;
        const double s_mod = fposmod_gd(st, length_m);
        const double t = s_mod / step;
        int i = int(t);
        if (i < 0) i = 0;
        else if (i >= n_seg) i = n_seg - 1;
        const double w = t - double(i);
        const float fw = float(w);
        const float *p0 = &centres[i * 3];
        const float *p1 = &centres[(i + 1) * 3];
        px = p0[0] + (p1[0] - p0[0]) * fw;
        py = p0[1] + (p1[1] - p0[1]) * fw;
        pz = p0[2] + (p1[2] - p0[2]) * fw;
        if (lane != 0.0) {
            const double h = lerp_angle_gd(double(headings[i]), double(headings[i + 1]), w);
            const float fl = float(lane);
            px = float(px + float(std::cos(h)) * fl);
            pz = float(pz + float(std::sin(h)) * fl);
        }
        if (has_profile) {
            if (has_lift) {
                const double l0 = double(lift[i]);
                const double l1 = double(lift[i + 1]);
                py = float(double(py) + (l0 + (l1 - l0) * w));
            }
            const double s0 = double(slopes[i]);
            const double s1 = double(slopes[i + 1]);
            const double slope = s0 + (s1 - s0) * w;
            const double a0 = std::abs(s0);
            const double a1 = std::abs(s1);
            const double rise = a0 + (a1 - a0) * w;
            py = float(double(py) + slope * std::clamp(lane, -bank_reach, bank_reach) + rise * bank_reach);
            const double c0 = double(crown[i]);
            const double c1 = double(crown[i + 1]);
            const double cr = c0 + (c1 - c0) * w;
            py = float(double(py) + cr * std::max(bank_reach - std::abs(lane), 0.0));
            if (lane != 0.0 && n_folds >= n_pts) {
                const float fx0 = folds[i * 2], fy0 = folds[i * 2 + 1];
                const float fx1 = folds[(i + 1) * 2], fy1 = folds[(i + 1) * 2 + 1];
                const float fx = fx0 + (fx1 - fx0) * fw;
                const float fy = fy0 + (fy1 - fy0) * fw;
                const double fv = double(lane < 0.0 ? fx : fy);
                py = float(double(py) + fv * std::max(0.0, 1.0 - std::abs(std::abs(lane) / (bank_reach * 0.5) - 1.0)));
            }
        } else if (n_banks > 0) {
            const double b0 = double(banks[i % n_banks]);
            const double b1 = double(banks[(i + 1) % n_banks]);
            const double slope = std::tan(b0 + (b1 - b0) * w);
            py = float(double(py) + slope * std::clamp(lane, -bank_reach, bank_reach) + std::abs(slope) * bank_reach);
        }
    }
};

inline State &state() {
    static State s;
    return s;
}

inline bool build(const double *hdr, const float *data, int data_len) {
    State &s = state();
    s.centres.clear();
    s.headings.clear();
    s.lift.clear();
    s.slopes.clear();
    s.crown.clear();
    s.banks.clear();
    s.line.clear();
    s.edges.clear();
    s.folds.clear();
    s.n_plans = 0;
    s.plans.clear();
    for (int c = 0; c < Traffic::CAPACITY; ++c) {
        s.plan_offsets[c] = 0;
        s.plan_sizes[c] = 0;
    }
    s.n_pts = 0;
    s.n_line = 0;
    s.n_banks = 0;
    s.n_edges = 0;
    s.n_folds = 0;
    s.has_profile = false;
    s.has_lift = false;

    const double length_m = hdr[0];
    const double step = hdr[1];
    const double bank_reach = hdr[2];
    const int n_pts = int(hdr[3]);
    const int n_lift = int(hdr[4]);
    const int n_slopes = int(hdr[5]);
    const int n_crown = int(hdr[6]);
    const int n_banks = int(hdr[7]);
    const int n_line = int(hdr[8]);
    const int n_edges = int(hdr[9]);
    const int n_folds = int(hdr[10]);
    const double line_limit = hdr[11];
    const double line_margin = hdr[12];
    if (length_m <= 0.0 || step <= 0.0 || n_pts < 2 || n_line < 1) return false;
    if (n_lift < 0 || n_slopes < 0 || n_crown < 0 || n_banks < 0 || n_edges < 0 || n_folds < 0) return false;
    const int64_t need = int64_t(n_pts) * 4 + int64_t(n_lift) + int64_t(n_slopes) +
                         int64_t(n_crown) + int64_t(n_banks) + int64_t(n_line) +
                         int64_t(n_edges) * 2 + int64_t(n_folds) * 2;
    if (need > int64_t(data_len)) return false;
    if ((n_slopes > 0 && n_slopes < n_pts) || (n_crown > 0 && n_crown < n_pts) ||
        (n_lift > 0 && n_lift < n_pts) || (n_folds > 0 && n_folds < n_pts)) return false;

    s.length_m = length_m;
    s.step = step;
    s.inv_step = 1.0 / step;
    s.bank_reach = bank_reach;
    s.line_limit = line_limit;
    s.line_margin = line_margin;
    s.n_pts = n_pts;
    s.n_line = n_line;
    s.n_banks = n_banks;
    s.n_edges = n_edges;
    s.n_folds = n_folds;
    s.has_profile = (n_slopes >= n_pts && n_crown >= n_pts);
    s.has_lift = s.has_profile && (n_lift >= n_pts);

    const float *p = data;
    s.centres.assign(p, p + n_pts * 3); p += n_pts * 3;
    s.headings.assign(p, p + n_pts); p += n_pts;
    if (n_lift > 0) { s.lift.assign(p, p + n_lift); p += n_lift; }
    if (n_slopes > 0) { s.slopes.assign(p, p + n_slopes); p += n_slopes; }
    if (n_crown > 0) { s.crown.assign(p, p + n_crown); p += n_crown; }
    if (n_banks > 0) { s.banks.assign(p, p + n_banks); p += n_banks; }
    s.line.assign(p, p + n_line); p += n_line;
    if (n_edges > 0) { s.edges.assign(p, p + n_edges * 2); p += n_edges * 2; }
    if (n_folds > 0) { s.folds.assign(p, p + n_folds * 2); }
    return true;
}

inline bool build_plans(const double *hdr, const float *data, int data_len) {
    State &s = state();
    s.n_plans = 0;
    s.plans.clear();
    for (int c = 0; c < Traffic::CAPACITY; ++c) {
        s.plan_offsets[c] = 0;
        s.plan_sizes[c] = 0;
    }
    const int count = int(hdr[0]);
    const int total = int(hdr[1]);
    if (count < 1 || count > Traffic::CAPACITY || total < 0 || total > data_len) return false;
    int64_t sum = 0;
    for (int c = 0; c < count; ++c) {
        const int sz = int(hdr[2 + c]);
        if (sz < 0) return false;
        s.plan_offsets[c] = int(sum);
        s.plan_sizes[c] = sz;
        sum += sz;
    }
    if (sum != int64_t(total)) {
        for (int c = 0; c < Traffic::CAPACITY; ++c) {
            s.plan_offsets[c] = 0;
            s.plan_sizes[c] = 0;
        }
        return false;
    }
    if (total > 0) s.plans.assign(data, data + total);
    s.n_plans = count;
    return true;
}

inline void solve_frames(double *v) {
    using namespace TrackFrame;
    const State &s = state();
    if (s.n_pts < 2 || !(v[COUNT] >= 1 && v[COUNT] <= Traffic::CAPACITY)) return;
    const int count = int(v[COUNT]);
    const int n_seg = s.n_pts - 1;
    for (int c = 0; c < count; ++c) {
        const double st = v[S + c];
        const double s_mod = fposmod_gd(st, s.length_m);
        const double t = s_mod / s.step;
        int i = int(t);
        if (i < 0) i = 0;
        else if (i >= n_seg) i = n_seg - 1;
        const double w = t - double(i);
        const float fw = float(w);

        const float h0 = s.headings[i];
        const float h1 = s.headings[i + 1];
        const double h = lerp_angle_gd(double(h0), double(h1), w);

        const float *p0 = &s.centres[i * 3];
        const float *p1 = &s.centres[(i + 1) * 3];
        float ox = p0[0] + (p1[0] - p0[0]) * fw;
        float oy = p0[1] + (p1[1] - p0[1]) * fw;
        float oz = p0[2] + (p1[2] - p0[2]) * fw;

        // Match GDScript: (origin + Vector3(cos(h), 0, sin(h)) - origin).normalized() in float.
        const float ch = float(std::cos(h));
        const float sh = float(std::sin(h));
        float rx = (ox + ch) - ox;
        float rz = (oz + sh) - oz;
        const float rlen = std::sqrt(rx * rx + rz * rz);
        if (rlen > 0.0f) { rx /= rlen; rz /= rlen; }

        // _road_height(origin, 0.0, t, i)
        if (s.has_profile) {
            if (s.has_lift) {
                const double l0 = double(s.lift[i]);
                const double l1 = double(s.lift[i + 1]);
                oy = float(double(oy) + (l0 + (l1 - l0) * w));
            }
            const double a0 = std::abs(double(s.slopes[i]));
            const double a1 = std::abs(double(s.slopes[i + 1]));
            const double rise = a0 + (a1 - a0) * w;
            oy = float(double(oy) + rise * s.bank_reach);
            const double c0 = double(s.crown[i]);
            const double c1 = double(s.crown[i + 1]);
            const double cr = c0 + (c1 - c0) * w;
            oy = float(double(oy) + cr * s.bank_reach);
        } else if (s.n_banks > 0) {
            const double b0 = double(s.banks[i % s.n_banks]);
            const double b1 = double(s.banks[(i + 1) % s.n_banks]);
            const double slope = std::tan(b0 + (b1 - b0) * w);
            oy = float(double(oy) + std::abs(slope) * s.bank_reach);
        }

        const float px = float(v[X + c]);
        const float pz = float(v[Z + c]);
        const float dx = px - ox;
        const float dz = pz - oz;
        const float lane = dx * rx + dz * rz;
        const float dist_sq = dx * dx + dz * dz;

        const double lut_t = s_mod * s.inv_step;
        const int step_i = int(std::floor(lut_t)) % n_seg;
        const int li = step_i % s.n_line;
        const float lv0 = s.line[li];
        const float lv1 = s.line[(li + 1) % s.n_line];
        const double line_lane = double(lv0) + (double(lv1) - double(lv0)) * (lut_t - std::floor(lut_t));

        v[CX + c] = double(ox);
        v[CY + c] = double(oy);
        v[CZ + c] = double(oz);
        v[RX + c] = double(rx);
        v[RY + c] = 0.0;
        v[RZ + c] = double(rz);
        v[LANE + c] = double(lane);
        v[LINE_LANE + c] = line_lane;
        v[DIST_SQ + c] = double(dist_sq);
        v[LUT_T + c] = lut_t;
        v[STEP_I + c] = double(step_i);

        double here_lo = 0.0, here_hi = 0.0;
        s.sample_limits(t, here_lo, here_hi);
        const double spd = v[SPEED + c];
        const double lookahead = std::clamp(5.0 + spd * 0.37, 6.0, 30.0);
        const double ahead_t = fposmod_gd(st + lookahead, s.length_m) / s.step;
        double ahead_lo = 0.0, ahead_hi = 0.0;
        s.sample_limits(ahead_t, ahead_lo, ahead_hi);
        v[HERE_LOW + c] = here_lo;
        v[HERE_HIGH + c] = here_hi;
        v[AHEAD_T + c] = ahead_t;
        v[AHEAD_LOW + c] = ahead_lo;
        v[AHEAD_HIGH + c] = ahead_hi;
        if (c < s.n_plans && s.plan_sizes[c] > 0) {
            v[PLANNED + c] = s.sample_plan(c, st + spd * v[PREVIEW + c]);
            v[BRAKE_120 + c] = s.sample_plan(c, st + 120.0);
        } else {
            v[PLANNED + c] = 0.0;
            v[BRAKE_120 + c] = 0.0;
        }
    }
}
}
