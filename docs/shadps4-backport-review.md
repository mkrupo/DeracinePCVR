# Upstream branches and backport review

## Upstream comparisons

The [December 12 branch inventory](https://github.com/mkrupo/DeracinePCVR/blob/408ecc2803675d57e3683ab9862a7045b795263f/docs/shadps4-backport-review.md#branch-snapshot-december-12-2026) records Stefan’s branches against the [original source baseline](https://github.com/stefan0704/DeracinePCVR/commit/f6e23524b2e5813ed6fc6e5fdfb276c9e22a6794), shadPS4 and Canary. Recheck revisions before porting. See the [roadmap](roadmap.md) for active work.

- Compare [Stefan’s buffer changes](https://github.com/stefan0704/DeracinePCVR/commit/b171b6ea993612b79a89678d7bcc6408a1ef933d) and [s-ilent’s image reuse](https://github.com/s-ilent/DeracinePCVR/commit/e2f981c40cba7c8490177c20c179cb3608cc1442) independently. Stefan’s synchronization and streaming patch passed a preflight at `66cc214`. The [desktop measurements](local-vr-progress.md#renderer-switches-at-quality) tested only this fork’s buffer-copy switch and image pool.
- Evaluate shadPS4’s [memory manager](https://github.com/shadps4-emu/shadPS4/pull/5781), [texture downloads](https://github.com/shadps4-emu/shadPS4/pull/5820) and [dynamic linker](https://github.com/shadps4-emu/shadPS4/pull/5831) separately. Preserve the fork’s VR bridge and dedicated staging for large buffer readbacks.

## Targeted shader candidates

Patch applicability was reviewed at `5195d17`. The later US 01.00 desktop tests used Quality for the menu and Balanced for item inspection. Both results are experimental.

## #5257 shader NaN handling

Raphaelthegreat's patch changes legacy floating-point instructions, unordered comparisons, three-input min/max/median, and DX10 NaN clamp behavior. The clamp behavior depends on program state. The upstream change carries the DX10 clamp bit from graphics and compute program registers through runtime metadata into shader emission. The pinned sirit already supplies `OpNMin`, `OpNMax`, and `OpNClamp`. [Upstream pull request](https://github.com/shadps4-emu/shadPS4/pull/5257) · [Merged source](https://github.com/shadps4-emu/shadPS4/commit/c49529087953b38339f7cde9033001dbd478204d)

The earlier local trial covers the three-input instructions and part of the compare change. Its patch passes `git apply --check`. The complete upstream source patch has conflicts in the vector translator, runtime metadata, shader registers, and pipeline cache. Applying the full change requires adapting those structures and reviewing the shader cache versions. Preserve the derivative's reciprocal and square-root handling, and check that float32 NaN preservation is available when validating the median fallback on the target GPU.

The archived draw trace identifies fragment shader `0x3c789d087160913c` as the writer of the 32³ grading LUT. Its IR contains three-input float32 minimum, maximum, and median operations.

On December 16, local experiment `6291044` tested only those three operations from #5257, based on release candidate `66cc214`. US 01.00 ran the same 2,380-frame menu route off → on → off at Quality on the RTX 4080 with NVIDIA 621.47. Game-requested anisotropy was active, with both pipeline caches, GPU buffer copying, and depth-image reuse off. The candidate log confirmed float32 NaN preservation and use of the experimental emitter.

All three runs reached the title screen. All 32,768 LUT texels at frame 2300 were byte-identical across the three captures. The settled stereo view also matched within the variation between controls. At frames 1900 and 2100 the fade and view varied, so those captures cannot establish an effect on the transition. This test gives no reason to adopt the three-input changes for Déraciné's menu. The remaining compare and clamp changes in #5257 still need their own evidence. Restoring game-requested anisotropy accounted for the verified red-tint improvement.

## #5655 sample masks and #5668 CLEAR_STATE defaults

#5655 combines shader sample-mask exports, per-pixel AA masks, and alpha-to-coverage. It also applies the guest color shader mask to writes and changes the pipeline cache layout. This branch's reset code leaves the two `PA_SC_AA_MASK` words at zero and takes both color write masks from `0xDEADBEEF` placeholders. #5668 sets the AA masks and both color masks to all ones after `CLEAR_STATE`, based on PS4 and PS4 Pro captures. When #5655 feeds those reset values to Vulkan, a zero AA mask suppresses all samples until the title writes it. Test #5655 with #5668's reset defaults. [Sample mask changes](https://github.com/shadps4-emu/shadPS4/commit/af008b366aa7e30cb3009129cdf360694676c054) · [CLEAR_STATE defaults](https://github.com/shadps4-emu/shadPS4/commit/9ac8b23bdc0f278d5b41ae5b0181cf142deba0f9)

The #5668 patch passes `git apply --check` on its own. #5655 requires adapting the shader export, pipeline, and serialization changes. Increment the local cache versions for changed formats since the fork and upstream use different version histories.

The archived desktop capture contains 15 fragment shader IR files with `SetAttribute SampleMask` exports out of 123. Identify the draw that produces the reported edge, then record its raw `PA_SC_AA_MASK`, `DB_ALPHA_TO_MASK`, `DB_EQAA`, `PA_SC_AA_CONFIG`, depth shader control, and color write masks. Include the fragment shader hash and the effective Vulkan sample count since the launcher can cap it below the guest request. Use the same view, MSAA setting, sharpening, and render scale for the baseline, reset-only check, and paired backport.

On December 16, local experiment `28c9d01` ran the US 01.00 item-inspection route twice with the original reset defaults first and #5668’s defaults second. Both passes used the same cloned checkpoint, Balanced at 200%, a four-sample ceiling, 0.35 sharpening, game-requested anisotropy, and both pipeline caches off on an RTX 4080 with NVIDIA 621.47. Both finished all 5,003 replay frames. Stereo captures at 4780, 4910, and 4980 showed the same character and the inspection panel after it opened. The reset change produced no clear visual difference at those checkpoints.

The trace windows starting at 4776 and 4898 captured 4,940 graphics pipeline draws per run. Both `PA_SC_AA_MASK` words were already all ones in every traced draw. Alpha-to-coverage and coverage-to-mask were inactive. Exactly 381 draws per run enabled sample-mask export. All 381 used two Vulkan samples with color writes disabled. The texture-binding trace links these draws to fragment programs such as `0x983c337de2878530`, whose archived IR contains both discard and sample-mask export.

All 381 draws exported a two-sample mask to a two-sample target. That makes #5655’s mask replication a no-op on these draws. Each of the ten matching archived fragment programs exports one SampleMask value, so the trace also gives no example of successive exports that need combining. The patch changes valid-mask and discard handling separately. A capture that locates the visible edge would help decide which portion to test.
