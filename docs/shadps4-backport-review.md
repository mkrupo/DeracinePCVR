# shadPS4 backport review

Baseline for both candidates is `vr-improvements` after the launcher cache fix. The comparison target is CUSA11919 01.00 on the recorded desktop route at 300%, with game-requested anisotropy and the experimental depth shader enabled.

## #5257 shader NaN handling

Raphaelthegreat's patch changes legacy floating-point instructions, unordered comparisons, three-input min/max/median, and DX10 NaN clamp behavior. The full upstream change also extends the shader runtime and bumps sirit. The pinned Windows build dependency already supplies `OpNMin`, `OpNMax`, and `OpNClamp`. [Upstream pull request](https://github.com/shadps4-emu/shadPS4/pull/5257)

The earlier local trial covers the three-input instructions and part of the compare change. Its patch still passes `git apply --check` against this branch. Existing Déraciné shader dumps contain the affected operations, but the verified visual improvement came from restoring game-requested anisotropy. A narrow, independent shader backport remains a correctness candidate. First compare the color-grading LUT and the same replay frames at `aniso=1`, keeping the shader patch as the only variable. Check shader compilation and note any differences in startup and the menu fade before considering the broader runtime changes.

## #5655 sample mask and alpha-to-coverage

Kravickas's patch handles `PA_SC_AA_MASK`, `DB_ALPHA_TO_MASK`, and the interaction between shader sample-mask exports and configured MSAA and EQAA sample counts. It changes guest registers, shader translation, Vulkan pipeline state, and pipeline serialization together. [Upstream pull request](https://github.com/shadps4-emu/shadPS4/pull/5655)

The desktop capture `20261208-003122-813` contains 15 fragment shader IR files with `SetAttribute SampleMask` exports out of 123 fragment shader IR files. That confirms Déraciné reaches one affected shader path. Those dumps do not identify the draw that produced the reported hard edge or show the guest alpha-to-mask enable bit, the per-pixel AA mask, or the EQAA counts for that draw. Capture that state alongside the affected frame before adapting the patch. Compare the frame at the same MSAA and sharpening settings, with the NaN candidate excluded from the build.
