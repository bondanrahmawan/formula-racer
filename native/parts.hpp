#pragma once
#include <cstring>

// Transform3D has three Basis rows followed by its origin. MultiMesh
// interleaves the translation with the rows, then colour and custom data.
namespace Parts {
struct Pose {
    float row[3][3], origin[3];
    Pose operator*(const Pose &b) const {
        Pose out{};
        for (int i=0; i<3; ++i) {
            const float *r = row[i];
            for (int j=0; j<3; ++j)
                out.row[i][j] = r[0]*b.row[0][j]+r[1]*b.row[1][j]+r[2]*b.row[2][j];
            out.origin[i] = r[0]*b.origin[0]+r[1]*b.origin[1]+r[2]*b.origin[2]+origin[i];
        }
        return out;
    }
};

constexpr int cars = Traffic::CAPACITY, header = 10, stride = 17;
constexpr int capacities[] = {cars*2,cars*2,cars*2,cars*2,cars*4,cars,cars};
inline int width(int group) { return group==2 || group==3 ? 20 : 12; }
struct Batches {
    float *buffers[7];
    int counts[7]{};
    void emit(int group, const Pose &pose, const float *rim = nullptr) {
        float *p = buffers[group]+width(group)*counts[group]++;
        for (int i=0; i<3; ++i) {
            std::memcpy(p+i*4,pose.row[i],3*sizeof(float));
            p[i*4+3] = pose.origin[i];
        }
        if (rim) std::memcpy(p+12,rim,8*sizeof(float));
    }
};
}
