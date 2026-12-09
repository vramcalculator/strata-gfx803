# The OpenAI server on gfx803

`scripts/04-run.sh` drives the engine's `generate` path (token ids in, text out). Strata also ships an OpenAI-compatible
server (`terminal/serve/server.py`: `/v1/models`, `/v1/chat/completions`, `/v1/responses`, Anthropic `/v1/messages`,
native tool calls, MCP), and it runs on an RX 580 8 GB with **native MTP drafting and elastic CPU vision (`strata-vision`)**
once two things are fixed. Both fixes are needed: without them the engine dies during start-up of the serve path.

Verified on two separate RX 580 8 GB machines running Strata v0.2.29 and ROCm 10.1 from
[Schaka/rocm-gfx803](https://github.com/Schaka/rocm-gfx803):

- **Long agent loops (`GSQ-RCO IQ3_S` + `blk.40` MTP + CPU `strata-vision`, 96K context):** i5-6600 (4 cores), 16 GB
  DDR4, SATA SSD, desktop running (`231 MiB` idle VRAM). Served two multi-hour `opencode` sessions over LAN (**133
  completed turns, 190 tool calls, 97.6K peak context, 25.5 to 26.7 tok/s median live decode, 9 to 12 s median warm turn
  wait**). Vision check log: `results/gsq-rco-iq3s/vision-server.log` (`24.5` to `28.1 tok/s` with image-hash cache reuse
  and native tool calls).
- **32K serve (`UD-IQ4_XS` + MTP, contributed by [@alexinthesky](https://github.com/alexinthesky)):** i7-5820K (6C/12T),
  30 GB DDR4, SATA SSD. Decode `31.5 tok/s` engine / `26.9 tok/s` wall through the server (`--spec 2`,
  `--expert-cache 2100`, 256 tokens), prefill `213 tok/s`, native tool calls.

## 1. The usage() SIGSEGV (engine, every build)

`engine/src/program/generate.cpp` prints its help through `fprintf(stderr, "...")`, and the `--deterministic`
description contains a literal percent sign: `"Decode about 3% slower"`. `printf` reads `% s` as a conversion and
dereferences a garbage vararg. So:

- `strata --help` segfaults (after printing part of the text);
- every error path that calls `usage()` (an unknown argument, `"--tokens is required"`) crashes before the reason
  reaches stderr, which hides the real problem.

`patches/0002-strata-v0.2.29-usage-percent.patch` escapes it (`3%%`); `scripts/02-build-strata.sh` applies it after the
gfx803 patch. This is an upstream bug independent of gfx803.

## 2. The expert arena must not be pinned on gfx8

With the default arena the serve path segfaults right after `expert cache ... PROFILE`, in
`strata::core::ExpertCache::fill_slot_blocking` -> `hipMemcpy` -> libc. On gfx8 (40-bit GPU VA) a registered `mmap`
range receives a different GPU address, and copies out of it crash in the runtime (the same reason the CLI recipe uses
`STRATA_ARENA_PIN_GIB=none`). The engine reads it from the environment, so a server config must carry it:

```json
"env": {
  "STRATA_ARENA_PIN_GIB": "none",
  "STRATA_WATCHDOG_S": "180"
}
```

`STRATA_ARENA_HOSTMALLOC=1` is the other arm; it decodes more slowly on short prompts.

## 3. Enabling MTP drafting and CPU vision (both work on gfx803)

Earlier notes on v0.2.28 / early v0.2.29 stated that MTP and vision were unavailable on this build. Both work cleanly on
v0.2.29:

### Native MTP drafting (`blk.40`)

Extract the built-in `blk.40` draft layer from the Qwen 4 GGUF into a native Q4_K runtime folder:

```sh
docker exec strata803 python3 /w/strata/terminal/tools/qwen4_mtp_rt.py \
  --gguf /models/Qwen4-35B-A3B-GSQ-RCO-IQ3_S-00001-of-00002.gguf \
  --out /w/q4/gsq_iq3s/mtp-rt-blk40 --experts native
```

Pass `"--mtp", "/w/q4/gsq_iq3s/mtp-rt-blk40", "--spec", "3", "--spec-min-p", "0.5"` in `args`. On `GSQ-RCO IQ3_S`, the
draft layer takes `657 MiB` of VRAM in serve mode (`582 MiB` in CLI) and `--expert-cache auto` loads it cleanly. On
larger `UD-IQ4_XS` experts, `@alexinthesky` found that the engine's auto pre-check was conservative about MTP VRAM and
explicitly passed `"--expert-cache", "2100"` with `"--spec", "2"`.

### Elastic CPU vision (`strata-vision`)

Build Strata's standalone CPU vision tower inside the container (about 15 seconds, `540 KiB` binary):

```sh
docker exec strata803 sh -c 'cmake -S /w/strata/terminal/tools/vision -B /w/strata/build-vision \
  -G Ninja -DCMAKE_BUILD_TYPE=Release -DSTRATA_PORTABLE=OFF && cmake --build /w/strata/build-vision -j'
```

Download `mmproj-Qwen4-35B-A3B-BF16.gguf` (`0.90 GB`), add `"--vision"` to `args`, and add the `"vision"` block below
with `"gpu": false` and `"elastic": true`. Keeping vision on the CPU avoids competing for 8 GB VRAM, elastic mode
unloads the tower back down to ~6 MiB RSS when idle, and `server.py` hashes images so follow-up turns reuse embeddings
with zero re-encode time (`results/gsq-rco-iq3s/vision-server.log`).

## 4. Critical stability rules for long agent loops on 8 GB VRAM / 16 GB RAM

Short 256-token tests pass with almost zero VRAM left. Multi-hour coding sessions do not:

1. **Keep at least ~512 MiB of free VRAM after verify windows.** At `128K` with `--vram-reserve-mib 256` and
   `--prefill 4096`, only `196 MiB` of VRAM stayed free at request start, and the engine stalled twice during a 2-hour
   `opencode` run (a 60 s watchdog abort at 42K tokens and a layer-22 verify timeout at 62K). Dropping to **96K
   (`--max-context 98304`) with `--vram-reserve-mib 576` and `--prefill 2048`** raised free VRAM to **`602 MiB` (`526 MiB`
   after verify windows)** and eliminated VRAM stalls completely. Because the smaller KV cache and prefill scratch freed
   more memory than the higher reserve took, the GPU expert cache actually grew from `1,954` to **`2,032` slots**
   (`2.42 GiB`).
2. **Raise the stall watchdog on SATA SSDs (`STRATA_WATCHDOG_S=180`).** Qwen 4 reads its n-gram (PLE) table directly
   from disk. On a DRAM-less SATA SSD, slow random 4 KiB reads during a cold long-prompt prefill chunk can exceed the
   default 60 s watchdog and trip a false abort. Keep `--ple-io direct` on SATA SSDs (Strata warns `--ple-io mmap` is
   slower on SATA) and use `--prefill 2048` + `STRATA_WATCHDOG_S=180`.
3. **Match your client's context cap to the server.** If running `--max-context 98304`, set your coding client's limit
   to `98304` (`81920` input + `16384` output) so compaction triggers cleanly before the server ceiling.
4. **16 GB RAM + CPU vision note:** `GSQ-RCO IQ3_S` locks `12.22 GiB` of experts in RAM (`14.2 GiB` total resident).
   When elastic CPU `strata-vision` loads the `902 MiB` BF16 vision tower on a 16 GB host, Linux pushed ~715 MiB into
   swap and caused the single layer-1 verify timeout during the 2-hour JS session (`server.py` auto-restarted in ~47 s,
   vision unloaded back to idle, and `opencode` resumed on its own). Keeping `"max_tokens": 300` (instead of 512+) to
   bound per-image compute/RAM spikes and closing the desktop session (or running on 32 GB RAM) reduces that swap
   pressure.

## Configs

### Recommended 96K agentic config (`GSQ-RCO IQ3_S` + `blk.40` MTP + CPU vision)

This is the exact 96K config (`elastic_idle_s: 30`, `max_tokens: 300`) that ran the Blender wrap-up and the full 2-hour
JS agent session (the earlier 3-turn `results/gsq-rco-iq3s/vision-server.log` smoke test used `60` and `512`):

```json
{
  "exe": "/w/strata/build-803-q4/strata",
  "args": [
    "--pack", "/w/q4/gsq_iq3s/pack",
    "--native", "/w/q4/gsq_iq3s/trunk40.gguf",
    "--native-dense-gguf", "/w/q4/gsq_iq3s/trunk40.gguf",
    "--ple-gguf", "/models/Qwen4-35B-A3B-ngram-Q8_0.gguf",
    "--expert-profile", "/w/q4/gsq_iq3s/expert-profile.bin",
    "--expert-cache", "auto",
    "--mtp", "/w/q4/gsq_iq3s/mtp-rt-blk40",
    "--spec", "3", "--spec-min-p", "0.5",
    "--kv", "int8", "--prefill", "2048",
    "--max-context", "98304", "--vram-reserve-mib", "576",
    "--vision"
  ],
  "cwd": "/w/strata",
  "tokenizer": "/w/q4/gsq_iq3s/pack/tokenizer",
  "model_name": "qwen4exp_q4_lite",
  "log": "/w/engine.log",
  "env": {
    "STRATA_ARENA_PIN_GIB": "none",
    "STRATA_WATCHDOG_S": "180"
  },
  "vision": {
    "exe": "/w/strata/build-vision/bin/strata-vision",
    "mmproj": "/models/mmproj-Qwen4-35B-A3B-BF16.gguf",
    "model": "/w/q4/gsq_iq3s/trunk40.gguf",
    "gpu": false,
    "elastic": true,
    "elastic_idle_s": 30,
    "max_tokens": 300,
    "threads": 4
  }
}
```

### 32K config for 30+ GB RAM hosts (`UD-IQ4_XS` + MTP, `@alexinthesky`)

```json
{
  "exe": "/w/strata/build-803-q4/strata",
  "args": [
    "--pack", "/w/q4/UD-IQ4_XS/pack",
    "--native", "/w/q4/UD-IQ4_XS/trunk40.gguf",
    "--native-dense-gguf", "/w/q4/UD-IQ4_XS/trunk40.gguf",
    "--ple-gguf", "/models/Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf",
    "--expert-profile", "/w/q4/UD-IQ4_XS/expert-profile.bin",
    "--expert-cache", "2100",
    "--mtp", "/w/mtp-rt-q4",
    "--kv", "int8", "--spec", "2", "--prefill", "4096",
    "--max-context", "32768", "--vram-reserve-mib", "256"
  ],
  "cwd": "/w/strata",
  "tokenizer": "/w/q4/UD-IQ4_XS/pack/tokenizer",
  "model_name": "qwen4exp_q4_lite",
  "log": "/w/engine.log",
  "env": { "STRATA_ARENA_PIN_GIB": "none" }
}
```

`model_name` must be the q4-lite build name (`qwen4exp_q4_lite`) so `terminal/serve/qwen4_kind.py` takes the `.strata`
path. The server starts the engine as `[exe, "--serve", *args]`.

## Run

```sh
# dependencies the release installs into .venv; a bare image needs them too
docker exec strata803 pip3 install -q --break-system-packages -r /w/strata/terminal/requirements.txt
docker exec strata803 apt-get install -y -qq libdrm2 libdrm-amdgpu1

docker exec strata803 sh -c 'cd /w/strata/terminal && LD_LIBRARY_PATH=/opt/rocm/lib \
  PYTHONPATH=/w/strata/terminal python3 serve/server.py --engine strata \
  --config /w/cfg.json --host 0.0.0.0 --port 8090'
```

The container needs `--device=/dev/kfd --device=/dev/dri` and the `video`/`render` groups, as
`scripts/02-build-strata.sh` already sets. Publish the port (`-p 8090:8090`) or forward it over SSH before a client off
the host can reach it.
