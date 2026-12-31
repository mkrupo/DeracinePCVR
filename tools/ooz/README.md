# PCVR overlay setup

This separate helper uses [Powzix’s ooz](https://github.com/powzix/ooz/tree/05038060aa68f9187ae9923b2388ca8db40e58d1), copyright 2016 Powzix, under GPL-3.0-or-later. See [COPYING](COPYING). The PCVR adapter replaces the platform header and upstream command line. It compiles the decompression portion of `kraken.cpp` with `bitknit.cpp` and `lzna.cpp`, which supply symbols required by the dispatcher.

Build with `python build.py OUTPUT_DIRECTORY` in an x64 Visual Studio developer prompt or with Python 3, GCC 11+ and OpenSSL development headers on x86-64 Linux. The build downloads three pinned source files and verifies their SHA-256 digests. The release includes the matching source in `tools/vr/ooz-source.zip`. Extract that archive and run the same command to rebuild offline.

Run `pcvr-setup loading GAME_FOLDER PCVR_USER_FOLDER` or `pcvr-setup logos GAME_FOLDER PCVR_USER_FOLDER`. The user directory must exist. No network or Python runtime is used by the compiled helper.

Upstream assumes trusted input. The adapter verifies the metadata, PAK index, compressed blocks, decoded entries and generated archives. The loading and logo transforms support both US versions and have reference implementations under `tools/vr/`. Changes must preserve the tested output digests or establish new baselines. Only the complete verified set is renamed into place.

## Recital fix

Run `pcvr-setup recital GAME_FOLDER PCVR_USER_FOLDER` for a clean US 01.00 copy. Use `check-recital` in place of `recital` to verify the source and installed archive without generating files. The launcher checks both before enabling the fix. Keep generated files private.

The helper verifies the exact map entry metadata, block boundaries and compressed data before decoding. It inserts a 26-byte hidden flag into export 1193 of the lighting map, adjusts the export sizes and offsets and checks the final archive against the headset-tested digest. Test a local build with `python tools/tests/recital_overlay_test.py HELPER GAME_FOLDER` from the repository root.
