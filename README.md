# strata-gfx803: Multi-Model Strata + Official Web UI on AMD Polaris (RX 470 / 480 / 570 / 580 / 590)

Run [Strata](https://github.com/Niko1221/Strata), the hot-expert MoE inference engine **and its official web UI (now `0.2.47`)**, on an **AMD Radeon RX 580 8 GB**:
a card that Ubuntu's ROCm 7.1 refuses and that Strata does not list. Live-verified with **Qwen 4 35B-A3B**,
**Inkling 2 Mini**, and **Qwen 3.8 Flash-Next** (community verified by `@lazyprogrammerio`), plus an experimental `gfx803` binary for **Qwen 3.6 35B-A3B**.

**New in `v0.7.1`: 4-bit and 3-bit models both faster than `v0.7.0` on the same PC: prefill 500 to 528 tok/s (+17 to 46%), decode 41 to 46 tok/s (+9 to 23%).** [Numbers below](#what-is-new-in-v071).

Everything here was measured on one machine: Intel Core i5-6600 (4 cores), DDR4-2133 (32 GB since `v0.7.1`, 16 GB before),
Sapphire Nitro+ RX 580 8 GB (GDDR5, PCIe 3.0 x16), Ubuntu 26.04. Write-up:
[Strata on RX 580](https://vramcalculator.com/strata-on-rx-580/) and
[Qwen 4 35B on RX 580](https://vramcalculator.com/qwen-4-35b-rx-580-8gb/).

Benchmark summaries and sanitized logs: `results/0247-native/` (v0.7.1), `results/0245-native/` (v0.7.0), `results/0242-native/` (v0.6.0), `results/0237-native/` (v0.5.0 Strata 0.2.37 + UI),
`results/0236-ui/` (v0.4.0 official web UI), `results/0235-native/` (v0.2.35 multi-model),
`results/0232-native/` (v0.2.32 native + `#8332` `HostGraphLaunch`),
`results/0230-native/` (v0.2.30 native), `results/gsq-rco-iq3s/` (v0.2.29) and `results/v2-bench/` (v0.2.28). Sample counts (medians of 3+, 2-run pairs, or single runs) are noted per table.

## What is new in `v0.7.1`

| Qwen 4 35B on an RX 580 8 GB | Prefill `v0.7.0` | Prefill `v0.7.1` | | Decode `v0.7.0` | Decode `v0.7.1` | |
|---|---:|---:|---:|---:|---:|---:|
| **GSQ-RCO Q4_K_S** | 343 | **500** | **+46%** | 37.8 | **41.0** | **+9%** |
| **GSQ-RCO IQ3_S** | 451 | **528** | **+17%** | 37.0 | **45.7** | **+23%** |

Tokens per second. Both versions ran on the same PC (RX 580 8 GB, i5-6600, now 32 GB DDR4-2133), through their own launchers, with 98K context and MTP drafting. Prefill: median of 10 prompts of about 8,000 tokens. Decode: four writing tasks of 600 tokens (code, prose, JSON, web page), average of two starts.

The wait before an 8,000-token prompt starts answering: 23.3 to 16.0 s (Q4_K_S), 17.7 to 15.1 s (IQ3_S).

**Answers checked:** 48 of 48 test questions right on Q4_K_S, on IQ3_S and on IQ3_S with DFlash2, with no card fault. These are 24 short questions and 24 lookups in 6,000-token prompts.

- **4-bit models read prompts much faster.** In `v0.7.0` the fast prompt expert kernels covered IQ3_S only. New ones of our own cover Q4_K, Q5_K, Q6_K, IQ4_XS and IQ3_XXS, the formats that files like UD-IQ4_XS and Q4_K_S mostly use.
- **Decode kernels that now really run.** In `v0.7.0` one of the decode kernels was skipped, because it refused the format the engine sends. It is fixed and shorter now.
- **New kernels by [@Max-Korinek](https://github.com/Max-Korinek)** ([#5](https://github.com/vramcalculator/strata-gfx803/issues/5)): Q4_K and Q5_K matrices while writing (`kq803`), and 8 x 8 prompt matrix kernels (`prod803` and a new part of `upmix803`). The prompt kernels help every model file, and most of the IQ3_S prompt gain comes from them.
- **Better draft length choice**, two settings measured by [@kaimrdzt](https://github.com/kaimrdzt) ([#8](https://github.com/vramcalculator/strata-gfx803/issues/8)). On our card they gave 40.3 against 36.9 tok/s.
- **Strata `v0.2.47`** (engine `0.1.99`) and its official interface.
- **The automatic asynchronous swap trial is off.** Strata means it for NVIDIA cards, and our `v0.7.0` build ran it by mistake.

Good to know:

- **DFlash2 works on one card only.** With `--layer-split auto` on two cards it crashed for a user, so the launcher now stops with a clear message there. Use MTP on two cards.
- **Two cards work with MTP**, tested with the release package by [@s-abhinav](https://github.com/s-abhinav) ([#10](https://github.com/vramcalculator/strata-gfx803/issues/10)) on two RX 580 in a regular PC. [@stakushiro](https://x.com/stakushiro) also ran `v0.7.1` on two RX 580, with their own build, under difficult conditions: an old server with two CPUs, no AVX2, and one card with a mining BIOS. The second card adds memory for experts and long context, so don't expect double the speed.
- **MTP is still the drafter to use on this card.** On our PC DFlash2 wrote at 39.1 and 40.3 tok/s with this version.

Numbers and method: [results/0247-native/SUMMARY.md](results/0247-native/SUMMARY.md).

### Start with the interface (`v0.7.1`)

```sh
curl -LO https://github.com/vramcalculator/strata-gfx803/releases/download/v0.7.1/strata-v0.2.47-gfx803-linux-x86_64.tar.gz
tar -xzf strata-v0.2.47-gfx803-linux-x86_64.tar.gz
cd strata-v0.2.47-gfx803
./start-strata-ui.sh
```

The interface opens at `http://127.0.0.1:8791/`. The Performance / Normal toggle is at the top of the page (Normal disables all Polaris kernels and reverts to stock Strata `0.2.47`). Load the model again after changing it.

To use it from another device on your network: `STRATA_BIND=0.0.0.0 STRATA_NO_BROWSER=1 ./start-strata-ui.sh`, then open `http://<pc-ip>:8791/`.

### Patch 1 for `v0.7.1` (one small file)

Already have `v0.7.1`? This 280 KB script updates it in place. Models and settings stay as they are.

- **Long prompts no longer crash with a very small `--vram-reserve-mib`** ([#9](https://github.com/vramcalculator/strata-gfx803/issues/9), reported by [@enginmanap](https://github.com/enginmanap)). A buffer for the first long prompt was made after the expert cache had filled the card. It is made while the model loads now.
- **A slow PCIe link is reported.** The start script tells you when the link is not locked, and the engine log warns when it measures less than 4 GB/s.

In the folder that holds `strata-v0.2.47-gfx803`:

```sh
curl -LO https://github.com/vramcalculator/strata-gfx803/releases/download/v0.7.1/strata-gfx803-v0.7.1-patch1.sh
bash strata-gfx803-v0.7.1-patch1.sh
```

Then stop Strata and start it again. To go back: `bash strata-gfx803-v0.7.1-patch1.sh --undo`. New downloads of `v0.7.1` need it too. Source: `patches/strata-v0.2.47-gfx803-patch1.patch`.

Without the patch, use `--vram-reserve-mib 256` or more.

### Previous release: `v0.7.0`, Strata `v0.2.45`, 427 tok/s prefill, 32.1 tok/s decode, and DFlash2

Rebased onto **Strata `v0.2.45`** (`engine 0.1.97`), integrating Polaris prefill and decode kernels ported from [`@Max-Korinek`'s work in `#5`](https://github.com/vramcalculator/strata-gfx803/issues/5) (`gemm803`, `dense803`, `gdnrec803`, `upmix803`, `scores803`, `up803`, `exp803`, `hc803`, `mmvq803`), verified upstream Strata GPU fusions, Polaris `Q4_0 DFlash2` support, and the Linux `7.0.x` KFD hang fix from [`#6`](https://github.com/vramcalculator/strata-gfx803/issues/6) (thanks to `@John-Dekka` and `@dperez-mulet`).

All headline numbers below use **`GSQ-RCO IQ3_S`** (3.50 bpw, which retains **`98.4%`** of full BF16 task average across AIME25, GPQA-Diamond, LiveCodeBench v6, Terminal-Bench 2.1, and DeepSWE 1.1 per [ISTA-DASLab](https://huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF)) for an exact apples-to-apples comparison against `v0.6.0`.

| Metric (RX 580 8 GB + i5-6600 + 16 GB RAM, `GSQ-RCO IQ3_S`, 98K / `--kv-resident 16384`, equal settings) | `v0.6.0` (`0.2.42`) | `v0.7.0` (`0.2.45`) | Gain |
|---|---:|---:|---:|
| **8K prefill (`p8k`, 7,999 tokens, `--prefill 4096`)** | `298.4 tok/s` *(med. of 3)* | **`426.5 tok/s`** *(med. of 7; `433.5` on final pkg)* | **+43%** |
| **Decode (`MTP W=4`, automatic, default launcher settings)** | `30.1 tok/s` *(5 clean runs)* | **`32.1 tok/s`** *(4 runs; peak `34.0`, prose up to `32.3`)* | **+7%** |
| **Decode (`MTP W=4`, `--pcie-frac 0.50`, manual CLI flag)** | `29.8 tok/s` *(2 runs)* | **`33.2 tok/s`** *(measured on an earlier build; 2 runs)* | **+11%** *(earlier build)* |
| **Decode (`Q4_0 DFlash2 W=4`, automatic)** | Blocked on Polaris | **`28.8 to 31.9 tok/s`** *(2 runs)* | **Unlocked** |
| **VRAM expert cache (98K / `--kv-resident 16384`, MTP auto)** | `2,897` slots (`3.46 GiB`) | **`3,473` slots (`4.14 GiB`)** | **+576 slots (+0.68 GiB)** |
| **Startup pre-fill / mid-run file reads** | `26.4 s` / `287` blobs (`8.5 GB`) | **`12.7 to 14.5 s` / `0` reads** | **1.82x faster / 0 disk I/O** |
| **48-check quality gate (24 short + 24 6K lookups)** | not run | **Pass (`48 / 48` MTP, `48 / 48` DFlash2)** | Pass *(minor wording diffs vs Normal)* |

Additional notes on `v0.7.0` measurements:
- **End-to-end 6K HTTP TTFT (8-prompt mean, `v0.7.0` Performance vs Normal):** `13.87 s` in `Performance` mode against `27.80 s` in `Normal` mode (stock Strata `0.2.45`, **2.00x faster**).
- **DFlash2 vs MTP on 4-core CPUs:** `Q4_0 DFlash2` (`W=4`) works out of the box and passes `48 / 48` quality, but on a 4-core i5-6600 it measured `28.8 to 31.9 tok/s`, slightly slower on average than MTP (`32.1 tok/s`).
- **Note on `--pcie-frac 0.50`:** the default launchers leave `--pcie-frac` on Strata's automatic setting. Passing `--pcie-frac 0.50` manually with MTP adds ~1 to 2% on this RX 580 + i5-6600 setup.
- **Note on 16 GB RAM prefill variance:** under memory pressure right after another run or large file copy on 16 GB RAM, rocBLAS warmup can occasionally stall (`~1 s` vs `25 ms`), dipping an 8K prefill run to `276 to 351 tok/s`; in clean consecutive runs it stays steady at `427 to 436 tok/s`.

Also fixed in `v0.7.0`:
- **Linux `7.0.x` GPU hangs (`#6`):** `GPU_PINNED_MIN_XFER_SIZE=4096` is now exported by default in all GPU launchers and UI engine wrappers (Qwen 4, Inkling 2 Mini, Qwen 3.6, and Flash-Next; zero measured speed cost; prevents KFD userptr eviction hangs on Ubuntu 26.04 / Fedora 44 / Linux 7.0).
- **`pcie-link-lock.sh` `EBUSY` fix:** retries cleanly when the card returns `EBUSY` while writing `pp_dpm_pcie`.
- **Clean `-DSTRATA_BUILD_TESTS=OFF` release build:** drops `ggml-cpu` from the release binary (no `-march=native`).
- **Windows port note:** for Windows 10 + 32 GB RAM users, see [`@Max-Korinek`'s standalone Windows build instructions and ZIP in `#5`](https://github.com/vramcalculator/strata-gfx803/issues/5).

Numbers and method: [results/0245-native/SUMMARY.md](results/0245-native/SUMMARY.md).

### Previous release: `v0.6.0` (Strata `v0.2.42`, prefill 32 to 50% faster)

| Prefill, Qwen 4 35B on an RX 580 8 GB | `v0.5.0` | `v0.6.0` | Gain |
|---|---:|---:|---:|
| 1,100-token prompt | 163 tok/s | **245 tok/s** | **+50%** |
| 2,100-token prompt | 179 tok/s | **237 tok/s** | **+32%** |
| 6,300-token prompt | 194 tok/s | **269 tok/s** | **+39%** |

Same PC, same prompts, averages of two starts each, measured as prompt tokens divided by the wait for the first word.

An 8,000-token prompt reads at **302 tok/s**, against 232 tok/s with our kernels off (**+30%**).

The gain comes from new prompt kernels for Polaris: 16-bit matrix kernels, int8 expert kernels and a one-pass attention kernel. A 6,300-token prompt now starts answering in 23 to 24 seconds instead of 31 to 34. Reply speed is not higher than in `v0.5.0`.

Also new:

- **Strata `v0.2.42`** and its official interface.
- **A Performance / Normal choice**, in the interface and in the terminal.
- **A PCIe link script.** Some cards stay at the slowest link speed for a whole run. `pcie-link-lock.sh` shows it and fixes it.
- **Inkling 2 Mini starts on other PCs.** Earlier downloads lacked one library it needs.

### What improved and what did not

| | `v0.5.0` | `v0.6.0` | |
|---|---:|---:|---|
| Prefill, 1,100-token prompt | 163 tok/s (6.5 to 7.1 s wait) | 245 tok/s (4.5 s) | **+50%** |
| Prefill, 2,100-token prompt | 179 tok/s (11.3 to 12.6 s) | 237 tok/s (8.4 to 9.7 s) | **+32%** |
| Prefill, 6,300-token prompt | 194 tok/s (31.2 to 34.3 s) | 269 tok/s (23.3 to 23.8 s) | **+39%** |
| Inkling 2 Mini on other PCs | could fail to start | starts | **Fixed** |
| Reply speed, Qwen 4 | 28.7 tok/s | 27.2 and 30.7 tok/s | Not improved |
| Reply speed, Inkling 2 Mini | 5.9 tok/s | 5.7 to 6.2 tok/s | Not improved |
| Reading pictures | on the CPU | on the CPU, 14 to 97 s each in OpenCode | Not improved |

Same PC for both versions, and the same prompts for the Qwen 4 rows. The Qwen 4 rows were run with `STRATA_HC_Q8` off. Turning it on, as Performance does, made replies about 10% faster in our runs inside `v0.6.0`.

**OpenCode session with the Performance settings** (98K context, MTP and picture reading on):

| Requests | Tokens written | Reply speed | Prefill | Largest prompt | Errors |
|---:|---:|---:|---:|---:|---:|
| 36 | 53,300 | 30.7 tok/s | 248 to 289 tok/s | 64,439 tokens | 0 |

Our `v0.5.0` OpenCode session read prompts at 185 to 218 tok/s and replied at 30.6 tok/s, on a different job. How we count: [docs/SESSION-REPORT.md](https://github.com/vramcalculator/strata-gfx803/blob/main/docs/SESSION-REPORT.md). Prefill went up, replies stayed about the same.

Numbers and method: [results/0242-native/SUMMARY.md](results/0242-native/SUMMARY.md).

### Performance or Normal

| Mode | What it does |
|---|---|
| **Performance** (default) | Turns on all our kernels, plus one setting that stores a group of weights in 8 bits instead of 16 (`STRATA_HC_Q8`). Fastest. Some answers can differ slightly. |
| **Normal** | Stock Strata, without our kernels or that setting. Prompts take longer to read. |

The mode is for Qwen 4. It applies the next time the model starts.

### Choose the mode in the terminal

Everything below runs inside the `runtime` folder. Setup steps are in [Terminal quick start](#terminal-quick-start-qwen-4-35b).

```sh
# this run only
STRATA_GFX803_MODE=normal ./run-strata.sh ...
STRATA_GFX803_MODE=performance ./run-strata.sh ...

# every start from now on (the interface shows the same choice)
echo normal > ../speed-mode
rm ../speed-mode          # back to performance
```

`STRATA_GFX803_MODE` wins over the `speed-mode` file. To test one part alone, set it to `0` or `1`; this wins over the mode:

| Variable | What it switches |
|---|---|
| `STRATA_GFX803_GEMM` | 16-bit matrix kernels (`gemm803`) |
| `STRATA_GFX803_EXPERT` | paired-row IQ3_S prefill expert kernels (`exp803`, by `@Max-Korinek`) |
| `STRATA_GFX803_I8` | packed int8 expert kernels (`polaris_i8`) |
| `STRATA_GFX803_ATTN` | one-pass prompt attention (needs `--kv int8`) |
| `STRATA_GFX803_HC` | gfx803 decode hyper-connection kernels (`hc803`, by `@Max-Korinek`) |
| `STRATA_GFX803_MMVQ` | IQ4_XS 5-column 3+2 decode split (`mmvq803`, by `@Max-Korinek`) |
| `STRATA_GFX803_EXPERT_KQ` | prompt expert kernels for Q4_K, Q5_K, Q6_K, IQ4_XS and IQ3_XXS (ours); `STRATA_GFX803_EXPERT=0` turns them off too |
| `STRATA_GFX803_EXPERT_XXS` | only the IQ3_XXS part of the kernels above |
| `STRATA_GFX803_KQ` | Q4_K and Q5_K matrices while writing (`kq803`, by `@Max-Korinek`) |
| `STRATA_GFX803_PROD8`, `STRATA_GFX803_PROD32`, `STRATA_GFX803_UPMIX88` | 8 x 8 prompt matrix kernels (by `@Max-Korinek`) |
| `STRATA_SPEC_FIXED`, `STRATA_SPEC_COST` | draft length by cost; use both or neither (measured by `@kaimrdzt`, `#8`) |
| `STRATA_HC_Q8` | 8-bit storage for hyper-connection weights; can change wording slightly |
| `GPU_PINNED_MIN_XFER_SIZE` | default `4096` (both modes) to prevent Linux `7.0+` KFD userptr GPU hangs (`#6`) |

### Check the PCIe link

```sh
./pcie-link-lock.sh status       # from the main folder, no root needed
sudo ./pcie-link-lock.sh on      # hold full speed until a restart
sudo ./pcie-link-lock.sh off     # back to automatic
```

If `status` shows 2.5 GT/s while a model is answering, prompts and replies are slower than they should be. If the lock does not help, restart the PC and check again.

## What is new in `v0.5.0`: Strata `v0.2.37` (`strata 0.1.89` + Control `0.1.89` + Official Web UI)

Release `v0.5.0` rebases `strata-gfx803` onto **Strata `v0.2.37`** (Qwen 4 engine `0.1.89`, `strata-q36 0.1.89`, Control `0.1.89`, App `0.2.37`; `strata-inkling 0.1.83`, `strata-flash-next 0.1.85`, and `strata-vision` had zero upstream code changes in 0.2.37). Upstream absorbed 4 of our 12 engine patch files (`session.cpp`, `verify.cpp` deferred-GDN hunk, `prefill/gemm.cu`, `prefill/kernels.cu`) plus 3 P2P macros in `strata_hip.h`; `patches/strata-v0.2.37-gfx803.patch` shrinks to 10 files (adding one missing `STRATA_HIP_GFX906` guard around CUDA-only `ad102_qsa_gate_quantize` in `verify.cpp`).

### Apples-to-apples RX 580 8 GB speedup: `v0.2.37` (`0.1.89`) vs `v0.2.35` (`0.1.85`)

Same machine, same `GSQ-RCO-IQ3_S` + `blk.40` MTP pack, same CLI flags, **0 SSD reads during decode**, **64/64 exact token parity** at both 32K and 256K (`results/0237-native/SUMMARY.md`):

| Benchmark | Context | `v0.2.35` Slots | `v0.2.37` Slots | `v0.2.35` Decode | `v0.2.37` Decode | `v0.2.35` Prefill | `v0.2.37` Prefill |
|---|---:|---:|---:|---:|---:|---:|---:|
| `pel32k_def` (4,096 tok) | 32K | 2,798 | **2,982 (+184)** | 31.53 tok/s | **34.26 tok/s (+8.7%)** | 25.89 | 8.43 (short) |
| `prose1k_98k` (256 tok) | 98K | 2,119 | **3,039 (+920)** | 20.78 tok/s | 16.92 tok/s | 56.90 tok/s | **164.49 tok/s (2.89x)** |
| `code1k_98k` (256 tok) | 98K | 2,119 | **3,039 (+920)** | 16.87 tok/s | **26.39 tok/s (+56.4%)** | 113.95 tok/s | **168.93 tok/s (+48.2%)** |
| `code8k_98k` (256 tok) | 98K | 2,119 | **3,039 (+920)** | 20.15 tok/s | **22.74 tok/s (+12.9%)** | 173.24 tok/s | **227.24 tok/s (+31.2%)** |
| `det64_256k_kv` (`--kv-resident 20480`) | 256K | 2,624 | **2,807 (+183)** | 6.45 tok/s | **6.87 tok/s (+6.5%)** | 0.29 | 1.42 |

- **Universal Auto KV-Spill** (`--kv-resident 16384 of 98304`) freed 0.80 GiB VRAM at 98K context (+920 expert slots), driving **+56.4% decode on `code1k_98k`** and **+12.9% on `code8k_98k`**.
- **Auto layer-major `pp-pool` prefill** lifted 8K prompt reading from **173.24 to 227.24 tok/s (+31.2%)** and 1K prompt reading up to **2.89x**.
- **2-Hour Real-World OpenCode + Inkscape Agent Endurance Proof (`results/0237-native/SUMMARY.md`):** served `strata 0.1.89` (`GSQ-RCO-IQ3_S`, 96K context, Elastic CPU Vision) from the RX 580 8 GB + i5-6600 + 16 GB RAM box to an autonomous OpenCode session driving Inkscape 1.4.3: **117 consecutive turns, 180,422 tokens generated, 30.2 tok/s median decode (37.1 tok/s peak), 64,483 peak prompt tokens, 88.6% median GPU cache hit rate, 32 PNG previews visually inspected on CPU (`0` VRAM cost), 0 crashes / 0 OOMs**, producing 17 outline-converted SVGs and 13 PNG exports with passing automated XML/bounds/contrast QA.

### Community-Verified 512K Context Config (32 GB+ RAM, contributed by [`@lazyprogrammerio`](https://github.com/Niko1221/Strata/issues/8332))

On systems with 32 GB+ RAM (headless RX 580 8 GB, ~22 GB RAM used at 512K), `@lazyprogrammerio` verified `v0.5.0` cleanly at **512K context** and sustained **31 tok/s decode** across a fully consumed **256K** context in OpenCode (with bursts up to 50 tok/s on boilerplate code and zero crashes):

```json
[
  "--spec", "4",
  "--spec-min-p", "0.5",
  "--kv", "int8",
  "--prefill", "4096",
  "--max-context", "524288",
  "--kv-resident", "20480",
  "--vram-reserve-mib", "0",
  "--conversation-cache-mib", "0"
]
```

Notes: bump `--prefill` to `4096` to keep prefill throughput up at long context, and keep `--vram-reserve-mib 0` for headless cards only (use `576` if a desktop compositor shares the GPU). On `v0.7.1`, a reserve of `0` needs [patch 1](#patch-1-for-v071-one-small-file); without it, use `256`.

- **Note on upstream Strata `v0.2.38`:** `v0.2.38` made zero changes to Qwen 4, Qwen 3.6, Inkling, Flash-Next, or Vision (it only added `strata-glimmer` for dense 30B Muse-Glimmer 1.5, which is Wave32-only and spills ~45 to 50% of its dense FFN to CPU on 8 GB VRAM). Release `v0.5.0` is already current on every engine Polaris `gfx803` can run.

## What is new in `v0.4.0`: Official Strata `0.2.36` Web UI + Control `0.1.87` for AMD Polaris

No terminal commands, no Docker, no system ROCm, and no host Node.js or Python install required. Release `v0.4.0` ports Strata's own official browser-hosted React UI (`App 0.2.36` + `Control 0.1.87`, `patches/strata-v0.2.36-gfx803-ui.patch`, 10 files) on top of our verified `v0.2.35` Polaris `gfx803` engines (upstream `v0.2.36` had zero engine changes for `Qwen4`, `Inkling-2-Mini`, `Qwen3.6`, and `Flash-Next`).

![Strata 0.2.36 Monitor showing AMD Radeon RX 580 8 GB running Qwen 4 35B-A3B at 27.7 tok/s](results/0236-ui/ui-monitor-rx580.png)

![Strata 0.2.36 Chat UI streaming Qwen 4 35B-A3B GSQ-RCO-IQ3_S on RX 580 8 GB](results/0236-ui/ui-chat-rx580.png)

- **Headless / LAN access (recommended on 16 GB RAM PCs):** running a local browser and desktop compositor on the same 8 GB / 16 GB box eats ~2 to 4 GB RAM + VRAM. Start headless with `STRATA_BIND=0.0.0.0 STRATA_NO_BROWSER=1 ./start-strata-ui.sh` and open `http://<pc-ip>:8791/` from another device on your LAN (or lower Qwen 4 context from `128K` to `32K` in the UI's model settings when running locally on 16 GB RAM).
- **Verified live on RX 580 8 GB + i5-6600 + 16 GB RAM (`results/0236-ui/SUMMARY.md`):**
  - **Hermetic `env -i` boot:** zero host Node/Python/ROCm libraries needed; detects `AMD Radeon RX 470 / 480 / 570 / 580 / 590 (Polaris, gfx803)` natively (`usable: true`, `backend: hip`) with all 3 Control engine slots (`strata-engine 0.1.85`, `strata-q4-lite 0.1.85`, `strata-inkling 0.1.83`) sharing one `runtime/` folder.
  - **Qwen 4 35B-A3B `GSQ-RCO-IQ3_S` (`32K`, `blk.40` MTP, `--resident-experts`):** **27.7 tok/s average decode** across a 749-token coding reply (peaking at **36.6 tok/s** mid-stream), `7.5 / 8 GB` VRAM (`2,765` cached experts), `13.4 / 15 GB` system RAM, **0 SSD reads**.
  - **Inkling 2 Mini `SQ-10`:** auto-detects `.strata` on disk, loads in `18 s` (`6.31 GB` VRAM, zero SSD paging), chats cleanly in the UI.
  - **Live `amdgpu` hardware Monitor:** real RX 580 VRAM, GPU load, temp, wattage, clock, fan, and PCIe Gen 3 x16 telemetry.
  - **Safety guards included:** unported wave32 models (`Mistral 5 NemoChonk`, `Hy4-Flash`, `Ling-3.2-Air`) are cleanly gated as unavailable on `gfx803`; upstream `strata update` is guarded so it cannot overwrite the Polaris Control/engine patches; includes an atomic `.tmp` rename fix in `control/tools/qwen4_split_gguf.py` so cancelling mid-split never corrupts retries.

## What is new in Strata `v0.2.35` (Multi-Model `gfx803` Release `v0.3.0`)

One unified patch (`patches/strata-v0.2.35-gfx803.patch`, 13 files, +67 / -12 lines) and one **150 MB** self-contained Linux bundle (`strata-v0.2.35-gfx803-linux-x86_64.tar.gz`) sharing a single ROCm 10.1 `gfx803` runtime across five native binaries:

| Launcher | Engine | Models Covered | Status on RX 580 8 GB (`gfx803`) |
|---|---|---|---|
| `./run-strata.sh` | `strata 0.1.85` (`q4_lite` + `qwen35moe`) | **Qwen 4 35B-A3B** (`.strata` + GGUF) | **Live-verified:** **31.53 tok/s** on 4,096-tok pelican (`32K`), **20.78 tok/s** `prose1k` (`98K`), **64/64 exact parity** at 32K and 256K (`--kv-resident 20480`, 2,624 VRAM slots) |
| `./run-strata-inkling.sh` | `strata-inkling 0.1.83` | **Inkling 2 Mini** (`.strata` v1.1 + GGUF) | **Live-verified:** `ink_hip_test` OVERALL PASS, 16/16 GGUF codec types PASS, `--selfcheck` PASS, **`Inkling-2-Mini-SQ-10.strata` 32/32 exact token match vs CPU** (`5.88 tok/s` GPU vs `3.10 tok/s` CPU, no drafter) |
| `./run-strata-q36.sh` | `strata-q36 0.1.85` | **Qwen 3.6 35B-A3B** (`qwen35moe`) | **Experimental (compile-verified):** enabled via `cublasGemmStridedBatchedEx` shim + wave64 logical-warp shuffles (also linked into `strata`) |
| `./run-strata-flash-next.sh` | `strata-flash-next 0.1.85` | **Qwen 3.8 Flash-Next** (`flash_next`) | **Live-verified (community, [@lazyprogrammerio](https://github.com/Niko1221/Strata/issues/8332)):** `IQ3_XXS` on RX 580 8 GB + 64 GB DDR5 at **100 tok/s prefill, 17 tok/s decode, 44 GB RAM used** |
| `./run-strata-vision.sh` | `strata-vision` | Elastic CPU picture reader (`mmproj`) | **Live-verified** (byte-identical between `0.2.32` and `0.2.35`) |

- **Qwen 4 35B-A3B highlights (`results/0235-native/SUMMARY.md`):** `pel32k` 4,096-token stress run climbed from `30.68 tok/s` (`v0.2.32`) to **`31.53 tok/s`** (`v0.2.35`), and 98K-context `prose1k` jumped from `13.23 tok/s` to **`20.78 tok/s`** at 0 disk reads. Streamed 256K context (`--max-context 262144 --kv-resident 20480`) loaded cleanly with `2,624` VRAM expert slots and **64/64 exact token parity** (swap-bound to `6.45 tok/s` on 16 GB RAM; full speed requires 32 GB+ RAM).
- **Inkling 2 Mini highlights:** added a 4-line `#if defined(__gfx803__)` scalar FP16 fallback for `fdot2_f32` in `engine/src/inkling2/hip/ink_hip_common.hip.h`. Both official HIP parity suites (`ink_hip_test` and `ink_hip_gguf_types_test` across all 16 GGUF types) and live `Inkling-2-Mini-SQ-10.strata` generation passed on the RX 580 with **32/32 exact token parity** against `--cpu`.
- **Not supported on `gfx803`:** `strata-nemochonk` (Mistral 5 Nano 95B) is wave32-only upstream and requires a dedicated wave64 kernel rewrite plus 64 GB RAM; `strata-ling32` and `strata-hy4` also remain wave32-only upstream.

## What is new in Strata `v0.2.32` (engine `0.1.81`, Control `0.1.82`, `#8332` `HostGraphLaunch` Fix)

- **Updated to Strata `v0.2.32` (`5b5df5c206da`, engine `0.1.81`):** `patches/strata-v0.2.32-gfx803.patch` rebases cleanly onto `v0.2.32`, fixes `engine/src/prefill/gemm.cu` for `STRATA_HIP_GFX906` (moves `#include "gemm_r9700.inc"` after `#include <cuda_runtime.h>` and guards `try_hipblaslt_bf16_out` with `#if defined(STRATA_HIPBLASLT_AVAILABLE)`), and brings upstream `0.1.81` K-quant support (`GSQ-RCO-Q3_K_XXS`, `Q3_K`, `Q3_K_XL`, `Q4_K_S`) and optional BF16 word-table support to Polaris `gfx803`.
- **Fixed `#8332` `HostGraphLaunch` compile gate on `gfx803` (`STRATA_VERIFY_HGL=1`):** upstream `engine/src/core/verify.cpp` had `#if !defined(STRATA_HIP_GFX906)` around `#define STRATA_VERIFY_HGL 1`, which silently turned `STRATA_VERIFY_ASYNC_LAUNCH=1` into a no-op on `gfx803` and `gfx906`. Community testing by `@kaimrdzt` on `Niko1221/Strata#8332` showed that enabling `STRATA_VERIFY_HGL` and setting `STRATA_VERIFY_ASYNC_LAUNCH=1` resolves `#267` verify-window GPU-wait SIGABRT hangs during long thinking / structured output (`--spec 4 --lookup-max-t 12 --lookup-chain 2`).
- **RX 580 `v0.2.32` verification (`results/0232-native/SUMMARY.md`):**
  - **64/64 greedy token bit-exact parity** across `v0.2.30` (23.93 tok/s), `v0.2.32` default sync HGL (23.74 tok/s), and `v0.2.32` with `STRATA_VERIFY_ASYNC_LAUNCH=1` (23.60 tok/s) on `GSQ-RCO-IQ3_S` + `blk.40` MTP.
  - **`STRATA_LAUNCH_PROBE=1`** confirmed helper-thread `HostGraphLaunch` runs cleanly on `gfx803` (0.17 to 2.24 ms handoff; on multiple windows the GPU already rang layer 0 before the 2.2 ms handoff returned).
  - **4,096-token pelican SVG stress run** (`--spec 4 --lookup-max-t 12 --lookup-chain 2 --temperature 0.3`, `STRATA_VERIFY_ASYNC_LAUNCH=1`): completed cleanly (`rc=0`, **30.68 tok/s**, 1,363 rounds, 0 hangs).
  - **Zero-overhead default:** leaving `STRATA_VERIFY_ASYNC_LAUNCH` unset keeps synchronous `hipGraphLaunch`; set `STRATA_VERIFY_ASYNC_LAUNCH=1` if you hit verify-window `#267` hangs on long thinking or wide lookup windows.

## Terminal quick start: Qwen 4 35B

**Linux only.** Tested on an RX 580 8 GB and, by a card owner, on 2x RX 590 8 GB ([@Tttp7k](https://x.com/Tttp7k/status/2132567501611602168)). Other 8 GB Polaris cards use the same `gfx803` code. **4 GB cards are untested and likely too small for Qwen 4 35B.**

The download includes the interface, the engines, ROCm, Python and the preparation tools. You do not need Docker, a ROCm install, git or your own Python.

### Requirements

| Requirement | Details |
|---|---|
| OS | **Linux x86_64 only (no Windows)**; verified on Ubuntu 26.04 and openSUSE Tumbleweed (kernel 7.3.8), and portable across Ubuntu 22.04+, Mint, Debian 12+, Fedora, Arch (bundles its own `ld-linux` + glibc/libstdc++) |
| GPU | **Tested on RX 580 8 GB (1x) and RX 590 8 GB (2x, `--layer-split auto`).** Other 8 GB Polaris cards share `gfx803`; **4 GB cards are untested and likely too small.** |
| Kernel & Driver | Stock Linux `amdgpu` + `kfd` drivers (`/dev/kfd` and `/dev/dri/renderD128` accessible; user in `render` and `video` groups). **No Docker and no system ROCm install needed.** |
| System RAM | 16 GB minimum (for Qwen 4 35B / Inkling 2 Mini); 32 GB+ recommended (64 GB+ for Flash-Next) |
| Disk | About 40 GB for the two model files, plus room for the prepared copy |

### From download to first answer

```sh
# 1. Download and unpack, then work inside the runtime folder
curl -LO https://github.com/vramcalculator/strata-gfx803/releases/download/v0.7.1/strata-v0.2.47-gfx803-linux-x86_64.tar.gz
tar -xzf strata-v0.2.47-gfx803-linux-x86_64.tar.gz
cd strata-v0.2.47-gfx803/runtime
./run-strata.sh --version

# 2. Download the model (16.6 GB) and its word table (21.8 GB)
mkdir -p models q4
HF=https://huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF/resolve/main
curl -L -C - -o models/qwen4-iq3s.gguf $HF/Qwen4-35B-A3B-GSQ-RCO-IQ3_S-00001-of-00002.gguf
curl -L -C - -o models/ngram-q8.gguf $HF/ngram/Qwen4-35B-A3B-ngram-Q8_0.gguf

# 3. Prepare it (once)
PY=../control/python/bin/python3; T=../control/tools
$PY $T/qwen4_split_gguf.py --gguf models/qwen4-iq3s.gguf --out q4/trunk40.gguf
$PY $T/iq_pack.py --gguf q4/trunk40.gguf --out q4/pack --compat-bf16
$PY $T/make_profile.py --no-base --n-layer 40 --n-expert 256 --out q4/expert-profile.bin
$PY $T/qwen4_mtp_rt.py --gguf models/qwen4-iq3s.gguf --out q4/mtp-rt-blk40 --experts native

# 4. Turn a prompt into tokens
$PY -c "import sys; sys.path.insert(0, '$T'); from strata_tokenizer import Tokenizer; \
tk = Tokenizer.from_gguf('q4/trunk40.gguf'); \
open('q4/prompt.txt', 'w').write(','.join(map(str, tk.encode('The capital of France is Paris. The capital of Italy is'))))"

# 5. Run it. Put STRATA_GFX803_MODE=normal in front for stock Strata
./run-strata.sh \
  --pack q4/pack --native q4/trunk40.gguf --native-dense-gguf q4/trunk40.gguf \
  --ple-gguf models/ngram-q8.gguf \
  --expert-profile q4/expert-profile.bin --expert-cache auto \
  --resident-experts --mtp q4/mtp-rt-blk40 --mtp-draft-vocab data/draft_vocab_en.bin \
  --spec 3 --spec-min-p 0.5 --kv int8 --prefill 2048 --max-context 32768 \
  --vram-reserve-mib 576 --tokens-file q4/prompt.txt --max-new 64
```

The launcher already sets the memory options a 16 GB PC needs. For an OpenAI-compatible server, see [docs/SERVE.md](docs/SERVE.md).

### Quick Start: Inkling 2 Mini (`.strata` v1.1, Zero Prep Needed)

```sh
# Download Inkling-2-Mini-SQ-10.strata (9.75 GiB) + tokenizer.json
hf download strata-engine/Inkling-2-Mini-Strata \
  Inkling-2-Mini-SQ-10.strata tokenizer.json --local-dir models/inkling

# Verify on GPU and benchmark
./run-strata-inkling.sh --selfcheck --native models/inkling/Inkling-2-Mini-SQ-10.strata --gpu 0 --kv fp8
./run-strata-inkling.sh --bench --native models/inkling/Inkling-2-Mini-SQ-10.strata --gpu 0 --kv fp8 \
  --draft off --vram-experts-gb 2.4 --ram-experts-gb 7.0 --prompt-len 1024 --gen 256
```

For OpenAI / Anthropic server mode (`terminal/serve/server.py`) with tool calling and elastic CPU vision (`./run-strata-vision.sh`), see [docs/SERVE.md](docs/SERVE.md).

## What is new in Strata `v0.2.30` / `v0.2.31` (engine `0.1.79`, Zero Docker + 6h 20m Zero-Crash Run)

- **Strata `v0.2.31` verified (`53f58154dc32`, 2026-12-14):** zero C++/HIP source files changed in `engine/` between `v0.2.30` and `v0.2.31` (only `engine/CMakeLists.txt` version bump; upstream `v0.2.31` itself ships `0.1.79` across NVIDIA, AMD, Intel, and Mac). `patches/strata-v0.2.30-gfx803.patch` applies cleanly to `v0.2.31` with 0 fuzz, and cloning `--branch v0.2.31` for `strata-tools` adds `server.py`'s queued picture handling (`#9353`) and `/v1/models` vision reporting (`#9522`, `#9378`) alongside the new community builds (`UD-Q4_K_M`, SC117 abliterated GSQ-RCO, and UkisAI Swift GSQ-RCO).

- **57 GB Docker -> 332 MB native runtime (123 MB distro-independent `.tar.gz`):** `strata` links against only 12 ROCm `.so` files (321 MB) plus `lib/rocblas/library/gfx803/` (11 MB), plus `lib/sys/` (7.6 MB bundled `ld-linux` + C/C++ libs so it runs on Ubuntu 22.04/24.04/26.04, Mint, Debian 12, Fedora, and Arch with 0 host `.so` leaks). Dropping Docker freed **53.4 GB** on the test desktop. See `scripts/extract-runtime.sh` and `scripts/run-strata.sh`.
- **Interleaved `0.2.29` vs `0.2.30` A/B (`GSQ-RCO IQ3_S`, 64K, 3 runs each, ABA order):** zero regression, compute speed flat (`code1k` GPU wait `40.445` vs `40.252-40.314 ms/round`; 256/256 token parity on `code1k`, `mtp_prose1k`, and `mtp_code8k`; decode medians `20.65` / `29.21` / `26.32` / `25.15` tok/s on `0.2.30` vs `19.58` / `27.18` / `25.21` / `20.54` on `0.2.29`). See `results/0230-native/SUMMARY.md`.
- **16 GB RAM pinch solved + Polaris hardware DMA unlocked:** combining `--resident-experts` + `STRATA_PIN_GUARD=0` (uses `hipHostMalloc` directly instead of Polaris-crashing `cudaHostRegister`) + `STRATA_RESIDENT_HEADROOM_GIB=1.5` + `--mtp-draft-vocab draft_vocab_en.bin` (cuts MTP draft head from **170.3 MiB to 64.9 MiB**, +105 MiB VRAM) keeps all **10.45 GiB** of non-GPU experts in RAM with **0 SSD reads** and **100% PCIe DMA** (1K prefill up to **122.2 tok/s**, **847 MiB** free VRAM and **1,732 MiB** available RAM in serve, **0 bytes** added to swap when CPU vision wakes up).
- **`--kv-resident 16384` tested and skipped on Polaris:** runs cleanly (`2,863` GPU slots, `118.1 tok/s` prefill), but Polaris PCIe zero-copy KV reads drop decode to **4.29 tok/s**; keep KV in VRAM (`--kv int8`).
- **6h 20m continuous agent stress test (native `v0.2.30`, 96K, `blk.40` MTP, elastic CPU vision):** **245 completed turns**, **477,265 generated tokens**, **20 elastic CPU vision cycles** (median `5.7 s` cold start), peak **66,082** prompt tokens, **26.25 tok/s median decode** (`21.80` to `35.70` tok/s), **84.2%** GPU cache hit (+**12.2%** PCIe DMA), **0 crashes, 0 restarts, 0 watchdog timeouts, 0 OOMs** (`1,068 MiB` RAM and `823 MiB` VRAM still free at end).

## Multi-GPU Polaris Verified (`2x RX 590 8 GB`, Community Run by `@Tttp7k`)

Independent community verification ([thread 1/4](https://x.com/Tttp7k/status/2132567501611602168), [2/4](https://x.com/Tttp7k/status/2132567552987689444), [3/4](https://x.com/Tttp7k/status/2132567595991888167), [4/4](https://x.com/Tttp7k/status/2132567640035979483)) ran Release `v0.1.0` directly from the 123 MB universal tarball (zero Docker, zero system ROCm) on **openSUSE Tumbleweed (kernel 7.3.8)** with a budget X99 rig (Xeon E5-2686 v4 18C/36T, Huananzhi X99-TF PCIe 3.0 x16/x16, 64 GB DDR3 ECC, **2x RX 590 8 GB**, `ROCR_VISIBLE_DEVICES=1,0`):

- **Model & flags:** `Qwen4-35B-A3B UD-Q4_K_XL`, 64K context, `int8` KV, MTP + bundled `data/draft_vocab_en.bin`, `--layer-split auto` (split at L23), `--spec 3 --prefill 4096 --vram-reserve-mib 640`.
- **Python code benchmark (256 tokens, temp 0):**
  - **1.0K cold:** **38.4 tok/s** decode, **148 tok/s** prefill (6.6 s), 86% MTP acceptance
  - **9.7K cold:** **38.3 tok/s** decode, **306 tok/s** prefill (31.7 s), 81% MTP acceptance
  - **9.7K warm:** **37.5 tok/s** decode, **3.4 s** wait, 81% MTP acceptance
  - **92.8%** GPU expert cache hit; VRAM **7.57 & 6.96 / 8 GiB**.
- **Dual-Polaris notes:**
  - Use `--layer-split auto` (cleanly holds 64K + MTP + bundled EN draft vocab across both 8 GB cards).
  - `--expert-cache-device1` and `--peer-device` gave no gain over 1 GPU on an 18-core CPU.
  - Skip `--pipeline-windows 2`: no speedup and triggers verify deadlock `#267`.

## Custom RX 580 kernels: 285 tok/s prefill (card owner run)

A card owner reported this in a YouTube comment (25 December 2026) on an **RX 580 8 GB**, i5-13400F, 32 GB RAM at 2133, Ubuntu 24.04:

| Model | Context | Prefill (9.8K prompt) | Decode, text | Decode, code |
|---|---:|---:|---:|---:|
| Qwen 4 35B-A3B Unbound, `IQ3_S` | 128K | **~285 tok/s** | ~33 tok/s | **~44 tok/s** |

The owner has since shared the kernels in [issue #2](https://github.com/vramcalculator/strata-gfx803/issues/2). The one-pass attention kernel from there is part of `v0.6.0`. We have not
reproduced this exact run: the CPU, model file and prompt are different from ours.

## Headline: ISTA GSQ-RCO IQ3_S + built-in MTP on Strata v0.2.29 (24.8 to 28.8 tok/s)

The best setup measured on this 8 GB / 16 GB machine is
[ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF](https://huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF) **IQ3_S**
(`3.50 bpw`, 16.61 GB model file, 21.76 GB Q8_0 n-gram table on the SSD; 98.4% of BF16 task average in ISTA DASLab's
five-benchmark evaluation) paired with its built-in `blk.40` native Q4_K MTP draft layer (`--spec 3 --spec-min-p 0.5`).
Like for like against `UD-IQ3_XXS`, its runtime expert arena is **12.22 GiB vs 13.20 GiB**, and peak system RAM at 64K
was **14.68 to 14.84 GiB** (desktop running, `231 MiB` idle VRAM) vs **14.94 of 15.06 GiB** (headless on `UD-IQ3_XXS`).

64K window, desktop running (`231 MiB` idle VRAM). `llama.cpp` Vulkan b12974 ran with `--n-cpu-moe 29` (11 of 40 expert
layers on the GPU, medians of 3). Strata v0.2.29 ran medians of 3 without MTP and single runs with `blk.40` MTP (`582 MiB`
VRAM at load, `657 MiB` in server mode). Raw logs: `results/gsq-rco-iq3s/`.

| Prompt (64K window) | llama.cpp Vulkan | Strata v0.2.29 (no MTP) | Strata v0.2.29 + blk.40 MTP |
|---|--:|--:|--:|
| Decode, 1K prose (no suffix draft) | 13.2 tok/s | 21.0 tok/s | **24.8 tok/s** |
| Decode, 8K prose (no suffix draft) | 12.9 tok/s | 20.1 tok/s | **26.0 tok/s** |
| Decode, 1K prose (with suffix draft) | 13.2 tok/s | 20.9 tok/s | **27.5 tok/s** |
| Decode, 1K code | 12.5 tok/s | **30.5 tok/s** | 27.9 tok/s |
| Decode, 8K code | 11.6 tok/s | 26.9 tok/s | **28.8 tok/s** |
| Prefill, 1K / 8K code | 158 / 218 tok/s | 124 / 214 tok/s | 125.6 / 215.3 tok/s |
| Peak VRAM (whole card, 231 MiB idle) | 7,448 to 7,466 MiB | 7,825 to 7,833 MiB | 7,821 to 7,829 MiB |

**Greedy tokens on the same file and prompt ids: 64 of 64 identical to llama.cpp** on the factual prompt, with MTP on
and off (`results/gsq-rco-iq3s/cmp_strata.txt` vs `cmp_llama.txt`).

**Real-world agent demo:** serving this exact `GSQ-RCO IQ3_S` + `blk.40` MTP + elastic CPU `strata-vision` setup over
LAN to `opencode` at 96K context held through two multi-hour 3D coding sessions (**133 completed turns, 190 tool calls,
97.6K peak context, 25.5 to 26.7 tok/s median live decode, 9 to 12 s median warm turn wait**). See the live
[Moka benchmark page](https://vramcalculator.com/moka-benchmark/) and
[YouTube run film](https://www.youtube.com/watch?v=fig48aNb_Kc) for the real-world output, and
[docs/SERVE.md](docs/SERVE.md) for the exact 96K server config.

## Earlier baseline: UD-IQ3_XXS (Strata v0.2.28, headless)

Qwen4-35B-A3B **UD-IQ3_XXS** (on Strata's supported Qwen 4 list), 64K window:

| | Strata (this port) |
|---|---|
| Decode, 1K prose prompt, engine alone (`--suffix-draft 0`) | **20.5 tok/s** (20.49 to 20.53) |
| Decode, 1K prose prompt, lookup drafting on | 21.1 tok/s |
| Decode, 1K / 8K code prompt, lookup drafting on | **27.1 / 21.7 tok/s** (8K spread: 17.7 to 24.1) |
| Prefill, 1K / 8K | 132 / 222 tok/s |
| Peak VRAM / RAM in use | 7,604 MiB / 14.94 of 15.06 GiB |

**Greedy tokens on the same file and prompt ids: 64 of 64 identical to llama.cpp** on a factual prompt. It needs
`STRATA_ARENA_PIN_GIB=none`: the 13.2 GiB arena is above the driver's 13.25 GiB pinned cap per process once Strata's own
buffers are added (`STRATA_ARENA_HOSTMALLOC=1` falls back to the same unregistered arena by itself). It uses almost all
of the RAM, so some runs swing with memory pressure (the 8K code spread above).

## Results (Qwen4-35B-A3B UD-Q2_K_XL, 64K window)

llama.cpp b12974 (Vulkan) on the same machine and file, `-c 65536 --n-cpu-moe 27 -fa on -ctk q8_0 -ctv q8_0 -ub 2048`,
3 fresh starts, fed the same prompt token ids.

| | Strata (this port) | llama.cpp |
|---|---|---|
| Decode, 1K prose prompt, engine alone (`--suffix-draft 0`) | **21.2 tok/s** | 11.9 tok/s |
| Decode, 1K prose prompt, lookup drafting on | **24.4 tok/s** (78 of 82 drafts accepted) | 11.9 tok/s |
| Decode, 8K prose prompt, engine alone / drafting on | **20.6 / 21.6 tok/s** | 13.9 tok/s |
| Decode, 1K / 8K code prompt, drafting on | **26.7 / 28.5 tok/s** | 13.7 / 12.2 tok/s |
| Prefill, 1K / 8K prose prompt | 132 / 215 tok/s | 86 / 182 tok/s |
| Prefill, 1K / 8K code prompt | 130 / 219 tok/s | 184 / 187 tok/s |
| Peak VRAM, 1K / 8K prompt (whole card, 13 MiB of it the idle base) | 7,568 / 7,569 MiB | 7,809 (1K prose) / 7,825 (1K code) / 7,842 (8K) MiB |
| Peak RAM in use (system-wide) | 14.24 GiB | not comparable (llama.cpp maps the file: page cache counts as available) |

llama.cpp's code figures are from 4 Dec 2026 (same binary, file and settings, 2,000-token warmup); its prose figures
were measured in the same session as Strata's (with a shorter 500-token warmup in `llama-prose.py`, which probably left some
mmap pages cold during 1K prose prefill at 86 tok/s and early 1K decode; the following 8K prose run warmed up to
198 to 205 tok/s over its first 2K tokens and 13.9 tok/s decode). "Engine alone" means no prompt-lookup drafting at all
(0 of 0 drafts); the model has no drafter of its own.

With a **128K window** (same file): decode 20.6 tok/s on 1K prose (engine alone) and 23.8 with drafting, 26.5 / 27.8
tok/s on 1K / 8K code prompts, prefill 129 / 218 tok/s on code (131 on 1K prose), expert cache 2,495 slots (3.01 GiB),
VRAM peak 7,569 MiB, RAM peak 14.24 GiB. On this machine llama.cpp reached 128K only with UD-IQ1_S; with Strata the
better Q2_K_XL holds a 128K window.

Correctness, same file and prompt token ids, greedy:
- factual prompt: **64 of 64 tokens identical to llama.cpp** from a clean single-pass build, with
  `STRATA_ARENA_PIN_GIB=none` (drafting on and off) and with `STRATA_ARENA_HOSTMALLOC=1` (UD-Q2_K_XL, and UD-IQ3_XXS
  through the fallback) (`results/v2-verification/`);
- 1K prose prompt: the first 23 tokens match llama.cpp at 64K and at 128K, then the wording goes a different, equally
  sensible way; 8K prose prompt: they part at token 5 (both continue the same list). Normal rounding divergence at
  about 2.7 bits per weight. Within the first 64 tokens on 1K prose, Strata's output is identical across starts and
  with drafting on or off; over the full 256 generated tokens, drafting on vs off diverges at token 68 (64K) and
  token 75 (128K), and at token 9 on 8K prose. With `--suffix-draft 0`, all four no-draft configurations are 256 of
  256 tokens identical across all three starts.

**Caveats, plainly:** gfx803 is not a Strata target, and UD-Q2_K_XL (used for the comparison table) is not on Strata's
supported list for Qwen 4 (UD-IQ3_XXS above is). This is a community port, not an official build. Prefill on Polaris is
GPU-compute bound (no matrix cores, no int8 dot instruction): with `STRATA_PREFILL_TIMING=1`, waiting for copies is 0.3%
of GPU time at 8K and 0.5% at 1K, while expert GEMMs and dequant take 44% and 68%
(`results/v2-verification/prefill-timing.txt`), so 1K code prompts are slower than llama.cpp. UD-IQ1_S does not run on
Strata on any GPU (no GPU kernels for IQ1_S / IQ2_XXS experts in this engine).

**A note on older figures.** The first version of this port was built with a CMake configure-order bug (upstream, reported in
[PR #8331](https://github.com/Niko1221/Strata/pull/8331), closed on 8 Dec 2026 in a merge-conflict housekeeping sweep;
the bug is still in upstream `main`) that left Strata's Qwen 4 speed-ups (`STRATA_Q4_OPT`) off on a fresh build and on after a
reconfigure. Every figure published before 6 Dec 2026 came from a build with them off: prose decode was 17.4 tok/s
instead of 21.2, and the two builds gave different tokens. The current patch fixes it; the older logs are kept in
`results/` (top level, `iq3_xxs/`, `determinism/`) for the record.

## What does not help on Polaris prefill

Two prefill ideas were tested on `v0.2.29` and closed so the next builder does not spend time repeating them.
They do not rule out better kernels: see the 285 tok/s card owner run above.

- **RDNA1 SDWA `dp4a`:** the gfx906 compat path already goes through `strata_hip.h` and clang already emits `344,924`
  `v_mul_i32_i24_sdwa` instructions in the `gfx803` binary. More importantly, Qwen 4 prefill runs 40 of 40 layers on the
  FP16 path (zero int8 layers), so `dp4a` changes nothing.
- **FP32 SGEMM (`STRATA_RDNA2_SGEMM=all`):** tested A/B at `--vram-reserve-mib 256` and `512`
  (`results/gsq-rco-iq3s/sgemm-ab-summary.txt`). On `gfx803`, `hipblasSgemm` (`Type_SS`) is **1.70x to 1.92x slower**
  than rocBLAS FP16 `HS_HPA` (`108.0` down to `56.3-57.3 tok/s` at 1K; `214.9` down to `125.1-126.4` at 8K), losing on
  both expert GEMMs and dense `T=4096` projections.

## What it took

1. **A ROCm that accepts the card.** Ubuntu's ROCm 7.1 runtime refuses the card at agent creation ("deprecated doorbell
   type"). The runtime and rocBLAS from [Schaka/rocm-gfx803](https://github.com/Schaka/rocm-gfx803) (commit `8a28235`,
   read and built locally, stages `rocr-clr` and `rocblas` only) restore it on ROCm 10.1.
2. **Strata v0.2.29 built through its gfx906 (wave64) compat layer, retargeted to gfx803:**
   `patches/strata-v0.2.29-gfx803.patch`, 8 files, 55 lines added and 8 removed:
   - six missing CUDA-to-HIP aliases in `engine/include/strata/platform/hip_compat/strata_hip.h`;
   - nvcc's implicit `cuda_runtime.h` include reproduced for HIP units (`-include cuda_runtime.h` in `hip.cmake`), so
     `kv_fp8.hpp` sees `__forceinline__` and `strata_hip.h` defines `HIP_DISABLE_WARP_SYNC_BUILTINS` before
     `<hip/hip_runtime.h>` (Strata's 32-lane shuffle shims stay in use);
   - `engine/cmake/strata_geometry.cmake` checks `STRATA_HIP_GFX906` alongside `STRATA_ENABLE_CUDA` for
     `STRATA_Q4_OPT=1`, so a fresh configure matches a reconfigure;
   - four calls in `engine/src/core/session.cpp` and `verify.cpp` to kernels that every HIP build compiles out are
     skipped on the gfx906 compat layer too (new in v0.2.29; without it the link fails);
   - gfx803 joins gfx900 on the existing fallback for `v_fma_mixlo_f16` in `engine/src/prefill/kernels.cu`;
   - opt-in `STRATA_ARENA_HOSTMALLOC=1` (ignored when `STRATA_ARENA_PIN_GIB=none` is set): the expert arena is allocated
     with `cudaHostAlloc` (`hipHostMalloc`). On gfx8 (40-bit GPU VA) a registered `mmap` range gets a different GPU
     address and copies from it crash in the runtime (`repro/regtest.hip`). If the driver refuses the allocation (about
     13.25 GiB per process on this box, `repro/hmlimit.hip`), the arena falls back to an unregistered mmap arena instead
     of the registered one that would crash (`results/fallback-test/`, `results/v2-verification/`).
   - the figures in this README were measured on v0.2.28 with the same changes. On v0.2.29 one check run on the same
     card gave the same 64 greedy tokens as v0.2.28 (UD-Q2_K_XL, `STRATA_ARENA_PIN_GIB=none`, 21.7 tok/s decode).
3. **Run settings:** `--prefill 4096` (fewer expert re-streams per prompt) and `STRATA_ARENA_PIN_GIB=none` (works for any
   quant size; the recommended default and what every figure above used). `STRATA_ARENA_HOSTMALLOC=1` gives DMA copies
   at the same 8K prefill speed (217 to 219 tok/s), but decode on short prompts was slower in single runs (12.2 to 14.7
   tok/s against 21.9 to 22.5) because experts read over PCIe stall the host loop. Pass `--suffix-draft 0`
   (`SUFFIX_DRAFT=0` in `scripts/04-run.sh`) to switch prompt-lookup drafting off.

## Use it

```sh
scripts/01-build-rocm-gfx803.sh                          # Docker image with the gfx803 runtime + rocBLAS (hours)
MODELS=/path/to/models scripts/02-build-strata.sh        # Strata v0.2.47 + the gfx803 patches, built for gfx803 in that image
# paths below are as seen inside the container: $MODELS is mounted at /models (read-only)
scripts/03-prepare-model.sh UD-Q2_K_XL /models/Qwen4-35B-A3B-UD-Q2_K_XL-00001-of-00002.gguf

# tokenize a prompt into /w/prompt.tokens inside the container (Strata takes token ids, not raw text)
docker exec strata803 python3 -c "import sys; sys.path.insert(0, '/w/strata/terminal/tools'); \
  from strata_tokenizer import Tokenizer; tk = Tokenizer.from_gguf('/w/q4/UD-Q2_K_XL/trunk40.gguf'); \
  open('/w/prompt.tokens', 'w').write(','.join(map(str, tk.encode('The capital of France is Paris. The capital of Italy is'))))"

scripts/04-run.sh UD-Q2_K_XL /models/Qwen4-35B-A3B-UD-Q2_K_XL-00002-of-00002.gguf /w/prompt.tokens   # 64K window
# the engine alone, without prompt-lookup drafting:
SUFFIX_DRAFT=0 scripts/04-run.sh UD-Q2_K_XL /models/Qwen4-35B-A3B-UD-Q2_K_XL-00002-of-00002.gguf /w/prompt.tokens
```

Host requirements: Linux with the in-kernel amdgpu driver (`/dev/kfd` present), Docker with its image store on a disk
with ~100 GB free, 16 GB RAM or more, PCIe ASPM off. See Schaka's README for the card-side notes (VRAM clock at spec).

## The OpenAI server

`strata generate` is not the only way in: the upstream server (`terminal/serve/server.py`) runs on this card with
**native MTP drafting, elastic CPU vision (`strata-vision`) and native tool calling** after two fixes (a `usage()`
format-string SIGSEGV in the engine, and `STRATA_ARENA_PIN_GIB=none`). Tested over multi-hour `opencode` sessions at 96K
context. Configs, stability rules (free VRAM floor and watchdog), commands and measured numbers are in
[docs/SERVE.md](docs/SERVE.md).

## Credits

- [Strata](https://github.com/Niko1221/Strata) by Niko1221 and contributors (MIT).
- gfx803 ROCm runtime and rocBLAS patches: [Schaka/rocm-gfx803](https://github.com/Schaka/rocm-gfx803).
- One-pass prompt attention kernel, PCIe link diagnosis (`v0.6.0`, [issue #2](https://github.com/vramcalculator/strata-gfx803/issues/2), MIT), and nine additional Polaris prefill and decode kernels (`gemm803`, `dense803`, `gdnrec803`, `upmix803`, `scores803`, `up803`, `exp803`, `hc803`, `mmvq803`) plus Polaris `Q4_0 DFlash2` validation (`v0.7.0`, [issue #5](https://github.com/vramcalculator/strata-gfx803/issues/5)): [Max-Korinek](https://github.com/Max-Korinek).
- New writing and prompt kernels (`kq803`, `prod803`, 8 x 8 `upmix803`), `v0.7.1`, on top of the nine from `v0.7.0`: [@Max-Korinek](https://github.com/Max-Korinek) ([#5](https://github.com/vramcalculator/strata-gfx803/issues/5)).
- Draft length settings (`v0.7.1`) and the measurements behind them: [@kaimrdzt](https://github.com/kaimrdzt) ([#8](https://github.com/vramcalculator/strata-gfx803/issues/8)).
- Linux `7.0.x` KFD userptr eviction hang diagnosis and `GPU_PINNED_MIN_XFER_SIZE=4096` fix (`v0.7.0`, [issue #6](https://github.com/vramcalculator/strata-gfx803/issues/6)): [@John-Dekka](https://github.com/John-Dekka) and [@dperez-mulet](https://github.com/dperez-mulet).
- Base of the 16-bit matrix kernels and the gfx8 SDMA patch (`v0.6.0`): [spy1134/rocm-gfx803](https://github.com/spy1134/rocm-gfx803) (MIT).
- OpenAI server `usage()` fix, initial `docs/SERVE.md`, and independent RX 580 `v0.2.29` confirmation (`UD-IQ4_XS` + MTP at `31.5` engine / `26.9` wall tok/s): [@alexinthesky](https://github.com/alexinthesky) (PR #1).
- Independent dual-Polaris (`2x RX 590 8 GB`) and openSUSE Tumbleweed confirmation on `v0.1.0` (`UD-Q4_K_XL` at `38.4` tok/s decode / `306` tok/s prefill with `--layer-split auto`): [@Tttp7k](https://x.com/Tttp7k/status/2132567501611602168).
- Independent RX 580 8 GB + 64 GB DDR5 confirmation of **Qwen 3.8 Flash-Next `IQ3_XXS`** (`100 tok/s` prefill, `17 tok/s` decode, `44 GB` RAM) and 172K-context Qwen 4 + vision runs on `Niko1221/Strata#8332`: [@lazyprogrammerio](https://github.com/lazyprogrammerio).
- Model files: [ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF](https://huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF) and [unsloth/Qwen4-35B-A3B-GGUF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF).
- Earlier attempt: minkiboo's draft [PR #2765](https://github.com/Niko1221/Strata/pull/2765) ran Strata's Qwen 3.6
  engine on an RX 580 in October 2026 (2K context; streamed expert batches hit GPU memory faults).

## License

- Scripts and repros (`scripts/`, `repro/`): MIT, see `LICENSE`.
- Results and documentation (`results/`, `docs/`, this README's text): CC BY 4.0, see `LICENSE-CC-BY-4.0.md`. Credit
  "VRAMCalculator.com" with a link to https://vramcalculator.com/.
- The patch (`patches/`) modifies Strata and stays under Strata's license.
- `patches/strata-v0.2.42-gfx803-kernels.patch`, `patches/strata-v0.2.45-gfx803-kernels.patch`, `patches/strata-v0.2.47-gfx803-kernels.patch` and `patches/kq803.cl` also contain code by Max-Korinek and MIT code by spy1134; see `patches/THIRD-PARTY-LICENSES.txt`.

Copyright (c) 2026 VRAMCalculator.com. See `NOTICE`.
