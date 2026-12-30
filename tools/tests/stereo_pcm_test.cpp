// SPDX-License-Identifier: GPL-2.0-or-later

#include <array>
#include <cassert>
#include <limits>
#include "core/libraries/avplayer/stereo_pcm.h"

int main() {
    constexpr float left[] = {-2, -1, 0, 0.5f, 2, std::numeric_limits<float>::quiet_NaN()};
    constexpr float right[] = {2, 1, -0.5f, 0, 1.0f / 32768, -1.0f / 32768};
    std::array<std::int16_t, 14> packed{};
    Libraries::AvPlayer::PackStereoPcm(left, right, packed.data() + 1, 6);
    constexpr std::array<std::int16_t, 14> expected{
        0, -32768, 32767, -32768, 32767, 0, -16384, 16384, 0, 32767, 1, 0, -1, 0};
    assert(packed == expected);
}
