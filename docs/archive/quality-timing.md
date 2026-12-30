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
