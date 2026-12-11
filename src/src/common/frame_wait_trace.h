// SPDX-FileCopyrightText: Copyright 2026 shadPS4 Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <chrono>
#include <cstdlib>
#include <string_view>
#include "common/logging/log.h"
#include "common/thread.h"

namespace Common::FrameWaitTrace {

using Clock = std::chrono::steady_clock;

// SHADPS4_FRAME_WAIT_TRACE=1 correlates long waits with HMD handovers and flips on one clock.
inline bool Enabled() {
    static const bool enabled = [] {
        const char* setting = std::getenv("SHADPS4_FRAME_WAIT_TRACE");
        return setting != nullptr && std::string_view{setting} == "1";
    }();
    return enabled;
}

inline auto TimestampUs(Clock::time_point time) {
    return std::chrono::duration_cast<std::chrono::microseconds>(time.time_since_epoch()).count();
}

inline void Handover(u32 frame_id, Clock::time_point first_submit, Clock::time_point handover) {
    if (Enabled()) {
        LOG_INFO(Render_Vulkan, "VR frame trace: frame={} stage=handover t_us={} first_submit_us={}",
                 frame_id, TimestampUs(handover),
                 first_submit == Clock::time_point{} ? -1 : TimestampUs(first_submit));
    }
}

inline void Flip(u32 frame_id, Clock::time_point flip) {
    if (Enabled()) {
        LOG_INFO(Render_Vulkan, "VR frame trace: frame={} stage=flip t_us={}", frame_id,
                 TimestampUs(flip));
    }
}

enum class Threads { GuestRendering, All };

class Wait {
public:
    explicit Wait(std::string_view kind, std::string_view detail = {},
                  Threads threads = Threads::GuestRendering)
        : kind{kind}, detail{detail}, threads{threads},
          start{Enabled() ? Clock::now() : Clock::time_point{}} {}

    Wait(const Wait&) = delete;
    Wait& operator=(const Wait&) = delete;

    ~Wait() {
        if (start == Clock::time_point{}) {
            return;
        }
        const auto end = Clock::now();
        if (end - start < std::chrono::milliseconds{1}) {
            return;
        }
        if (threads == Threads::GuestRendering) {
            const auto name = GetCurrentThreadName();
            if (name != "Game:Main" && name != "RHIThread" && !name.starts_with("RenderThread") &&
                !name.starts_with("Reprojection")) {
                return;
            }
        }
        LOG_INFO(Render_Vulkan, "VR wait trace: kind={} start_us={} end_us={} detail={}", kind,
                 TimestampUs(start), TimestampUs(end), detail);
    }

private:
    std::string_view kind;
    std::string_view detail;
    Threads threads;
    Clock::time_point start;
};

} // namespace Common::FrameWaitTrace
