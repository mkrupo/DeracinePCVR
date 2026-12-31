// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once

#include <atomic>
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

// Remap only the right Move face buttons while the credits movie is playing.
// Require a release across either transition so a held action cannot carry over.
class CreditsSkip {
public:
    static constexpr unsigned Circle = 1u << 5;
    static constexpr unsigned Interact = (1u << 7) | (1u << 4);

    unsigned Buttons(bool credits, float stick_x, bool a, bool b) {
        if (credits != in_credits) {
            in_credits = credits;
            wait_for_release = true;
        }
        if (!a && !b) wait_for_release = false;
        const bool press = (a || b) && !wait_for_release;
        if (credits) return press ? Circle : 0u;
        return (stick_x > 0.5f ? Circle : 0u) | (press ? Interact : 0u);
    }

    void Reset() {
        in_credits = false;
        wait_for_release = false;
    }

private:
    bool in_credits{};
    bool wait_for_release{};
};

} // namespace Input
