# Déraciné PCVR contributor instructions

Work on `vr-improvements` in the `mkrupo/DeracinePCVR` fork. Use your own Git identity and leave commits local for review. The maintainers of [Stefan’s upstream project](https://github.com/stefan0704/DeracinePCVR) handle their own branches.

- Make focused commits. Credit the original author and link the exact revision or pull request when adapting upstream code.
- Build and run experiments from a separate checkout or test folder with a copy of the starting save. Keep game dumps, firmware, keys, saves, and capture logs out of Git and build artifacts.
- Use the recorded desktop replay for repeatable comparisons where available. Confirm headset presentation and controller behavior with a physical test when those paths change.
- Before starting performance work, read the [roadmap and prior trials](docs/roadmap.md#using-prior-measurements). Treat timings as measurements of the listed build, route, and hardware. Reproduce the baseline on the target machine and revisit an earlier trial when the workload or hypothesis has changed.
- Record the source commit, game version, GPU and driver, settings, route and frame range, run order, cache state, and measurements in [the progress log](docs/local-vr-progress.md). State whether the build is released, under test, or available only in an experiment checkout. Keep host paths and benchmark inputs local.

The Windows launcher is in `pc-vr/` and the emulator source is in `src/`. See [Stefan’s original handoff](HANDOFF_V0.21.0.md) and [development history](DEVELOPMENT.md) for the architecture and the fixes for readbacks, morph targets, and Vulkan barriers. The fork workflow above applies to this branch.
