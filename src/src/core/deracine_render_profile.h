// SPDX-FileCopyrightText: Copyright 2026 shadPS4 Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <cstddef>
#include <string>
#include <string_view>

namespace Core::KnownTitle {

inline bool SupportsDeracinePcvrFeatures(std::string_view serial, std::string_view version) {
    return serial == "CUSA11919" && (version == "01.00" || version == "01.01");
}

// Keep unrelated settings and replace any screen percentage in the system settings sections.
inline std::string DeracineEngineIni(std::string_view input, std::string_view scale) {
    const auto trim = [](std::string_view value) {
        const auto start = value.find_first_not_of(" \t\r");
        return start == value.npos ? std::string_view{} :
                                     value.substr(start, value.find_last_not_of(" \t\r") - start + 1);
    };
    const auto equals_ascii = [](std::string_view a, std::string_view b) {
        if (a.size() != b.size()) {
            return false;
        }
        for (std::size_t i = 0; i < a.size(); ++i) {
            const char c = a[i] >= 'A' && a[i] <= 'Z' ? static_cast<char>(a[i] + 'a' - 'A') : a[i];
            if (c != b[i]) {
                return false;
            }
        }
        return true;
    };

    const std::string_view newline = input.find("\r\n") == input.npos && input.find('\n') != input.npos
                                         ? "\n" : "\r\n";
    std::string output;
    constexpr std::string_view utf8_bom = "\xef\xbb\xbf";
    if (input.starts_with(utf8_bom)) {
        output += utf8_bom;
        input.remove_prefix(utf8_bom.size());
    }
    const std::string setting = "r.ScreenPercentage=" + std::string{scale} + std::string{newline};
    bool system_settings = false;
    bool added = false;
    while (!input.empty()) {
        const auto end = input.find('\n');
        const auto size = end == input.npos ? input.size() : end + 1;
        const auto raw = input.substr(0, size);
        input.remove_prefix(size);
        const auto line = trim(raw.substr(0, end));
        if (line.starts_with('[') && line.find(']') != line.npos) {
            system_settings = equals_ascii(trim(line.substr(1, line.find(']') - 1)), "systemsettings");
            output += raw;
            if (system_settings && !added) {
                if (!raw.ends_with('\n')) {
                    output += newline;
                }
                output += setting;
                added = true;
            }
            continue;
        }
        const auto eq = line.find('=');
        if (!(system_settings && eq != line.npos &&
              equals_ascii(trim(line.substr(0, eq)), "r.screenpercentage"))) {
            output += raw;
        }
    }
    if (!added) {
        if (!output.empty() && output != utf8_bom && !output.ends_with('\n')) {
            output += newline;
        }
        output += "[SystemSettings]";
        output += newline;
        output += setting;
    }
    return output;
}

} // namespace Core::KnownTitle
