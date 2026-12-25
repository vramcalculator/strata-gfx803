# Strata v0.2.42 on gfx803: Polaris kernels and the Performance / Normal mode

- **Date:** 25 December 2026
- **Machine:** Intel Core i5-6600, 16 GB DDR4-2133, RX 580 8 GB, Ubuntu 26.04, PCIe link held at 8 GT/s x16
- **Model:** Qwen 4 35B-A3B `GSQ-RCO-IQ3_S`, built-in MTP, int8 KV cache
- **Upstream:** `Niko1221/Strata` `v0.2.42`, Qwen 4 engine `0.1.94`

## Prompt reading against v0.5.0

Time to first token on the same prompts, each release with its own launcher. Two fresh starts each, 32K context.

| Prompt | v0.5.0 (Strata 0.2.37) | v0.6.0 kernels | Prefill |
|---|---:|---:|---:|
| about 1,100 tokens | 6.5 and 7.1 s | 4.5 and 4.5 s | 163 to 245 tok/s (+50%) |
| about 2,100 tokens | 11.3 and 12.6 s | 8.4 and 9.7 s | 179 to 237 tok/s (+32%) |
| about 6,300 tokens (two prompts per start) | 31.2 to 34.3 s | 23.3 to 23.8 s | 194 to 269 tok/s (+39%) |

Prefill here is prompt tokens divided by the time to first token, averaged.

These runs had `STRATA_HC_Q8` off. It acts on replies, not on prompt reading.

**Replies: no gain over v0.5.0 is claimed.** With `STRATA_HC_Q8` off, one v0.5.0 start averaged 28.7 tok/s and two v0.6.0 starts 27.2 and 30.7.

## 8,000-token prompt, inside v0.2.42

| Kernels | Prompt speed |
|---|---:|
| none of ours (`normal` mode) | 231.7 tok/s |
| matrix and int8 expert kernels | 283.6 tok/s |
| plus the one-pass attention kernel (`performance` mode) | 301.5 and 302.1 tok/s |

## Do the kernels change answers?

- **Prompt kernels:** next-word probabilities on 15 prompts, compared with the engine's own word-by-word read. Same top word on 14 of 15 with the kernels and 11 of 15 without. A small sample: it shows no loss, not a gain.
- **`STRATA_HC_Q8` (on in `performance`):** stores one group of weights in 8 bits instead of 16. On 4,995 scored positions in five texts, perplexity rose 1.3 to 1.7 percent, about twice the margin of error, and the top word differed in 6 percent of positions. Moving work between CPU and GPU changes the top word just as often, with 0.1 percent on perplexity. Replies were about 10 percent faster in our runs.
- `normal` mode turns all of it off.

## Also run

- 98K context with MTP and image reading: code, tool call, long prompt and image, in `performance` (7,297 MiB peak) and `normal` (7,690 MiB).
- One OpenCode session on the `performance` settings, 98K context with MTP and picture reading: 36 requests, 53,300 tokens, 30.7 tok/s replies, 248 to 289 tok/s prompt reading on requests with 3,000+ new tokens, largest prompt 64,439 tokens, no errors. Pictures are read on the CPU and took 14 to 97 s each.

- Inkling 2 Mini `SQ-10`: self-check passed and it answered through the server at 5.7 to 6.2 tok/s, the same speed as before.

**Inkling fix:** the downloads up to v0.5.0 lacked one library (`libomp.so`), so Inkling 2 Mini could stop with "cannot open shared object file" on other PCs. It is included now.

Not re-run on this release: Qwen 3.6 and Flash-Next. Their engines are the ones from v0.5.0. The mode affects Qwen 4 only.
