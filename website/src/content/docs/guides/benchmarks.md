---
title: Benchmarks
---
Microbenchmarks measured on this machine.

- OS: linux
- CPU cores: 12
- Dart: 3.14.4
- Seed: 42
- Iterations: 20000
- Warmup: 2000
- Rounds: 3
- Best-of: 1

## Core operations
Competitor for humanize: `filesize`
| Task | ByteConverter (ops/s) | filesize (ops/s) |
| --- | --- | --- |
| Humanize (SI, bytes) | 3.4M | 4.1M |
| Humanize (SI, bytes, locale+grouping) | 2.6M | — |
| Humanize (IEC, bits) | 3.4M | — |
| Parse (sizes) | 10.8M | — |
| Rate humanize (/min) | 4.5M | — |
| Compound (mixed units) | 1.4M | — |
| BigByteConverter humanize | 2.6M | — |
| Humanize localized (en) | 2.6M | — |
| Pattern formatting | 766.3k | — |


## Streaming quantiles
| Task | Throughput (ops/s) |
| --- | --- |
| P² ingest ops/s | 1.4M |
| TDigest ingest ops/s | 599.8k |


## Competitor coverage
| Feature | ByteConverter | Competitor(s) | Included? |
| --- | --- | --- | --- |
| Humanize (SI, bytes) | Yes | `filesize` | Yes |
| Humanize (IEC, bits) | Yes | — | — |
| Pattern formatting | Yes | — | — |
| Compound formatting | Yes | — | — |
| Parsing sizes | Yes | — | — |
| Parsing data rates | Yes | — | — |
| Rate humanize | Yes | — | — |
| BigInt precision | Yes | — | — |
| Streaming quantiles | Yes (P², TDigest) | — (external TDigest libs may exist) | Compared internal P² vs TDigest |


## Notes
- Methodology: median of ROUNDS timed rounds over ITERATIONS iterations, after ~WARMUP warmup calls; overall result is best-of BESTOF runs.
- Values: ROUNDS=3, ITERATIONS=20000, WARMUP=2000, BESTOF=1, SEED=42
- The competitor `filesize` is a focused formatter for SI bytes and returns a string; it does not handle IEC bits, compound, parsing, or rates.
- ByteConverter supports many options (IEC/SI/JEDEC, bits/bytes, locale/grouping, NBSP, fixed width, patterns, compound, parsing, rates, BigInt). Some options (e.g., locale/grouping) add overhead as shown in the locale+grouping row.
- Microbenchmarks can vary across machines and runs. Consider running this script locally to compare on your environment.
- Repro tips (Windows): use High Performance/Ultimate power plan, plug in AC power on laptops, close background apps, and run a few times (best-of) to reduce scheduler noise.
