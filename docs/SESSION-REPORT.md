# Reporting a real agent session (OpenCode and similar)

The benchmark tables in the README are short, fixed runs: 3 fresh starts, 256 new tokens. An agent session is different. It has long replies, tool calls, reused context and automatic compaction. Report the two separately and never mix them in one average.

This is how the OpenCode sessions in this repo are counted.

## Get the numbers

Strata writes one `strata serve: prompt ...` line per request in its engine log. The path is the `log` entry of your server config. To find it: `grep -rl "strata serve: prompt" ~ --include="*.log" 2>/dev/null`

```sh
python3 scripts/session-report.py /path/to/engine.log
```

The script reads only those lines. It prints numbers, no prompts and no file names. If the log also holds other work, keep only your session with `--from N --to N` (request numbers, first = 1).

## How it counts

| Measure | Rule | Why |
|---|---|---|
| Reply speed, whole session | all tokens written / all writing time | long replies weigh as much as they should |
| Reply speed per request | median, lowest and highest, replies of 100+ tokens | a 4-token reply says nothing about speed |
| Prefill | median, lowest and highest, requests with 3,000+ **new** tokens | reused context is not read again, and small reads are mostly start-up time |

Compaction and tool calls stay in. They are part of the session.

## Keep it fair

1. Report the whole session, slow requests, retries and errors included.
2. To compare two versions, give both the same job, model file, context and options. Drafting makes predictable code much faster than prose, so different jobs give different speeds.
3. Start the server fresh for each version and close other programs that use the card.
4. Check the PCIe link while it answers: `./pcie-link-lock.sh status` (in the `v0.6.0` download). At 2.5 GT/s the numbers are not comparable.
5. Say if RAM ran out and the PC was swapping.

## Template

```
Release and mode:        v0.6.0, Performance
Model file:              Qwen4-35B-A3B GSQ-RCO-IQ3_S
Card / CPU / RAM:
OS and kernel:
Context and options:     (the "args" of your config, no API key)
Pictures on:             yes / no
PCIe link while busy:    8 GT/s
Job:                     one or two lines
Length:                  hours, compactions, crashes or errors

(table printed by session-report.py)
```

## Our two sessions, counted this way

RX 580 8 GB, i5-6600, 16 GB DDR4-2133, about 98K context, MTP and picture reading on. The jobs were different, so this is not a strict A/B. The strict one is in [results/0242-native/SUMMARY.md](../results/0242-native/SUMMARY.md).

| Measure | `v0.5.0` | `v0.6.0`, Performance |
|---|---:|---:|
| Requests (cancelled) | 119 (0) | 36 (0) |
| Tokens written | 180,426 | 53,300 |
| Reply speed, whole session (all tokens / all writing time) | 30.6 tok/s | 30.7 tok/s |
| Reply speed per request, replies of 100+ tokens: median (lowest to highest) | 30.2 tok/s (21.7 to 37.1) | 31.3 tok/s (26.9 to 37.4) |
| Prefill, requests with 3,000+ new tokens: median (lowest to highest) | 205 tok/s (185 to 218) | 267 tok/s (248 to 289) |
| Largest prompt | 64,483 tokens | 64,439 tokens |
