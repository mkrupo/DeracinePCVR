# Upstream branches and backport review

## Branch snapshot, December 12, 2026

The comparisons are pinned to the listed commits. See the [fork roadmap](roadmap.md) for current priorities.

### Stefan’s Déraciné PCVR

The November 9 v0.21.0 beta tag points to `26e4a83`. The emulator identified itself as `f6e2352`, which is the source baseline for this fork. [Beta release](https://github.com/stefan0704/DeracinePCVR/releases/tag/v0.21.0-beta) · [Source baseline](https://github.com/stefan0704/DeracinePCVR/commit/f6e23524b2e5813ed6fc6e5fdfb276c9e22a6794)

| Branch | Relationship to `f6e2352` and relevant changes |
| --- | --- |
| `main` | Seven commits behind the source baseline. [Tip `d7cb924`](https://github.com/stefan0704/DeracinePCVR/commit/d7cb92415c82120228e83293583ad43f497e6fbf) |
| `actualizacion-v0.21.0` | Three commits behind the source baseline. It records the working morph-target barrier build. [Tip `1d2f393`](https://github.com/stefan0704/DeracinePCVR/commit/1d2f393630b226e3598936e76e7b687ee4c4b1ca) |
| `optimizacion-rendimiento-v0.21.0` | One commit ahead. We adopted its pipeline-cache preload and log-filter changes and kept existing cache files. [Tip `e89138f`](https://github.com/stefan0704/DeracinePCVR/commit/e89138f12dfeb9830a92ce167e1354fa390b5a15) |
| `optimizacion-modelo-barato` | Four commits ahead. The branch changes the spectator view, restores GPU buffer copying and synchronization, and touches Vulkan presentation and rasterization. Compare the synchronization changes against matching replay images and timings before adopting them. [Branch comparison](https://github.com/stefan0704/DeracinePCVR/compare/f6e23524b2e5813ed6fc6e5fdfb276c9e22a6794...b171b6ea993612b79a89678d7bcc6408a1ef933d) · [Tip `b171b6e`](https://github.com/stefan0704/DeracinePCVR/commit/b171b6ea993612b79a89678d7bcc6408a1ef933d) |
| `optimizacion-graficos` | GitHub reported no common ancestor with the baseline. Its tip adjusts the Quest controller hand assignment. [Tip `d159376`](https://github.com/stefan0704/DeracinePCVR/commit/d159376f86b532cd855397473fa19da767603c51) |
| `backup-actualizacion-v0.21.0-completo` | GitHub reported no common ancestor with the baseline. Its tip handles a Virtual Desktop XR exception and restores PSVR camera and audio behavior. [Tip `9d1c88b`](https://github.com/stefan0704/DeracinePCVR/commit/9d1c88b34266cb42d57e2b05d4b99cdf12c25cf0) |

### shadPS4

- The December 9 prerelease at `547a7f5` is 137 commits past v0.21.0 at `11557f2`. [Stable release](https://github.com/shadps4-emu/shadPS4/releases/tag/v.0.21.0) · [Prerelease](https://github.com/shadps4-emu/shadPS4/releases/tag/Pre-release-shadPS4-2026-12-09-547a7f5494832680ed740ac4f77ca16f0c7d0ba7)
- `main` adds a memory-manager rewrite, a texture-download race fix, and a dynamic-linker rewrite. That HMD revision still has PSVR reprojection stubs. This fork’s dedicated buffer staging handles GPU buffer readbacks that exceed the download ring. Moving to upstream `main` would require porting and retesting our VR and title-specific changes. [Memory manager #5781](https://github.com/shadps4-emu/shadPS4/pull/5781) · [Texture downloads #5820](https://github.com/shadps4-emu/shadPS4/pull/5820) · [Dynamic linker #5831](https://github.com/shadps4-emu/shadPS4/pull/5831) · [Reprojection source](https://github.com/shadps4-emu/shadPS4/blob/547a7f5494832680ed740ac4f77ca16f0c7d0ba7/src/core/libraries/hmd/hmd_reprojection.cpp)
- `revert-5632-fix-savedata-no-event` is a narrow save-event revert branch. The separate `shadPS4-canary/main` is at Canary #32, based on `547a7f5` with additional test patches. Keep its GPU changes scoped to individual trials if we evaluate them. [Save-event branch tip](https://github.com/shadps4-emu/shadPS4/commit/430cf78843891b8f022c3eccbf613c585285922e) · [Canary #32](https://github.com/shadps4-emu/shadPS4-canary/commit/8f01c3737aa178b9332b83b4a45754f21703311d)

### Parallel Déraciné work

s-ilent’s `main` incorporated `perf/cpu03-integration-2026-11-20` with image reuse opt-in. The project records a partial timing comparison and keeps an unmeasured teardown variant on a separate branch. This is a useful independent test to compare with our depth alias reuse experiment. [Integration and validation notes](https://github.com/s-ilent/DeracinePCVR/commit/e2f981c40cba7c8490177c20c179cb3608cc1442) · [Performance ledger](https://github.com/s-ilent/DeracinePCVR/blob/main/docs/performance/target-ledger.md)

The desktop comparisons use this fork’s existing depth-image pool and GPU buffer-copy switch. Stefan’s two-file synchronization and streaming change passes patch preflight at `66cc214`. Its source changes and s-ilent’s image reuse implementation remain separate porting candidates. [Matched renderer measurements](local-vr-progress.md#renderer-switches-at-quality)

## Targeted shader candidates

The following patch review was performed at `vr-improvements` commit `5195d17`. Use CUSA11919 01.00 on the named desktop routes at 300%, with game-requested anisotropy and the depth shader enabled.

## #5257 shader NaN handling

Raphaelthegreat's patch changes legacy floating-point instructions, unordered comparisons, three-input min/max/median, and DX10 NaN clamp behavior. The clamp behavior depends on program state. The upstream change carries the DX10 clamp bit from graphics and compute program registers through runtime metadata into shader emission. The pinned sirit already supplies `OpNMin`, `OpNMax`, and `OpNClamp`. [Upstream pull request](https://github.com/shadps4-emu/shadPS4/pull/5257) · [Merged source](https://github.com/shadps4-emu/shadPS4/commit/c49529087953b38339f7cde9033001dbd478204d)

The earlier local trial covers the three-input instructions and part of the compare change. Its patch passes `git apply --check`. The complete upstream source patch has conflicts in the vector translator, runtime metadata, shader registers, and pipeline cache. Applying the full change requires adapting those structures and reviewing the shader cache versions. Preserve the derivative's reciprocal and square-root handling, and check that float32 NaN preservation is available when validating the median fallback on the target GPU.

The archived draw trace identifies fragment shader `0x3c789d087160913c` as the writer of the 32³ grading LUT. Its IR contains three-input float32 minimum, maximum, and median operations.

On December 16, local experiment `6291044` tested only those three operations from #5257, based on release candidate `66cc214`. US 01.00 ran the same 2,380-frame menu route off → on → off at Quality on the RTX 4080 with NVIDIA 621.47. Game-requested anisotropy was active, with both pipeline caches, GPU buffer copying, and depth-image reuse off. The candidate log confirmed float32 NaN preservation and use of the experimental emitter.

All three runs reached the title screen. All 32,768 LUT texels at frame 2300 were byte-identical across the three captures. The settled stereo view also matched within the variation between controls. At frames 1900 and 2100 the fade and view varied, so those captures cannot establish an effect on the transition. This test gives no reason to adopt the three-input changes for Déraciné's menu. The remaining compare and clamp changes in #5257 still need their own evidence. Restoring game-requested anisotropy accounted for the verified red-tint improvement.

## #5655 sample masks and #5668 CLEAR_STATE defaults

#5655 combines shader sample-mask exports, per-pixel AA masks, and alpha-to-coverage. It also applies the guest color shader mask to writes and changes the pipeline cache layout. This branch's reset code leaves the two `PA_SC_AA_MASK` words at zero and takes both color write masks from `0xDEADBEEF` placeholders. #5668 sets the AA masks and both color masks to all ones after `CLEAR_STATE`, based on PS4 and PS4 Pro captures. When #5655 feeds those reset values to Vulkan, a zero AA mask suppresses all samples until the title writes it. Test #5655 with #5668's reset defaults. [Sample mask changes](https://github.com/shadps4-emu/shadPS4/commit/af008b366aa7e30cb3009129cdf360694676c054) · [CLEAR_STATE defaults](https://github.com/shadps4-emu/shadPS4/commit/9ac8b23bdc0f278d5b41ae5b0181cf142deba0f9)

The #5668 patch passes `git apply --check` on its own. #5655 requires adapting the shader export, pipeline, and serialization changes. Increment the local cache versions for changed formats since the fork and upstream use different version histories.

The desktop capture `20261208-003122-813` contains 15 fragment shader IR files with `SetAttribute SampleMask` exports out of 123. Identify the draw that produces the reported edge, then record its raw `PA_SC_AA_MASK`, `DB_ALPHA_TO_MASK`, `DB_EQAA`, `PA_SC_AA_CONFIG`, depth shader control, and color write masks. Include the fragment shader hash and the effective Vulkan sample count since the launcher can cap it below the guest request. Use the same view, MSAA setting, sharpening, and render scale for the baseline, reset-only check, and paired backport. The existing dumps establish sample-mask use in the title. The reported hard edges still need that draw-level check.

On December 16, local experiment `28c9d01` ran the US 01.00 item-inspection route twice with the original reset defaults first and #5668’s defaults second. Both passes used the same cloned checkpoint, Balanced at 200%, a four-sample ceiling, 0.35 sharpening, game-requested anisotropy, and both pipeline caches off on an RTX 4080 with NVIDIA 621.47. Both finished all 5,003 replay frames. Stereo captures at 4780, 4910, and 4980 showed the same character and the inspection panel after it opened. The reset change produced no clear visual difference at those checkpoints.

The trace windows starting at 4776 and 4898 captured 4,940 graphics pipeline draws per run. Both `PA_SC_AA_MASK` words were already all ones in every traced draw. Alpha-to-coverage and coverage-to-mask were inactive. Exactly 381 draws per run enabled sample-mask export. All 381 used two Vulkan samples with color writes disabled. The texture-binding trace links these draws to fragment programs such as `0x983c337de2878530`, whose archived IR contains both discard and sample-mask export. This gives the #5655 sample-mask code an exercised path for a targeted comparison. A draw tied to the reported visible edge still needs to be identified.

All 381 draws exported a two-sample mask to a two-sample target. That makes #5655’s mask replication a no-op on these draws. Each of the ten matching archived fragment programs exports one SampleMask value, so the trace also gives no example of successive exports that need combining. The patch changes valid-mask and discard handling separately. A capture that locates the visible edge would help decide which portion to test.
