# Qwen4-35B-A3B GSQ-RCO IQ3_S results (Strata v0.2.29 on RX 580 8 GB)

Measured on 8 Dec 2026 on Intel Core i5-6600 (4 cores), 16 GB DDR4-2133 (15.06 GiB usable RAM), Sapphire Nitro+ RX 580 8 GB GDDR5 (PCIe 3.0 x16), Ubuntu 26.04, desktop running (`231 MiB` idle VRAM).

## Model files

From [ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF](https://huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF):

- Model file: `Qwen4-35B-A3B-GSQ-RCO-IQ3_S-00001-of-00002.gguf` (`16,613,949,728` B, `3.50 bpw` over 34.53B weights)
- Shared n-gram table (SSD on demand): `ngram/Qwen4-35B-A3B-ngram-Q8_0.gguf` (`21,760,487,616` B)
- Vision projector (CPU `strata-vision`): `mmproj-Qwen4-35B-A3B-BF16.gguf` (`902,822,048` B)

Prepared for Strata v0.2.29 (engine `0.1.77`) with `qwen4_split_gguf.py`, `iq_pack.py --compat-bf16`, `make_profile.py`, and `qwen4_mtp_rt.py --experts native` (built-in `blk.40` native Q4_K/Q4_K draft layer, `582 MiB` VRAM at CLI load, `657 MiB` in server mode; `12.22 GiB` expert arena in RAM with `STRATA_ARENA_PIN_GIB=none`).

## Files in this folder

| File | What it records |
|---|---|
| `strata-64k-summary.txt` | Strata v0.2.29, no MTP, 64K window, `--kv int8 --prefill 4096`, `STRATA_ARENA_PIN_GIB=none`, 256 new tokens, 3 fresh starts per prompt (18 runs total: `code1k`, `code8k`, `prose1k`, `prose1k_nosfx`, `prose8k`, `prose8k_nosfx`). Note: a POSIX shell variable collision in the harness loop stamped the `r*` suffix on some labels, while every `RESULT` line carries the exact run timings. |
| `strata-64k-mtp-summary.txt` | Strata v0.2.29 + built-in `blk.40` MTP (`--spec 3 --spec-min-p 0.5`), 64K window, single fresh runs (`prose1k_nosfx`: `24.81`, `prose1k`: `27.47`, `prose8k_nosfx`: `26.04`, `code1k`: `27.87`, `code8k`: `28.77 tok/s`), plus VRAM and expert-cache slot lines (`2,639` slots at 64K). |
| `llama-64k.jsonl` | `llama.cpp` Vulkan b12974 on the same `IQ3_S` + `ngram-Q8_0` files, `-c 65536 --n-cpu-moe 29 -fa on -ctk q8_0 -ctv q8_0 -ub 2048`, 3 fresh starts each (`code1k`, `code8k`, `prose1k`, `prose8k`). |
| `cmp_strata.txt`, `cmp_llama.txt` | Greedy 64-token comparison on the same files and prompt token IDs: `prompt1` (capitals) matches **64 of 64 tokens** identically; `prose1k` matches the first 5 tokens before rounding divergence. |
| `sgemm-ab-summary.txt` | Controlled A/B testing `STRATA_RDNA2_SGEMM=all` (FP32 SGEMM via `hipblasSgemm`) at `--vram-reserve-mib 256` and `512` with `STRATA_PREFILL_TIMING=1`. Proves FP32 SGEMM is **1.70x to 1.92x slower** on gfx803 (`108.0 -> 56.3-57.3 tok/s` at 1K, `214.9 -> 125.1-126.4 tok/s` at 8K). |
| `vision-server.log` | End-to-end verification of `terminal/serve/server.py` with `GSQ-RCO IQ3_S`, `blk.40` MTP, elastic CPU `strata-vision` (`gpu: false`, 4 CPU threads), image-hash cache reuse on turn 2, and a native `save_note` tool call (`24.5` to `28.1 tok/s`). |
