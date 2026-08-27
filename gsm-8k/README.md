# GSM8K

GSM8K evaluates multi-step grade-school math reasoning. The recipe loads the official Hugging Face `openai/gsm8k` parquet split directly over HTTPS, prompts a configured target model, extracts the final numeric answer, and publishes exact-match metrics.

## Data

Default data source:

```text
https://huggingface.co/datasets/openai/gsm8k/resolve/main/main/test-00000-of-00001.parquet
```

The train split is available at:

```text
https://huggingface.co/datasets/openai/gsm8k/resolve/main/main/train-00000-of-00001.parquet
```

The loaded rows expose `question` and `answer`. GSM8K answers contain a worked solution followed by a final answer marker such as `#### 42`.

## Configure

Set `target_model` in `inputs.yaml` to the provider/model you want to evaluate. Set `model_secret` to the matching secret reference; the default is `secret.openai`, which maps to the `openai` entry in `secrets.yaml`.

For source runs, export the environment variable referenced by `secrets.yaml`:

```bash
export OPENAI_API_KEY="..."
```

Keep the `target_model` and `model_secret` values aligned with `secrets.yaml`. The checked-in `secrets.yaml` documents the required secret shape without storing real credentials.

Use `sample_size` for smoke runs before running the full test split.

## Run

```bash
agentcicd run gsm-8k --watch
agentcicd ui serve gsm-8k
```

## Published Results

The recipe publishes:

- `accuracy`: exact final-answer match rate.
- `correct`: count of correct rows.
- `total`: scored row count.
- issue rows for incorrect answers and extraction failures.
