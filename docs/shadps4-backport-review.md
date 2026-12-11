# shadPS4 backport review

Reviewed against `vr-improvements` at `5195d17`. The comparison target is CUSA11919 01.00 on the named desktop routes at 300%, with game-requested anisotropy and the experimental depth shader enabled.

## #5257 shader NaN handling

Raphaelthegreat's patch changes legacy floating-point instructions, unordered comparisons, three-input min/max/median, and DX10 NaN clamp behavior. The clamp behavior depends on program state. The upstream change carries the DX10 clamp bit from graphics and compute program registers through runtime metadata into shader emission. The pinned sirit already supplies `OpNMin`, `OpNMax`, and `OpNClamp`. [Upstream pull request](https://github.com/shadps4-emu/shadPS4/pull/5257) · [Merged source](https://github.com/shadps4-emu/shadPS4/commit/c49529087953b38339f7cde9033001dbd478204d)

The earlier local trial covers the three-input instructions and part of the compare change. Its patch passes `git apply --check`. The complete upstream source patch has conflicts in the vector translator, runtime metadata, shader registers, and pipeline cache. Applying the full change requires adapting those structures and reviewing the shader cache versions. Preserve the derivative's reciprocal and square-root handling, and check that float32 NaN preservation is available when validating the median fallback on the target GPU.

Keep this trial independent of the AA changes. Compare the color-grading LUT and equivalent menu fade frames at `aniso=1`. Existing Déraciné dumps contain affected instructions. Restoring game-requested anisotropy accounted for the verified red-tint improvement. Shader NaN behavior remains a separate correctness candidate.

## #5655 sample masks and #5668 CLEAR_STATE defaults

#5655 combines shader sample-mask exports, per-pixel AA masks, and alpha-to-coverage. It also applies the guest color shader mask to writes and changes the pipeline cache layout. This branch's reset code leaves the two `PA_SC_AA_MASK` words at zero and takes both color write masks from `0xDEADBEEF` placeholders. #5668 sets the AA masks and both color masks to all ones after `CLEAR_STATE`, based on PS4 and PS4 Pro captures. When #5655 feeds those reset values to Vulkan, a zero AA mask suppresses all samples until the title writes it. Test #5655 with #5668's reset defaults. [Sample mask changes](https://github.com/shadps4-emu/shadPS4/commit/af008b366aa7e30cb3009129cdf360694676c054) · [CLEAR_STATE defaults](https://github.com/shadps4-emu/shadPS4/commit/9ac8b23bdc0f278d5b41ae5b0181cf142deba0f9)

The #5668 patch passes `git apply --check` on its own. #5655 requires adapting the shader export, pipeline, and serialization changes. Increment the local cache versions for changed formats since the fork and upstream use different version histories.

The desktop capture `20261208-003122-813` contains 15 fragment shader IR files with `SetAttribute SampleMask` exports out of 123. Identify the draw that produces the reported edge, then record its raw `PA_SC_AA_MASK`, `DB_ALPHA_TO_MASK`, `DB_EQAA`, `PA_SC_AA_CONFIG`, depth shader control, and color write masks. Include the fragment shader hash and the effective Vulkan sample count since the launcher can cap it below the guest request. Use the same view, MSAA setting, sharpening, and render scale for the baseline, reset-only check, and paired backport. The existing dumps establish sample-mask use in the title. The reported hard edges still need that draw-level check.
