// SPDX-FileCopyrightText: Copyright 2026 shadPS4 Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <array>
#include <mutex>
#include <optional>

#include "video_core/texture_cache/image.h"

namespace VideoCore {

/// Retains allocations for single-sample depth alias recreation in one texture cache.
class DepthAliasImagePool {
public:
    ~DepthAliasImagePool();

    static bool Supports(const vk::ImageCreateInfo& info);
    bool Acquire(UniqueImage& image);

    /// Call after the scheduler has completed the last GPU use and all views have been erased.
    void Release(UniqueImage& image);

private:
    std::mutex mutex;
    std::array<std::optional<UniqueImage>, 6> images{};
    u64 pooled_bytes{};
    u64 peak_bytes{};
    u64 hits{};
};

} // namespace VideoCore
