# Paired desktop trials, December 30, 2026

Local experiment builds only. US CUSA11919 01.00, Windows x64, RTX 4080,
NVIDIA 621.47. Fresh user folder per pass, copied checkpoint, original loading,
stereo desktop, virtual PSVR at 120 Hz, OpenXR off. No carried pipeline files,
driver file cache off. OS and vendor caches uncontrolled. Identical route
inputs can still produce different views. Inspect both stereo captures per
pass and compare **within** a run. Every run in the table completed with
unchanged copied game and system data.

### Method

Four blocks of 41 flips. A is off, B is on. Drop five intervals after each
boundary, leaving 72 per state. Each row gives the two runs in order, first
ABBA and then BAAB, on separate lines. Rate is 1000 divided by mean interval
in milliseconds. p95 uses nearest rank. Short traces establish direction on
this host, with no inference about compositor output or lower-spec hardware.
The draw counter at a boundary samples concurrent work, so it is approximate.

- Night, skipped logos, Quality 300%, 75% output, 8× MSAA limit, 1 GiB reserve,
  mapped-range and depth reuse. Hold after 4490 of 4820 inputs. Time intervals
  4581–4744. Captures at 4530 and 4750 (4780 for shadow). For the first three
  trials, captures bracket the timed view with candidates off at both ends.
- Night, logos shown, 5964 inputs held after 5634. Time 5725–5888, capture
  5674 and 5924. Balanced 200% with 75% output, Default at game settings,
  both with 4× MSAA limit. Balanced enables mapped-range reuse, Default
  leaves it off. This is separate from the new sparse copy cache.
- Classroom, logos shown, first 4200 inputs of the busy route with pose held
  from 3780, stationary velocities, grips retained. Time 3901–4064, capture
  3850 and 4100. Same preset choices. On 6e91fa2 the second capture is taken
  with the candidate on. Both captures are outside the measured window.

### Run order and results

| Build | View and option | Order | Median off → on, ms | p95 off → on, ms | Rate off → on, fps |
| --- | --- | --- | ---: | ---: | ---: |
| 2ef89a1 | night batch | ABBA | 32.26 → 31.68 | 34.56 → 33.50 | 30.7 → 31.4 |
| 2ef89a1 | night batch | BAAB | 31.57 → 32.11 | 34.12 → 34.60 | 31.5 → 31.2 |
| d54bdb0 | night index | ABBA | 31.14 → 31.17 | 33.17 → 34.12 | 32.2 → 32.1 |
| d54bdb0 | night index | BAAB | 31.55 → 31.47 | 33.50 → 33.66 | 31.7 → 32.1 |
| d54bdb0 | night uniform | ABBA | 34.07 → 34.58 | 37.01 → 37.41 | 29.1 → 29.1 |
| d54bdb0 | night uniform | BAAB | 32.05 → 32.14 | 33.66 → 34.47 | 31.3 → 31.2 |
| 6e91fa2 | logos balanced sparse | ABBA | 32.17 → 31.56 | 34.29 → 33.59 | 31.0 → 32.0 |
| 6e91fa2 | logos balanced sparse | BAAB | 32.12 → 31.15 | 34.05 → 32.70 | 31.4 → 32.3 |
| 6e91fa2 | logos default sparse | ABBA | 34.14 → 33.11 | 36.47 → 35.04 | 29.3 → 30.3 |
| 6e91fa2 | logos default sparse | BAAB | 33.23 → 32.42 | 35.35 → 34.59 | 30.1 → 30.8 |
| 6e91fa2 | night shadow | ABBA | 32.01 → 30.82 | 34.30 → 35.23 | 31.8 → 32.2 |
| 6e91fa2 | night shadow | BAAB | 31.96 → 31.19 | 33.65 → 33.56 | 31.4 → 32.3 |
| 6e91fa2 | classroom quality sparse | ABBA | 16.65 → 17.04 | 20.20 → 20.89 | 60.0 → 59.9 |
| 6e91fa2 | classroom quality sparse | BAAB | 16.60 → 16.67 | 21.07 → 21.05 | 59.9 → 59.9 |
| 6e91fa2 | classroom balanced sparse | ABBA | 16.63 → 16.70 | 18.82 → 19.21 | 60.0 → 60.0 |
| 6e91fa2 | classroom balanced sparse | BAAB | 16.57 → 16.73 | 18.79 → 19.17 | 60.1 → 59.8 |
| 6e91fa2 | classroom default sparse | ABBA | 16.69 → 16.66 | 18.43 → 18.32 | 60.0 → 60.1 |
| 6e91fa2 | classroom default sparse | BAAB | 16.70 → 16.62 | 18.56 → 18.36 | 60.0 → 60.1 |

### Interpretation

- **Sparse bounds** saved median time in both night orders on Balanced and
  Default. See the [earlier Quality pair](../local-vr-progress.md#paired-cache-retest).
  The four lower-preset night runs had about 116,563 draws per 41 flips.
  Zero of their 576 retained intervals met 16.67 ms. Classroom had about
  28,940 draws per block and no sustained throughput gain. Balanced classroom
  p95 increased about 0.4 ms with the cache. Keep this option off by default.
- In the classroom, Quality handover p95 over all 164 intervals was 17.37
  and 17.36 ms while flip p95 was 20.38 and 20.78 ms. Reducing resolution
  improved the flip distribution without raising mean throughput. The
  virtual display runs at 120 Hz and the guest normally takes two refreshes
  per frame. The inherited governor in known_title.cpp targets Astro Bot.
  A higher cap selection alone cannot establish Déraciné at 90 or 120 fps.
- **Uniform batching** changed sign. Exact-byte index and uniform reuse had
  no repeatable advantage. The two uniform passes landed at different angles.
  These experiments remain separate. [BB-VR upload reference](https://github.com/bldbrne-vr/bldbrne-vr/blob/7bf4faa9c871/source/src/video_core/buffer_cache/buffer.cpp#L531).
- **Upload shadow** used a 64 MiB staging copy for coherent memory (Vulkan
  flags 0x7), drained before submit, wrap or direct access. Median flip time
  improved but p95 was mixed and the first run's block counts varied from
  115,523 to 119,887. Median handover-to-flip rose from 5.82 to 8.97 ms and
  from 5.80 to 8.97 ms. This is a pipeline interval, not a measurement of
  motion-to-photon latency. Leave the shadow out of the playable build.
  [BB-VR stream reference](https://github.com/bldbrne-vr/bldbrne-vr/blob/7bf4faa9c871/source/src/video_core/buffer_cache/buffer.cpp).

### Mapping lock trial

Local a3aeeb5 adapted the [BB-VR reader-priority lock](https://github.com/bldbrne-vr/bldbrne-vr/blob/242893600b1ea5cd266f6fed171c3fcdfdeeaa5b/source/src/common/shared_first_mutex.h)
only for guest mappings. Select at process start. The shared lock still
protects the copy. A Linux eight-thread stress test covered each selection
and timed waits with ASan and UBSan, leak detection off. This is a helper
test, not a race detector or proof of correctness.

Same skipped-logo Quality night route and settings as above. Sparse reuse
on throughout. Each row is a full separate launch, all 164 intervals, with
captures at 4530 and 4750. Both eyes showed the same arches. The last periodic
draw estimates were 2838, 2838, 2844 and 2840. All copies of the save stayed
unchanged.

| Order | Median ms | p95 ms | Intervals over 33.33 ms |
| --- | ---: | ---: | ---: |
| Original | 31.44 | 33.87 | 17 |
| Atomic | 30.15 | 32.54 | 2 |
| Atomic | 30.08 | 32.25 | 3 |
| Original | 30.82 | 33.04 | 6 |

The gain survived order reversal. Keep this on experiment/mapping-lock.
Before promotion test writer progress under sustained read load, repeated
loading and teardown, another scene and extended headset play.

One additional Linux scheduling probe used six continuous reader threads,
64 compiler fences per read section and one writer sleeping 100 microseconds
between attempts for three seconds (g++ -O2, no instrumentation). In original,
atomic, atomic, original order the completed writer counts were 10293, 1984,
13761, 10059. The longest observed acquisition and release times were 1.16,
11.82, 1.27 and 1.21 ms respectively. All made progress but atomic variability
warrants investigation. Host scheduling can affect these maxima. Repeat under
Windows on the real workload before recommending the replacement lock.
