// SPDX-License-Identifier: GPL-3.0-or-later
// Native equivalent of the reference generators in tools/vr. Only verified US assets
// are accepted. All offsets are specific to those exact input hashes.
#include <algorithm>
#include <array>
#include <cctype>
#include <cstdint>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <map>
#include <set>
#include <stdexcept>
#include <string>
#include <vector>
#ifdef _WIN32
#define NOMINMAX
#include <windows.h>
#include <bcrypt.h>
#pragma comment(lib, "bcrypt.lib")
#else
#include <openssl/sha.h>
#endif

namespace fs = std::filesystem;
using Bytes = std::vector<unsigned char>;
using u32 = uint32_t;
using u64 = uint64_t;
struct Block {
    u32 size;
    const char* packed;
    const char* decoded;
};
struct Package {
    const char* stem;
    Block header, body;
    const char* output;
};
#include "entries.h"

int Kraken_Decompress(const unsigned char*, size_t, unsigned char*, size_t);

static void require(bool ok, const char* message = "Unexpected US archive layout") {
    if (!ok) throw std::runtime_error(message);
}

template<class T> T get(const Bytes& data, size_t pos) {
    require(pos <= data.size() && sizeof(T) <= data.size() - pos);
    T value;
    std::memcpy(&value, data.data() + pos, sizeof(T));
    return value;
}
template<class T> void put(Bytes& data, size_t pos, T value) {
    require(pos <= data.size() && sizeof(T) <= data.size() - pos);
    std::memcpy(data.data() + pos, &value, sizeof(T));
}
template<class T> void append(Bytes& data, T value) {
    data.resize(data.size() + sizeof(T));
    put(data, data.size() - sizeof(T), value);
}
static void add(Bytes& data, const Bytes& other) {
    data.insert(data.end(), other.begin(), other.end());
}
static Bytes name(const std::string& path) {
    Bytes out;
    append<u32>(out, static_cast<u32>(path.size() + 1));
    out.insert(out.end(), path.begin(), path.end());
    out.push_back(0);
    return out;
}

// SHA-1 is the PAK v4 entry/index format. The allowlist uses SHA-256.
static Bytes digest(const Bytes& data, bool pak = false) {
    Bytes out(pak ? 20 : 32);
#ifdef _WIN32
    BCRYPT_ALG_HANDLE alg = nullptr;
    require(BCryptOpenAlgorithmProvider(&alg, pak ? BCRYPT_SHA1_ALGORITHM : BCRYPT_SHA256_ALGORITHM,
                                        nullptr, 0) == 0, "Hash provider unavailable");
    auto status = BCryptHash(alg, nullptr, 0, const_cast<PUCHAR>(data.data()),
                             static_cast<ULONG>(data.size()), out.data(), static_cast<ULONG>(out.size()));
    BCryptCloseAlgorithmProvider(alg, 0);
    require(status == 0, "Hash operation failed");
#else
    if (pak) SHA1(data.data(), data.size(), out.data());
    else SHA256(data.data(), data.size(), out.data());
#endif
    return out;
}
static std::string sha(const Bytes& data) {
    const char* digits = "0123456789abcdef";
    std::string result;
    for (auto v : digest(data)) {
        result += digits[v >> 4];
        result += digits[v & 15];
    }
    return result;
}

static Bytes read(std::ifstream& file, u64 offset, size_t size) {
    Bytes data(size);
    require(bool(file.seekg(offset).read(reinterpret_cast<char*>(data.data()), size)),
            "Could not read the selected game");
    return data;
}

static Bytes unpack(std::ifstream& file, const Bytes& index, u64 limit,
                    const std::string& path, const Block& block) {
    const auto key = name(path);
    auto at = std::search(index.begin(), index.end(), key.begin(), key.end());
    require(at != index.end());
    const size_t pos = at - index.begin() + key.size();
    const auto start = get<u64>(index, pos + 52);
    const auto size = get<u64>(index, pos + 8);
    require(start < limit && size > 0 && size <= 65536 && size <= limit - start &&
            get<u64>(index, pos + 60) == start + size && get<u64>(index, pos + 16) == block.size &&
            get<u32>(index, pos + 24) == 4 && get<u32>(index, pos + 48) == 1 &&
            get<uint8_t>(index, pos + 68) == 0);
    auto input = read(file, start, size);
    require(sha(input) == block.packed, "Unrecognized compressed game entry");
    input.resize(size + 64);
    Bytes decoded(block.size + 64);
    require(Kraken_Decompress(input.data(), size, decoded.data(), block.size) == int(block.size),
            "Decoder failed");
    decoded.resize(block.size);
    require(sha(decoded) == block.decoded, "Game asset verification failed");
    return decoded;
}

// US 01.00 only. Pin the entire entry, including every compressed block boundary,
// before passing any data to the decoder. Recheck the source when reusing an overlay.
static Bytes recital_entry(std::ifstream& file, const Bytes& index, u64 limit,
                           bool header, bool verify_only) {
    const auto& spec = packages[1000 - 994];
    const auto& block = header ? spec.header : spec.body;
    const auto key = name(std::string(spec.stem) + (header ? ".umap" : ".uexp"));
    const auto at = std::search(index.begin(), index.end(), key.begin(), key.end());
    require(at != index.end());
    const auto first = at + key.size();
    const size_t count = header ? 1 : 242;
    const size_t length = 57 + 16 * count;
    require(size_t(index.end() - first) >= length &&
            std::search(first, index.end(), key.begin(), key.end()) == index.end());
    const Bytes meta(first, first + length);
    require(sha(meta) == (header ?
            "4028129ec3219ff2cc5a9e8705f55659dc29074b4f9763bea1dbe7cf64fc1311" :
            "7cb3ee186b86a0257d8a914642669b6ef499deec96908dc13dce5eff452a8307"),
            "Unrecognized recital map entry");
    const auto start = get<u64>(meta, 52);
    const auto size = get<u64>(meta, 8);
    require(start < limit && size <= limit - start);
    auto packed = read(file, start, size);
    require(sha(packed) == block.packed, "Unrecognized recital map data");
    if (verify_only) return {};

    Bytes decoded(block.size + 64);
    const auto stride = get<u32>(meta, length - 4);
    size_t written = 0;
    for (size_t i = 0; i < count; ++i) {
        const auto begin = get<u64>(meta, 52 + i * 16);
        const auto end = get<u64>(meta, 60 + i * 16);
        require(begin >= start && end > begin && end <= start + size && written < block.size);
        Bytes input(packed.begin() + (begin - start), packed.begin() + (end - start));
        input.resize(input.size() + 64);
        const size_t raw = std::min<size_t>(stride, block.size - written);
        require(Kraken_Decompress(input.data(), end - begin, decoded.data() + written, raw)
                == int(raw), "Recital map decoding failed");
        written += raw;
    }
    require(written == block.size);
    decoded.resize(written);
    require(sha(decoded) == block.decoded, "Unexpected decoded recital map");
    return decoded;
}

static Bytes pack(const std::string& stem, const std::string& ext, const Bytes& header,
                  const Bytes& body) {
    Bytes out, index = name("../../../");
    append<u32>(index, 2);
    auto entry = [&](const std::string& suffix, const Bytes& data) {
        Bytes meta;
        append<u64>(meta, out.size());
        append<u64>(meta, data.size());
        append<u64>(meta, data.size());
        append<u32>(meta, 0);
        add(meta, digest(data, true));
        meta.resize(53);
        add(index, name(stem + suffix));
        add(index, meta);
        add(out, meta);
        add(out, data);
    };
    entry(ext, header);
    entry(".uexp", body);
    const auto offset = out.size();
    add(out, index);
    out.push_back(0);
    append<u32>(out, 0x5a6f12e1);
    append<u32>(out, 4);
    append<u64>(out, offset);
    append<u64>(out, index.size());
    add(out, digest(index, true));
    return out;
}

static Bytes words(std::initializer_list<u32> fields) {
    Bytes result;
    for (auto field : fields) append(result, field);
    return result;
}

// See loading_widget.py for the corresponding property names and geometry checks.
static void resize_widget(Bytes& header, Bytes& data) {
    auto row = [](int id) { return 10851 + (id - 1) * 104; };
    std::map<size_t, Bytes> insertions;
    std::set<int> expanded;
    std::map<Bytes, Bytes> curves;
    auto scale = [&](size_t p) { put(data, p, 2.f * get<float>(data, p)); };
    for (int id = 1; id <= 261; ++id) {
        const auto key = get<u32>(header, row(id) + 16);
        const auto length = get<u64>(header, row(id) + 28);
        const auto start = get<u64>(header, row(id) + 36) - header.size();
        require(start <= data.size() && length <= data.size() - start);
        auto first = data.begin() + start;
        auto last = first + length;
        auto field = [&](const Bytes& pattern) {
            return size_t(std::search(first, last, pattern.begin(), pattern.end()) - data.begin());
        };
        if (key == 178) { // MovieScene2DTransformSection
            require(length >= 223);
            const Bytes before(first + 142, first + 223);
            for (int p : {142, 169, 196})
                for (int delta : {0, 4, 12}) scale(start + p + delta);
            curves[before] = Bytes(first + 142, first + 223);
        }
        if (key == 52) { // CanvasPanelSlot
            for (u32 side : {164, 288, 239, 41}) {
                auto p = field(words({side, 0, 132, 0}));
                if (p < start + length) scale(p + 25);
            }
        }
        if ((id >= 26 && id <= 31) || id == 36 || id == 37) {
            const bool height = id == 29 || id == 31;
            auto layout = field(words({163, 0, 272, 0}));
            auto margins = field(words({217, 0, 272, 0}));
            auto pos = margins + 41 + get<u32>(data, margins + 16);
            auto tag = words({height ? 41u : 239u, 0, 132, 0, 4, 0});
            tag.push_back(0);
            append(tag, height ? 60.f : 200.f);
            insertions[pos] = tag;
            for (auto p : {layout, margins}) put(data, p + 16, get<u32>(data, p + 16) + 29);
            expanded.insert(id);
        }
        if (id >= 243 && id <= 252) {
            const auto font = field(words({135, 0, 272, 0, 70, 0}));
            put<u32>(data, font + 16, 99);
            auto tag = words({313, 0, 150, 0, 4, 0});
            tag.push_back(0);
            append<u32>(tag, 48);
            insertions[font + 111] = tag;
            expanded.insert(id);
        }
    }
    for (const auto& [old, replacement] : curves) {
        auto p = data.begin();
        while ((p = std::search(p, data.end(), old.begin(), old.end())) != data.end()) {
            p = std::copy(replacement.begin(), replacement.end(), p);
        }
    }
    // Move the closing keys earlier, including the nearly equal opacity keys.
    for (size_t i = 0; i + 4 <= data.size(); ++i) {
        float t = get<float>(data, i);
        if (t == 9.25f || t == 9.499999046325684f || t == 9.5f || t == 11.f) {
            put(data, i, t - 1.5f);
            i += 3;
        }
    }
    require(insertions.size() == 18);
    auto extra = name("Size");
    append<u32>(extra, 0xeb3367b2);
    for (int id = 1; id <= 261; ++id) {
        const auto p = row(id) + 28;
        const auto start = get<u64>(header, p + 8);
        const auto prior = std::distance(insertions.begin(), insertions.lower_bound(start - header.size()));
        if (expanded.count(id)) put(header, p, get<u64>(header, p) + 29);
        put<u64>(header, p + 8, start + extra.size() + 29 * prior);
    }
    for (auto it = insertions.rbegin(); it != insertions.rend(); ++it) {
        require(it->first <= data.size());
        data.insert(data.begin() + it->first, it->second.begin(), it->second.end());
    }
    for (auto p : {24, 61, 69, 73, 165, 169, 189})
        put<u32>(header, p, get<u32>(header, p) + 13 + (p == 169 ? 29 * 18 : 0));
    put<u32>(header, 41, 314);
    header.insert(header.begin() + 8275, extra.begin(), extra.end());
}

// Only the standalone animation in the lighting map. The event map owns
// the scripted character and remains untouched.
static void hide_recital_duplicate(Bytes& header, Bytes& data) {
    constexpr size_t exports = 33083, count = 1433, actor = 1193;
    constexpr size_t row = exports + (actor - 1) * 104;
    const auto offset = get<u64>(header, row + 36);
    require(get<u32>(header, 57) == count && get<u32>(header, 61) == exports &&
            get<u64>(header, row + 28) == 70 && offset >= header.size() &&
            offset + 70 <= header.size() + data.size());
    const auto pos = offset - header.size() + 58;
    require(get<u32>(data, pos) == 489); // None
    auto tag = words({80, 0, 93, 0, 0, 0}); // bHidden, BoolProperty
    tag.push_back(1); // true
    tag.push_back(0); // no property GUID
    data.insert(data.begin() + pos, tag.begin(), tag.end());
    put<u64>(header, row + 28, 70 + tag.size());
    for (size_t i = 0; i < count; ++i) {
        const auto field = exports + i * 104 + 36;
        const auto start = get<u64>(header, field);
        if (start > offset) put<u64>(header, field, start + tag.size());
    }
    put<u64>(header, 169, header.size() + data.size() - 4); // bulk data offset
}

static void modify(int id, Bytes& header, Bytes& data) {
    switch (id) {
    case 994: resize_widget(header, data); break;
    case 995:
        put<u32>(data, 1804, 3840);
        put<u32>(data, 1808, 2400);
        break;
    case 996:
    case 997:
        for (auto offset : {39018, 40321, 41624, 41689, 42992, 43057, 44360, 44425})
            for (auto p : {offset, offset + 4})
                put<float>(data, p, static_cast<float>(get<float>(data, p) * 2.2));
        break;
    case 998:
        put(data, 2329, 0.5f);
        for (auto p : {10162, 10166, 10170}) put(data, p, 0.025f);
        break;
    case 999: put(data, 3708, 1024.f); break;
    }
}

static std::string file_hash(const fs::path& path, u64 maximum = 1024 * 1024) {
    const auto size = fs::file_size(path);
    require(size > 0 && size <= maximum, "Unexpected metadata or overlay size");
    std::ifstream file(path, std::ios::binary);
    return sha(read(file, 0, size));
}

static void prepare(const fs::path& game, const fs::path& user, const fs::path& mode) {
    const bool logo = mode == "logos";
    const bool verify = mode == "check-recital";
    const bool recital = verify || mode == "recital";
    require(fs::is_regular_file(game / "eboot.bin") && fs::is_directory(user),
            "Select a complete game and an existing PCVR user folder");
    const auto sfo = file_hash(game / "sce_sys/param.sfo");
    require(sfo == "16bec4304a10b892ce16afb6645441b875445ee77e230d3734180bd05dfbd83a" ||
            sfo == "6bba04381eb272a2b1cb8796654fa2226e504527bf1eeef6cd1829e64b233299",
            "Use US CUSA11919 01.00 or a complete merged 01.01 copy");
    if (recital)
        require(sfo == "16bec4304a10b892ce16afb6645441b875445ee77e230d3734180bd05dfbd83a",
                "The recital fix requires US CUSA11919 01.00");
    if (!logo) {
        for (auto suffix : {"-patch", "-UPDATE", "-mods"})
            require(!fs::exists(fs::path(game) += suffix), "Use a game without separate updates or mods");
    }
    const auto dir = game / "gameproject/content/paks";
    const auto pak = dir / "gameproject-ps4.pak";
    const auto dest = user / (recital ? "recital-overlay" : logo ? "logo-overlay" : "loading-overlay");
    std::ifstream file(pak, std::ios::binary);
    const auto total = fs::file_size(pak);
    require(total >= 45);
    const auto footer = read(file, total - 45, 45);
    const auto offset = get<u64>(footer, 9);
    const auto size = get<u64>(footer, 17);
    require(!footer[0] && get<u32>(footer, 1) == 0x5a6f12e1 && get<u32>(footer, 5) == 4 &&
            offset < total - 45 && size == total - 45 - offset && size <= 16 * 1024 * 1024);
    const auto index = read(file, offset, size);
    require(digest(index, true) == Bytes(footer.begin() + 25, footer.end()));
    std::map<std::string, Bytes> files;
    const bool installed = fs::exists(dest);
    require(!verify || installed, "Recital fix is not installed");
    if (recital) {
        for (const auto& entry : fs::recursive_directory_iterator(dir)) {
            auto ext = entry.path().extension().string();
            std::transform(ext.begin(), ext.end(), ext.begin(),
                           [](unsigned char ch) { return static_cast<char>(std::tolower(ch)); });
            require(ext != ".pak" || entry.path() == pak,
                    "Use a clean game copy without additional PAK files");
        }
    }
    const int first = recital ? 1000 : logo ? 999 : 994;
    const int last = recital ? 1000 : logo ? 999 : 998;
    for (int id = first; id <= last; ++id) {
        const auto& spec = packages[id - 994];
        const std::string stem = spec.stem;
        const std::string ext = (recital || id == 998) ? ".umap" : ".uasset";
        const std::string filename = "gameproject-ps4_" + std::to_string(id) + "_P.pak";
        require(!fs::exists(dir / filename), "Remove conflicting overlays from the game copy first");
        Bytes header, data;
        const u64 maximum = recital ? 63511867 : 1024 * 1024;
        if (recital) {
            header = recital_entry(file, index, offset, true, installed);
            data = recital_entry(file, index, offset, false, installed);
        }
        if (installed) {
            require(fs::is_regular_file(dest / filename) && file_hash(dest / filename, maximum) == spec.output,
                    "Move the existing overlay folder aside before setup");
            continue;
        }
        if (recital) {
            hide_recital_duplicate(header, data);
        } else {
            header = unpack(file, index, offset, stem + ext, spec.header);
            data = unpack(file, index, offset, stem + ".uexp", spec.body);
            modify(id, header, data);
        }
        auto result = pack(stem, ext, header, data);
        require(sha(result) == spec.output, "Overlay verification failed");
        files.emplace(filename, std::move(result));
    }
    if (installed) return;
    auto stage = dest;
    stage += ".preparing";
    require(fs::create_directory(stage), "Another setup is running or a staging folder remains");
    try {
        for (const auto& [filename, data] : files) {
            std::ofstream out(stage / filename, std::ios::binary);
            out.write(reinterpret_cast<const char*>(data.data()), data.size());
            out.close();
            require(bool(out) && file_hash(stage / filename, data.size()) == sha(data), "Could not save an overlay");
        }
        require(!fs::exists(dest), "Another overlay was installed during setup");
        fs::rename(stage, dest);
    } catch (...) {
        std::error_code ec;
        for (const auto& item : files) fs::remove(stage / item.first, ec);
        fs::remove(stage, ec);
        throw;
    }
}

#ifdef _WIN32
int wmain(int argc, wchar_t** argv) {
#else
int main(int argc, char** argv) {
#endif
    try {
        require(argc == 4, "Usage: pcvr-setup loading|logos|recital|check-recital GAME_FOLDER PCVR_USER_FOLDER");
        const fs::path mode(argv[1]);
        require(mode == "loading" || mode == "logos" || mode == "recital" || mode == "check-recital",
                "Unknown setup mode");
        prepare(fs::canonical(argv[2]), fs::canonical(argv[3]), mode);
        return 0;
    } catch (const std::exception& e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
