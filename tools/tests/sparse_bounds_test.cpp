// SPDX-License-Identifier: GPL-2.0-or-later
#include <cassert>
#include <cstdint>
#include <shared_mutex>
#include <mutex>
#include <thread>
#include "core/guest_cpu/guest_memory_validation_cache.h"
#include "core/memory_map_generation.h"

int main() {
    Core::MemoryMapGeneration generation;
    Core::GuestCpu::GuestMemoryValidationCache cache;
    auto contains = [&](uintptr_t address, size_t size) {
        return cache.Contains(&generation, generation.Load(), address, size, 0);
    };
    cache.Store(&generation, 0, 100, 200, 0);
    assert(contains(100, 100) && contains(199, 1));
    assert(!contains(99, 2) && !contains(200, 1) && !contains(195, 6));
    assert(!contains(100, 0) && !contains(UINTPTR_MAX - 1, 4));
    assert(!cache.Contains(&cache, 0, 100, 100, 0));
    {
        auto guard = generation.BeginMutation();
        assert(!contains(100, 1));
    }
    assert(!contains(100, 1));

    std::shared_mutex mutex;
    bool mapped = false;
    std::thread writer([&] {
        for (int i = 0; i < 10000; ++i) {
            std::unique_lock lock{mutex};
            auto guard = generation.BeginMutation();
            mapped = !mapped;
        }
    });
    for (int i = 0; i < 10000; ++i) {
        std::shared_lock lock{mutex};
        if (contains(105, 5)) {
            assert(mapped);
        } else if (mapped) {
            cache.Store(&generation, generation.Load(), 100, 200, 0);
        }
    }
    writer.join();
}
