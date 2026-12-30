# Guest mapping contention and sparse area trials

December 30, 2026. Local experimental branches only, Windows x64, US
CUSA11919 01.00, RTX 4080 on NVIDIA 621.47. Virtual PSVR at 120 Hz, stereo
desktop with OpenXR off. Quality 300%, 75% output, 8× MSAA limit, preset
depth and mapped range reuse, original loading. Fresh profile and copied
checkpoint for every process, no reused file caches. OS and vendor caches
uncontrolled. See [paired trial details](december-paired-trials.md).

### Writer contention

Build 9b03a72 measures wall time entering the exclusive guest mapping lock,
including scheduling delays. It counts blocking calls, completed acquisitions
taking at least 100 microseconds and those taking at least 1 ms. The latter
are a subset. Nonblocking attempts are separate (zero in these samples).
The counters are approximate snapshots of completed operations. Sampling
and instrumented lock costs mean these numbers only compare this build.

The [atomic reader-priority implementation](https://github.com/bldbrne-vr/bldbrne-vr/blob/242893600b1ea5cd266f6fed171c3fcdfdeeaa5b/source/src/common/shared_first_mutex.h)
preserves shared access during every copy. The backoff variant gives a
waiting writer a chance by delaying a new reader by 16 processor pause
instructions. It never waits for a queued writer to acquire the lock.
Readers can still make progress on nested reads. This is no guarantee of
writer fairness. Selection is fixed for the process.

All runs kept the original sparse cache enabled. Night used the skipped-logo
4820-input replay, 1 GiB reserve and flips 4581–4744. Classroom used the
4200-input logos-shown replay held from 3780, flips 3901–4064. Both eyes were
inspected at 4530/4750 or 3850/4070. All replays kept the copied save unchanged.
All rows use 164 consecutive intervals. The total columns cover through flip
4800 or 4200. Window counts are limited to the timed 164 flips.

| Order | Lock | Median / p95 ms | Draws | Writer calls | Total ≥100 µs | Total ≥1 ms | Max ms | Window ≥100 µs |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 night | original | 31.50 / 33.25 | 465760 | 69344 | 131 | 10 | 11.79 | 4 |
| 2 night | atomic | 30.99 / 32.95 | 465305 | 69519 | 177 | 16 | 16.02 | 11 |
| 3 night | backoff | 30.63 / 32.70 | 469193 | 68974 | 52 | 10 | 17.67 | 0 |
| 4 night | backoff | 30.07 / 32.39 | 465613 | 69402 | 122 | 12 | 15.99 | 1 |
| 5 night | atomic | 30.14 / 33.05 | 469338 | 69035 | 109 | 12 | 20.93 | 3 |
| 6 classroom | original | 16.72 / 20.16 | 115874 | 43182 | 22 | 11 | 21.36 | 0 |
| 7 classroom | backoff | 16.63 / 20.65 | 115665 | 43509 | 22 | 11 | 20.25 | 0 |

No measured window included a writer wait of 1 ms. The longest waits in
the first three night runs were already present at flip 500. The night
backoff pair recorded fewer medium-length waits in the timed view, with
no consistent throughput advantage over plain atomic. Classroom p95 rose
about 0.5 ms in a single comparison. Check longer sessions and transitions.

### Host checks

The Linux eight-thread mapping test passed ASan and UBSan with leak detection
disabled. The three-second Linux probe in a283a00 used g++ -O2 and a writer
sleeping 100 microseconds between attempts. The replay and build queues were
idle. Discard a preliminary run that overlapped Windows compilation.
The table reports two trials per configuration. Order within each reader
count was original, atomic, backoff, backoff, atomic, original.

| Readers | Mode | Completed writes | p99 acquisition µs |
| ---: | --- | ---: | ---: |
| 2 | Original | 16622 / 16810 | 63.08 / 59.41 |
| 2 | Atomic | 17355 / 17537 | 22.08 / 22.93 |
| 2 | Backoff | 17843 / 17798 | 14.08 / 15.37 |
| 6 | Original | 10155 / 9929 | 444.70 / 468.89 |
| 6 | Atomic | 13818 / 13724 | 56.85 / 42.78 |
| 6 | Backoff | 15749 / 17095 | 28.69 / 27.89 |

One acquisition finished after stop in each six-reader original run. The
percentiles include that acquisition, the completed counts exclude it.
These host measurements do not predict the size of any Windows gain.

### Indexed sparse cache

Local c87fcd3, same Quality night settings, original lock. First, verification
recorded 42,217,820 hits in 45 million checks with zero mismatches. Then two
paired runs compared the previous four entries to early positive bounds and a
recent area plus 64 address slots. See the [BB-VR reference](https://github.com/bldbrne-vr/bldbrne-vr/blob/7bf4faa9c871/source/src/video_core/native_stereo/sparse_range_cache.h).
Flips 4581–4744, four blocks of 41 dropping five per block. Captures at 4530
and 4780. Unchanged copied saves. ABBA median 34.70 to 34.88 ms, p95 36.74
to 37.08 ms. BAAB median 31.25 to 31.01 ms, p95 33.54 to 34.17 ms.
Mixed medians and worse p95 twice. Keep the original cache.
