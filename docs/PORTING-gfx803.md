# How the Polaris (gfx803) port works

This describes `strata-gfx803` v0.7.1, based on Strata 0.2.47 (engine 0.1.99).
Everything was measured on one RX 580 8 GB with an i5-6600.

## The short version

1. The port uses Strata's gfx906 compatibility path (`-DSTRATA_HIP_GFX906=ON`) with `-DCMAKE_HIP_ARCHITECTURES=gfx803`.
2. A base patch makes it compile and run: `patches/strata-v0.2.47-gfx803.patch`. It also holds the calls into the kernels.
   `patches/strata-v0.2.47-gfx803-patch1.patch` goes on top of it (patch 1 for v0.7.1).
3. The kernels are separate files: `patches/strata-v0.2.47-gfx803-kernels.patch` and `patches/kq803.cl`. Each one has its own switch.
4. The interface changes are in `patches/strata-v0.2.47-gfx803-ui.patch`.
5. The stock ROCm runtime refuses these cards. The package ships ROCm 10.1 with the patches from [Schaka/rocm-gfx803](https://github.com/Schaka/rocm-gfx803) and a
   copy-engine patch based on spy1134's work (`patches/rocr-gfx8-sdma.patch`).

## What makes Polaris different

- wave64, no matrix cores, no fast 8-bit dot products, no `v_fma_mix`
- 40-bit GPU addresses. Memory from `mmap` that is registered later gets another address on the card, and copies from it crash
- the stock ROCm 7.1 runtime refuses the card
- no hipBLASLt

## Useful for every gfx906 build

These are small and have nothing to do with speed:

| File | Change |
|---|---|
| `engine/src/prefill/gemm.cu` | guard around `own_tuning_dir()`, which exists only with hipBLASLt. Without it 0.2.47 does not compile here |
| `engine/src/program/generate.cpp` | `%%` in the help text. `strata --help` crashes without it |
| `engine/src/program/generate.cpp` | no automatic trial of asynchronous expert swaps. The build counts as NVIDIA there. On my card forced asynchronous swaps were slower |
| `engine/src/core/dflash2.cpp`, `core/verify.cpp`, `prefill/prefill.cpp` | NVIDIA-only parts also excluded for `STRATA_HIP_GFX906` |
| `hip_compat/strata_hip.h`, `hip_compat/cublas_v2.h` | missing HIP names |

## Needed for gfx803

| File | Change |
|---|---|
| `engine/src/core/pinned.cu`, `pinned.hpp` | optional expert memory from `hipHostMalloc`, and no late registration. The launcher uses `STRATA_ARENA_PIN_GIB=none` |
| `engine/src/core/expert_source.cpp`, `generate.cpp` | no pin limit on gfx803, and the file cache is dropped while loading, for PCs with 16 GB |
| `engine/src/inkling2/hip/ink_hip_common.hip.h` | scalar version of one FP16 instruction, for Inkling 2 Mini |
| environment | `GPU_PINNED_MIN_XFER_SIZE=4096`, against GPU hangs on Linux 7.0 (found by John-Dekka and dperez-mulet, issue 6) |

## The kernels, one by one

"Gain" is one switch at a time on my PC. The gains come from different days and do not add up.

Most of the Polaris kernels in v0.7.0 and v0.7.1 were written by [@Max-Korinek](https://github.com/Max-Korinek) ([#2](https://github.com/vramcalculator/strata-gfx803/issues/2), [#5](https://github.com/vramcalculator/strata-gfx803/issues/5)). The last column names the author of each one.

| Kernel | What it does | Switch | Gain | By |
|---|---|---|---|---|
| `expk803` | prompt experts in Q4_K, Q5_K, Q6_K, IQ4_XS | `STRATA_GFX803_EXPERT_KQ` | +24% prompts, Q4_K_S, 6K | VRAMCalculator |
| `expk803` | prompt experts in IQ3_XXS | `STRATA_GFX803_EXPERT_XXS` | +27% prompts, UD-Q2_K_XL, 6K | VRAMCalculator |
| `exp803` | prompt experts in IQ3_S | `STRATA_GFX803_EXPERT` | 328 to 394 tok/s, IQ3_S, 8K, with `I8` on | Max-Korinek |
| `prod803` | prompt matrix products, 8 x 8 | `STRATA_GFX803_PROD8`, `PROD32` | +9.5% prompts for `PROD8`, 6K | Max-Korinek |
| `upmix803` | hyper-connection step for prompts | `STRATA_GFX803_UPMIX`, `UPMIX88` | +1.5% prompts for `UPMIX88`, 6K | Max-Korinek |
| `hc803` | hyper-connection read while writing | `STRATA_GFX803_HC` | about +7% writing for the v0.7.1 version | Max-Korinek, changed by VRAMCalculator |
| `kq803` | Q4_K and Q5_K matrices while writing (OpenCL) | `STRATA_GFX803_KQ`, `STRATA_GFX803_CL` | about +4% writing | Max-Korinek |
| `mmvq803` | IQ4_XS matrices with five columns | `STRATA_GFX803_MMVQ` | not measured alone | Max-Korinek |
| `attn803` | prompt attention in one pass, int8 KV only | `STRATA_GFX803_ATTN` | not repeated on v0.7.1 | Max-Korinek |
| `gemm803`, `dense803`, `gdnrec803`, `scores803`, `up803` | other prompt steps | `GEMM`, `DENSE8`, `FEW`, `DOWN`, `SCORES`, `STRATA_GDN_PP=3` | 314 to 328 tok/s together with `upmix803`, IQ3_S, 8K | Max-Korinek |
| `i8_polaris` | int8 prompt experts, for formats without their own kernel | `STRATA_GFX803_I8` | not repeated on v0.7.1 | VRAMCalculator |
| `polaris_gemm` | 16-bit matrix kernels | `STRATA_GFX803_GEMM=2` or `3` | no gain over `GEMM=1` | spy1134 and VRAMCalculator |

In the files but off, because they gave no gain here: `q5_803`, `q8_803`, `attn803v2`.

Settings without new code: `STRATA_SPEC_FIXED=1` with `STRATA_SPEC_COST=1`, 36.9 to 40.3 tok/s writing (measured first by kaimrdzt, issue 8).
`STRATA_HC_Q8=1` also makes writing faster, but it can change the wording of answers a little.

## Known limits

- DFlash2 with `--layer-split auto` crashed on two cards for one user, so the launcher refuses it there. It works on one card, where MTP is a little faster.
- Two cards with MTP work in v0.7.1, tested with the release package (issue 10). The OpenCL kernels (`kq803`) are loaded once for each card.
- One RX 590 owner reported GPU hangs on v0.7.0 (issue 7). I could not reproduce them, and the cause is not known.
- `--kv q4_0` skips `attn803`, so long prompts are slower than with `int8`.
- Models that need wave32 kernels do not run: Mistral 5 Nano, Hy4 Flash, Ling 3.2 Air, Glimmer.
- 4 GB cards are not tested.

## Credits

Max-Korinek wrote most of the kernels and shared them for free use in [issue 5](https://github.com/vramcalculator/strata-gfx803/issues/5). Please keep the name on
them. The base of the 16-bit matrix kernels is from spy1134 (MIT). Licences: `patches/THIRD-PARTY-LICENSES.txt`.
