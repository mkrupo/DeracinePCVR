# Quality timing follow-up, December 30, 2026

Local experiments only. US CUSA11919 01.00 on Windows x64, RTX 4080,
NVIDIA 621.47, Quality 300%, 75% output, 8× MSAA limit, stereo desktop,
OpenXR off, virtual 120 Hz, original loading, depth reuse and mapped range
cache enabled. Fresh run folders and copied checkpoints, no reused pipeline
files, driver file cache off. OS and vendor caches uncontrolled. All listed
replays preserved copied game and system data. Headset performance remains
a separate test.

- Night uses skipped logos, 1 GiB reserve and 4820 inputs, held after 4490.
  Time the intervals ending at flips 4581–4744. Captures at 4530 and 4750
  for clean lock and profiling runs, 4530 and 4780 for paired tests.
- Classroom uses logos shown and 4200 inputs, holding pose from 3780.
  Time 3901–4064. Captures at 3850 and 4070 for the two initial traces,
  3850 and 4100 for paired tests.
- Paired tests alternate four 41-frame blocks with the first five intervals
  discarded in each. A is control, B is candidate. The original four-entry
  sparse cache is active throughout. See [method](december-paired-trials.md).
  In full-window traces the rate and percentiles use all 164 intervals.
  Desktop flip and handover do not measure headset motion-to-photon latency.

## Clean mapping lock

Windows build 339be2e removed the [writer probes](guest-writer-trials.md).
The first verification pass used the atomic lock with bounded backoff and
original reads. Its largest thread sample logged 39,044,902 positive ranges
in 44 million checks with zero mismatches. Then four separate launches
kept sparse reuse active and used the same view in both eyes.

| Order | Mapping lock | Median / p95 ms | fps | Median handover to flip ms | Last periodic draws |
| --- | --- | ---: | ---: | ---: | ---: |
| 1 | Original | 31.25 / 34.11 | 32.02 | 6.08 | 2842 |
| 2 | Atomic with backoff | 30.13 / 31.67 | 33.43 | 5.90 | 2842 |
| 3 | Atomic with backoff | 30.82 / 33.51 | 32.50 | 5.83 | 2839 |
| 4 | Original | 30.63 / 32.65 | 32.70 | 5.96 | 2842 |

The first pair improved, the reverse pair regressed slightly. Leave this
opt-in on experiment/quality-lock. Keep existing headset installs unchanged.

## Presentation traces and lookup ordering

Build ddcc646 logged existing timestamps at game handover, after image
preparation, at presentation pickup and after the desktop flip. Per interval,
the time between flips equals time between handovers plus the change in each
subsequent stage's duration. Report contributions averaged over the nine
slowest flips, without adding percentiles.

Night ABBA then BAAB checked cached bounds before checking the mapping
tree endpoints. Median / p95 off → on, ms, was 31.08 / 32.64 → 31.05 / 32.21
and 30.44 / 32.18 → 30.14 / 32.62. Little consistent change. Then two
classroom controls used the original lock without changing lookup order.

| Run | Slow flips ms | Handover interval | Preparation change | Queue change | Presentation change |
| --- | ---: | ---: | ---: | ---: | ---: |
| Night ABBA | 33.04 | 33.10 | 0.02 | −0.09 | 0.01 |
| Night BAAB | 33.04 | 32.66 | 0.01 | 0.33 | 0.05 |
| Classroom 1 | 21.20 | 17.10 | 0.05 | 3.96 | 0.08 |
| Classroom 2 | 20.98 | 16.90 | 0.02 | 3.94 | 0.11 |

The queue includes waiting for the GPU and polling for completion. At night
the median queue delay was 5.3 ms but the game was already handing frames
over about 30–31 ms apart. In the classroom, variations in queue delay
accounted for most of the excess above a 16.67 ms interval.

## CPU and GPU samples

Build 182f7e1, night, original lock. First, sample approximately one in
16 calls per category on the GPU command thread in four 41-frame blocks.
Scale by calls divided by samples in each block. Estimates include host
scheduling and probe costs and do not account for all work.

| Category | Mean estimated ms per frame |
| --- | ---: |
| Buffer binding | 9.94 |
| Texture binding | 3.08 |
| Pipeline lookup | 2.90 |
| Vertex input and binding | 2.85 |
| Descriptor submission | 1.46 |
| Index buffer | 1.41 |
| Render targets | 0.37 |
| Dynamic state | 0.32 |
| Begin rendering | 0.19 |

The buffer estimate varied from 8.60 to 12.69 ms. Second, enable only the
GPU profile every two seconds. Reports 46 and 47 read near flips 4644 and
4713 measured 4.57 and 4.61 ms for 2840 draws and 14 dispatches each.
These GPU timings exclude portions of the frame and can overlap CPU work.

## Earlier GPU submission

Build 8dc7ff6 compared the existing scheduler's draw threshold at render
pass boundaries. Each row is a paired pass, in run order. Both states
used the original lock and sparse cache. The submissions column counts
calls per 41-flip block from concurrent boundary snapshots. All stereo
captures showed the expected scenes. Intervals are in milliseconds.
The last column is median elapsed time from game handover to emulator flip.

| Scene | Threshold | Order | Submissions by block | Median off → on | p95 off → on | Delay off → on |
| --- | ---: | --- | --- | ---: | ---: | ---: |
| classroom | 256 | ABBA | 124, 204, 204, 124 | 16.56 → 16.63 | 20.29 → 18.22 | 4.85 → 2.27 |
| classroom | 256 | BAAB | 203, 124, 123, 205 | 16.64 → 16.85 | 21.14 → 17.79 | 5.03 → 2.28 |
| night | 256 | ABBA | 123, 287, 291, 120 | 30.65 → 30.72 | 32.59 → 33.62 | 5.91 → 2.32 |
| night | 256 | BAAB | 328, 122, 122, 327 | 31.21 → 31.49 | 33.06 → 34.07 | 5.88 → 2.18 |
| night | 512 | ABBA | 121, 204, 204, 121 | 31.12 → 31.31 | 33.16 → 33.58 | 5.95 → 2.67 |
| night | 512 | BAAB | 211, 127, 130, 210 | 31.65 → 31.57 | 33.70 → 33.12 | 5.95 → 2.70 |
| classroom | 512 | ABBA | 124, 164, 163, 124 | 16.64 → 16.62 | 19.72 → 18.09 | 5.11 → 2.24 |
| classroom | 512 | BAAB | 164, 124, 123, 164 | 16.58 → 16.65 | 20.14 → 18.56 | 5.10 → 2.35 |

The 256 setting added about 1 ms to night p95 in both orders. At 512,
night p95 went in opposite directions and classroom p95 improved by about
1.6 ms both times. Handover-to-flip delay fell about 2.7–3.3 ms across
the four 512 comparisons. Headset presentation and end-to-end tracking
latency require separate measurement. The desktop tests use a stereo mirror.

Two subsequent Quality night passes on this build compared direct region
bit queries with masked temporary bitmaps under the same lock. ABBA median
30.17 → 30.55 and p95 32.00 → 32.53 ms. BAAB median 31.54 → 31.65 and
p95 34.49 → 34.05 ms. No consistent win despite successful boundary and
differential host tests under ASan and UBSan. Leave this in experiment/region-query.

## Full Quality output through the launcher

The scale here is the launcher request. OpenXR was off, so the desktop
mirror was the presentation target. These comparisons test draw submission.
Use real headset runs to measure the cost of changing OpenXR scale.

Build 0ebb8ef, same night view and settings except 100% output. Sparse
reuse on, original lock. Each row is a separate 4820-input launch, all 164
intervals. The launcher reported the expected scale, MSAA and threshold.
Both stereo captures matched across the four runs, last periodic draw count
2840 for each. All exited normally. Delays are desktop handover-to-flip
milliseconds. FPS is the reciprocal of mean frame time.

| Order | Threshold | FPS | Median / p95 frame ms | Median / p95 delay ms |
| --- | ---: | ---: | ---: | ---: |
| 1 | Original | 31.59 | 31.54 / 34.18 | 5.87 / 6.69 |
| 2 | 512 | 32.57 | 30.95 / 32.98 | 2.70 / 3.37 |
| 3 | 512 | 32.17 | 30.93 / 33.51 | 2.71 / 3.55 |
| 4 | Original | 32.61 | 30.99 / 32.96 | 5.96 / 6.87 |

A 62.225 ms interval at flip 4582 in run 3 included a 61.638 ms handover
interval. It remains in the results. Only the reduction in queue-related
delay was consistent across the two comparisons. Keep the setting optional.
The launcher initially measured an inactive tab before native layout. After
selecting the tab in the Windows test, all 598 checks passed, including
the toggle's bounds and separation from cadence logging.

## December 31 — full frame intervals

US 01.00, 9d60725, RTX 4080, same Quality desktop stereo setup with
sparse reuse, 300% internal, 8× cap, 100% requested output, 0.35
sharpening. No OpenXR headset in this test. 164 consecutive intervals
per launch at flips 4581–4744. Both composed eyes at frames 4530 and
4750 differed by at most 1.481 mean gray levels from the December 30
reference. Last sampled pipeline bind counts were 2842, 2840, 2840 and
2858. All four saved homes were unchanged.

| Draw threshold | FPS | Previous flip to handover mean ms | Handover to flip mean ms | Whole frame mean ms | Whole frame p95 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Original | 30.55 | 27.11 | 5.62 | 32.73 | 36.12 |
| 512 | 30.26 | 30.24 | 2.81 | 33.05 | 36.26 |
| 512 | 31.63 | 28.53 | 3.08 | 31.61 | 34.40 |
| Original | 29.61 | 27.93 | 5.85 | 33.78 | 37.93 |

The two intervals share a timestamp and their means sum to the mean
frame time before rounding. No handover preceded the previous flip here.
Across equally sized runs, the last interval fell 2.79 ms while the first
grew 1.86 ms. Whole frames averaged 33.25 ms with original submission and
32.33 ms with 512 draws. Adjacent pairs disagree on throughput. None
of the 656 intervals reached 60 FPS. This is a desktop queue measurement.
A headset comparison still needs fresh frame counts and tracking stability.
