# AgentCICD Benchmarks

This repository contains runnable AgentCICD benchmark projects. Each benchmark is a directory with its own `recipe.sql`, optional fixtures, and benchmark-specific notes.

## Benchmarks

| Benchmark | Purpose | Data source |
| --- | --- | --- |
| [`gsm-8k`](gsm-8k/) | Grade-school math reasoning with exact final-answer scoring. | Hugging Face `openai/gsm8k` parquet files. |

## Layout

```text
<benchmark>/
  recipe.sql
  README.md
  inputs.yaml
  secrets.yaml
  fixtures/
```

Run a benchmark from source with AgentCICD:

```bash
agentcicd run <benchmark> --watch
agentcicd ui serve <benchmark>
```
