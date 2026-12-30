// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <algorithm>
#include <cmath>
#include <cstdint>

namespace Libraries::AvPlayer {

inline void PackStereoPcm(const float* left, const float* right, std::int16_t* output, int samples) {
    const auto quantize = [](float sample) -> std::int16_t {
        if (std::isnan(sample)) {
            return 0;
        }
        return static_cast<std::int16_t>(
            std::lrintf(std::clamp(sample * 32768.0f, -32768.0f, 32767.0f)));
    };
    for (int i = 0; i < samples; ++i) {
        output[2 * i] = quantize(left[i]);
        output[2 * i + 1] = quantize(right[i]);
    }
}

} // namespace Libraries::AvPlayer
