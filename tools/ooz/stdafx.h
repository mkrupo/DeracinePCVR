// SPDX-License-Identifier: GPL-3.0-or-later
// PCVR's small platform header for the pinned x86-64 decoder.
#pragma once
#include <cassert>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <immintrin.h>

using byte = unsigned char;
using uint8 = uint8_t;
using uint16 = uint16_t;
using int16 = int16_t;
using uint = unsigned int;
using uint32 = uint32_t;
using int32 = int32_t;
using uint64 = uint64_t;
using int64 = int64_t;

#ifdef _MSC_VER
#include <intrin.h>
#else
#include <bit>
#define __forceinline inline
#define _byteswap_ulong __builtin_bswap32
#define _byteswap_ushort __builtin_bswap16
#define _byteswap_uint64 __builtin_bswap64
inline void _BitScanForward(unsigned long* index, uint32 value) {
    *index = std::countr_zero(value);
}
inline void _BitScanReverse(unsigned long* index, uint32 value) {
    *index = 31 - std::countl_zero(value);
}
#undef _rotl
inline uint32 _rotl(uint32 value, int shift) {
    return std::rotl(value, shift);
}
#endif
