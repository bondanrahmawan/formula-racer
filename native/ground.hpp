#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <limits>
#include <vector>
#include "layout.hpp"

namespace Ground {
struct Box {
    float minx, miny, minz;
    float maxx, maxy, maxz;
};

struct Tri {
    float ax, ay, az;
    float e1x, e1y, e1z;
    float e2x, e2y, e2z;
    float nx, ny, nz;
    float miny, maxy;
};

struct State {
    std::vector<Box> boxes;
    std::vector<Tri> tris;
    std::vector<uint32_t> cell_offset;
    std::vector<uint32_t> cell_tris;
    float origin_x = 0.0f;
    float origin_z = 0.0f;
    float inv_cell = 0.25f;
    int cols = 0;
    int rows = 0;
};

inline State &state() {
    static State s;
    return s;
}

inline void build(const float *tri_data, int tri_floats, const float *box_data, int box_floats) {
    State &s = state();
    s.boxes.clear();
    s.tris.clear();
    s.cell_offset.clear();
    s.cell_tris.clear();
    s.cols = 0;
    s.rows = 0;

    const int box_count = box_floats / 6;
    s.boxes.reserve(box_count);
    for (int i = 0; i < box_count; ++i) {
        const float *b = box_data + i * 6;
        s.boxes.push_back({b[0], b[1], b[2], b[3], b[4], b[5]});
    }

    const int tri_count = tri_floats / 9;
    if (tri_count <= 0) return;

    float minx = std::numeric_limits<float>::infinity();
    float minz = std::numeric_limits<float>::infinity();
    float maxx = -std::numeric_limits<float>::infinity();
    float maxz = -std::numeric_limits<float>::infinity();

    struct TriXZ { float minx, minz, maxx, maxz; };
    std::vector<TriXZ> bounds;
    bounds.reserve(tri_count);
    s.tris.reserve(tri_count);

    for (int i = 0; i < tri_count; ++i) {
        const float *p = tri_data + i * 9;
        const float ax = p[0], ay = p[1], az = p[2];
        const float bx = p[3], by = p[4], bz = p[5];
        const float cx = p[6], cy = p[7], cz = p[8];
        const float e1x = bx - ax, e1y = by - ay, e1z = bz - az;
        const float e2x = cx - ax, e2y = cy - ay, e2z = cz - az;
        const float cxp = e1y * e2z - e1z * e2y;
        const float cyp = e1z * e2x - e1x * e2z;
        const float czp = e1x * e2y - e1y * e2x;
        const float len_sq = cxp * cxp + cyp * cyp + czp * czp;
        if (len_sq < 1e-12f) continue;
        // GodotPhysics3D uses (v1-v0)x(v2-v0) or (v2-v0)x(v1-v0); backface flip below picks the side facing the ray.
        const float len = std::sqrt(len_sq);
        const float tminx = std::min(ax, std::min(bx, cx));
        const float tmaxx = std::max(ax, std::max(bx, cx));
        const float tminy = std::min(ay, std::min(by, cy));
        const float tmaxy = std::max(ay, std::max(by, cy));
        const float tminz = std::min(az, std::min(bz, cz));
        const float tmaxz = std::max(az, std::max(bz, cz));
        s.tris.push_back({ax, ay, az, e1x, e1y, e1z, e2x, e2y, e2z, cxp / len, cyp / len, czp / len, tminy, tmaxy});
        bounds.push_back({tminx, tminz, tmaxx, tmaxz});
        minx = std::min(minx, tminx);
        maxx = std::max(maxx, tmaxx);
        minz = std::min(minz, tminz);
        maxz = std::max(maxz, tmaxz);
    }

    if (s.tris.empty()) return;

    float cell = 4.0f;
    float span_x = std::max(1.0f, maxx - minx);
    float span_z = std::max(1.0f, maxz - minz);
    const float max_span = std::max(span_x, span_z);
    if (max_span / cell > 2048.0f) {
        cell = max_span / 2048.0f;
    }
    const float inv_cell = 1.0f / cell;
    s.origin_x = minx;
    s.origin_z = minz;
    s.inv_cell = inv_cell;
    s.cols = std::clamp(int(std::floor(span_x * inv_cell)) + 1, 1, 2048);
    s.rows = std::clamp(int(std::floor(span_z * inv_cell)) + 1, 1, 2048);
    const size_t total_cells = size_t(s.cols) * size_t(s.rows);

    std::vector<uint32_t> counts(total_cells, 0);
    const uint32_t n = uint32_t(s.tris.size());
    for (uint32_t i = 0; i < n; ++i) {
        const auto &b = bounds[i];
        const int x0 = std::clamp(int(std::floor((b.minx - minx) * inv_cell)), 0, s.cols - 1);
        const int x1 = std::clamp(int(std::floor((b.maxx - minx) * inv_cell)), 0, s.cols - 1);
        const int z0 = std::clamp(int(std::floor((b.minz - minz) * inv_cell)), 0, s.rows - 1);
        const int z1 = std::clamp(int(std::floor((b.maxz - minz) * inv_cell)), 0, s.rows - 1);
        for (int z = z0; z <= z1; ++z) {
            const size_t row = size_t(z) * size_t(s.cols);
            for (int x = x0; x <= x1; ++x) ++counts[row + x];
        }
    }

    s.cell_offset.resize(total_cells + 1);
    uint32_t sum = 0;
    for (size_t c = 0; c < total_cells; ++c) {
        s.cell_offset[c] = sum;
        sum += counts[c];
    }
    s.cell_offset[total_cells] = sum;
    s.cell_tris.resize(sum);
    std::vector<uint32_t> cursor(s.cell_offset.begin(), s.cell_offset.end() - 1);

    for (uint32_t i = 0; i < n; ++i) {
        const auto &b = bounds[i];
        const int x0 = std::clamp(int(std::floor((b.minx - minx) * inv_cell)), 0, s.cols - 1);
        const int x1 = std::clamp(int(std::floor((b.maxx - minx) * inv_cell)), 0, s.cols - 1);
        const int z0 = std::clamp(int(std::floor((b.minz - minz) * inv_cell)), 0, s.rows - 1);
        const int z1 = std::clamp(int(std::floor((b.maxz - minz) * inv_cell)), 0, s.rows - 1);
        for (int z = z0; z <= z1; ++z) {
            const size_t row = size_t(z) * size_t(s.cols);
            for (int x = x0; x <= x1; ++x) s.cell_tris[cursor[row + x]++] = i;
        }
    }
}

inline void raycast_grid(double *v) {
    using namespace WheelRays;
    const State &s = state();
    if (!(v[COUNT] >= 1 && v[COUNT] <= Traffic::CAPACITY)) return;
    const int car_count = int(v[COUNT]);
    const float ray_len = float(v[DROP_LEN]);
    const double dt = v[DT];
    const double rest = v[REST];
    const double radius = v[RADIUS];
    const double k_front = v[FRONT];
    const double k_rear = v[REAR];
    const double k_comp = v[COMPRESSION];
    const double k_reb = v[REBOUND];
    const double stop_len = v[STOP_LENGTH];
    const double stop_rate = v[STOP_RATE];
    const double roll_front = v[FRONT_ROLL];
    const double roll_rear = v[REAR_ROLL];

    float mounts[12];
    for (int i = 0; i < 12; ++i) mounts[i] = float(v[MOUNTS + i]);

    for (int c = 0; c < car_count; ++c) {
        if (v[ACTIVE + c] == 0.0) continue;
        const double *p = v + POS + c * 3;
        const double *bxx = v + BASIS_X + c * 3;
        const double *byy = v + BASIS_Y + c * 3;
        const double *bzz = v + BASIS_Z + c * 3;
        const float px = float(p[0]), py = float(p[1]), pz = float(p[2]);
        const float xx = float(bxx[0]), xy = float(bxx[1]), xz = float(bxx[2]);
        const float yx = float(byy[0]), yy = float(byy[1]), yz = float(byy[2]);
        const float zx = float(bzz[0]), zy = float(bzz[1]), zz = float(bzz[2]);
        // Ray direction is -up, unit length.
        const float dx = -yx, dy = -yy, dz = -yz;

        double dists[4];
        double lengths[4];
        double loads[4];
        double bump = v[BUMP_IN + c];

        for (int w = 0; w < 4; ++w) {
            const float mx = mounts[w * 3], my = mounts[w * 3 + 1], mz = mounts[w * 3 + 2];
            const float ox = (xx * mx + yx * my + zx * mz) + px;
            const float oy = (xy * mx + yy * my + zy * mz) + py;
            const float oz = (xz * mx + yz * my + zz * mz) + pz;
            const float ex = ox + dx * ray_len;
            const float ey = oy + dy * ray_len;
            const float ez = oz + dz * ray_len;
            const float rmin_y = std::min(oy, ey) - 1e-4f;
            const float rmax_y = std::max(oy, ey) + 1e-4f;

            bool hit = false;
            float best_t = ray_len;
            float hnx = yx, hny = yy, hnz = yz;

            // Analytical AABB colliders (flat circuits use a single BoxShape3D).
            for (const Box &box : s.boxes) {
                float tmin = 0.0f;
                float tmax = best_t;
                float nax = 0.0f, nay = 1.0f, naz = 0.0f;
                const float orig[3] = {ox, oy, oz};
                const float dir[3] = {dx, dy, dz};
                const float bmin[3] = {box.minx, box.miny, box.minz};
                const float bmax[3] = {box.maxx, box.maxy, box.maxz};
                bool inside = true;
                for (int a = 0; a < 3; ++a) {
                    if (std::fabs(dir[a]) < 1e-8f) {
                        if (orig[a] < bmin[a] || orig[a] > bmax[a]) { inside = false; break; }
                    } else {
                        const float inv = 1.0f / dir[a];
                        float t1 = (bmin[a] - orig[a]) * inv;
                        float t2 = (bmax[a] - orig[a]) * inv;
                        float sgn = -1.0f;
                        if (t1 > t2) { std::swap(t1, t2); sgn = 1.0f; }
                        if (t1 > tmin) {
                            tmin = t1;
                            nax = (a == 0) ? sgn : 0.0f;
                            nay = (a == 1) ? sgn : 0.0f;
                            naz = (a == 2) ? sgn : 0.0f;
                        }
                        tmax = std::min(tmax, t2);
                        if (tmin > tmax) { inside = false; break; }
                    }
                }
                if (inside && tmin >= 0.0f && tmin <= best_t) {
                    best_t = tmin;
                    hit = true;
                    hnx = nax; hny = nay; hnz = naz;
                }
            }

            // Uniform XZ triangle grid.
            if (s.cols > 0 && s.rows > 0) {
                const float rmin_x = std::min(ox, ex);
                const float rmax_x = std::max(ox, ex);
                const float rmin_z = std::min(oz, ez);
                const float rmax_z = std::max(oz, ez);
                if (rmax_x >= s.origin_x && rmax_z >= s.origin_z) {
                    const int x0 = std::clamp(int(std::floor((rmin_x - s.origin_x) * s.inv_cell)), 0, s.cols - 1);
                    const int x1 = std::clamp(int(std::floor((rmax_x - s.origin_x) * s.inv_cell)), 0, s.cols - 1);
                    const int z0 = std::clamp(int(std::floor((rmin_z - s.origin_z) * s.inv_cell)), 0, s.rows - 1);
                    const int z1 = std::clamp(int(std::floor((rmax_z - s.origin_z) * s.inv_cell)), 0, s.rows - 1);
                    for (int z = z0; z <= z1; ++z) {
                        const size_t row = size_t(z) * size_t(s.cols);
                        for (int x = x0; x <= x1; ++x) {
                            const size_t cell = row + x;
                            const uint32_t begin = s.cell_offset[cell];
                            const uint32_t end = s.cell_offset[cell + 1];
                            for (uint32_t k = begin; k < end; ++k) {
                                const Tri &t = s.tris[s.cell_tris[k]];
                                if (t.maxy < rmin_y || t.miny > rmax_y) continue;
                                const float pxv = dy * t.e2z - dz * t.e2y;
                                const float pyv = dz * t.e2x - dx * t.e2z;
                                const float pzv = dx * t.e2y - dy * t.e2x;
                                const float det = t.e1x * pxv + t.e1y * pyv + t.e1z * pzv;
                                if (std::fabs(det) < 1e-7f) continue;
                                const float inv_det = 1.0f / det;
                                const float tx = ox - t.ax, ty = oy - t.ay, tz = oz - t.az;
                                const float u = (tx * pxv + ty * pyv + tz * pzv) * inv_det;
                                if (u < 0.0f || u > 1.0f) continue;
                                const float qx = ty * t.e1z - tz * t.e1y;
                                const float qy = tz * t.e1x - tx * t.e1z;
                                const float qz = tx * t.e1y - ty * t.e1x;
                                const float tv = (dx * qx + dy * qy + dz * qz) * inv_det;
                                if (tv < 0.0f || u + tv > 1.0f) continue;
                                const float dist = (t.e2x * qx + t.e2y * qy + t.e2z * qz) * inv_det;
                                if (dist < 0.0f || dist >= best_t) continue;
                                best_t = dist;
                                hit = true;
                                const float dot_nd = t.nx * dx + t.ny * dy + t.nz * dz;
                                if (dot_nd > 0.0f) { hnx = -t.nx; hny = -t.ny; hnz = -t.nz; }
                                else { hnx = t.nx; hny = t.ny; hnz = t.nz; }
                            }
                        }
                    }
                }
            }

            const int wi = c * 4 + w;
            const int vi = wi * 3;
            if (hit) {
                const float hx = ox + dx * best_t;
                const float hy = oy + dy * best_t;
                const float hz = oz + dz * best_t;
                v[HIT + wi] = 1.0;
                v[CONTACT + vi] = hx;
                v[CONTACT + vi + 1] = hy;
                v[CONTACT + vi + 2] = hz;
                v[NORMAL + vi] = hnx;
                v[NORMAL + vi + 1] = hny;
                v[NORMAL + vi + 2] = hnz;
                const float ddx = ox - hx, ddy = oy - hy, ddz = oz - hz;
                dists[w] = double(std::sqrt(ddx * ddx + ddy * ddy + ddz * ddz));
            } else {
                v[HIT + wi] = 0.0;
                v[CONTACT + vi] = 0.0;
                v[CONTACT + vi + 1] = 0.0;
                v[CONTACT + vi + 2] = 0.0;
                v[NORMAL + vi] = yx;
                v[NORMAL + vi + 1] = yy;
                v[NORMAL + vi + 2] = yz;
                dists[w] = -1.0;
            }
        }

        // Same 4-wheel suspension + anti-roll-bar math as Suspension::solve.
        for (int w = 0; w < 4; ++w) {
            if (dists[w] < 0.0) {
                lengths[w] = float(rest);
                loads[w] = 0.0;
                continue;
            }
            const double length = float(std::max(0.0, dists[w] - radius));
            lengths[w] = length;
            const double prev = v[PREVIOUS + c * 4 + w];
            const double closing = (prev - length) / dt;
            const double t = std::clamp((closing - 0.35) / (2.6 - 0.35), 0.0, 1.0);
            bump = std::max(bump, t * t * (3.0 - 2.0 * t));
            double force = (w < 2 ? k_front : k_rear) * (rest - length)
                         + closing * (closing > 0.0 ? k_comp : k_reb);
            if (length < stop_len) force += stop_rate * (stop_len - length);
            loads[w] = float(force);
        }
        for (int w : {0, 2}) {
            if (dists[w] < 0.0 || dists[w + 1] < 0.0) continue;
            const double roll = (lengths[w] - lengths[w + 1]) * (w == 0 ? roll_front : roll_rear);
            loads[w] = float(loads[w] - roll);
            loads[w + 1] = float(loads[w + 1] + roll);
        }
        v[BUMP_OUT + c] = bump;
        for (int w = 0; w < 4; ++w) {
            v[LENGTH + c * 4 + w] = lengths[w];
            v[LOAD + c * 4 + w] = std::max(0.0, loads[w]);
        }
    }
}
}
