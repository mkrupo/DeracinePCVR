// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once

#include <atomic>
#include <optional>
#include <string_view>

namespace Input {

// A source owns its registration. An old player stopping must not disarm a newer one.
class CreditsPlayback {
public:
    CreditsPlayback() = default;
    CreditsPlayback(const CreditsPlayback&) = delete;
    CreditsPlayback& operator=(const CreditsPlayback&) = delete;
    ~CreditsPlayback() { Stop(); }

    static bool IsStaffRoll(std::string_view path) {
        path = path.substr(path.find_last_of("/\\") + 1);
        while (!path.empty() && path.back() == '\0') {
            path.remove_suffix(1);
        }
        const auto matches = [path](std::string_view name) {
            if (path.size() != name.size()) return false;
            for (size_t i = 0; i < name.size(); ++i) {
                const char ch = path[i];
                if ((ch >= 'A' && ch <= 'Z' ? ch + 32 : ch) != name[i]) return false;
            }
            return true;
        };
        return matches("staffroll.mp4") || matches("staffroll_na.mp4") || matches("staffroll_eu.mp4");
    }

    void Start() {
        if (!registered) {
            active.fetch_add(1, std::memory_order_relaxed);
            registered = true;
        }
    }

    void Stop() {
        if (registered) {
            active.fetch_sub(1, std::memory_order_relaxed);
            registered = false;
        }
    }

    static bool Active() { return active.load(std::memory_order_relaxed) != 0; }

private:
    inline static std::atomic_uint active{};
    bool registered{};
};

// The right stick also emits Move Circle. Keep the independent snap turn immediate.
// During credits require a fresh push from neutral and a continuous one-second hold.
class CreditsSkip {
public:
    bool Circle(bool credits, float x, double now) {
        if (!credits) {
            Reset();
            return x > 0.5f;
        }
        if (now < last || now - last > 0.25) Reset();
        last = now;
        if (x < 0.35f && x > -0.35f) armed = true;
        if (!armed || !(x > 0.5f)) {
            since.reset();
            return false;
        }
        if (!since) since = now;
        return now - *since >= 1.0;
    }

    void Reset() {
        since.reset();
        armed = false;
        last = 0;
    }

private:
    std::optional<double> since;
    bool armed{};
    double last{};
};

} // namespace Input
