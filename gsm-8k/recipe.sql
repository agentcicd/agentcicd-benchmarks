DECLARE INPUT target_model AISYSTEM
WITH interface = 'llm.chat'
DEFAULT 'aisystem.target';

DECLARE INPUT model_secret SECRET DEFAULT 'secret.openai';
DECLARE INPUT gsm8k_source DATASET DEFAULT 'https://huggingface.co/datasets/openai/gsm8k/resolve/main/main/test-00000-of-00001.parquet';
DECLARE INPUT sample_size INT DEFAULT 50;
DECLARE INPUT request_timeout_seconds INT DEFAULT 120;
DECLARE INPUT temperature FLOAT DEFAULT 0.0;
DECLARE INPUT max_tokens INT DEFAULT 512;
DECLARE INPUT service_pool POOL
WITH kind = 'service'
DEFAULT {'max_instances': 8, 'timeout_seconds': 120};

LOAD raw_gsm8k FROM gsm8k_source
WITH FORMAT = 'parquet';

CREATE BATCH TABLE sampled_gsm8k
SELECT
  row_number() OVER (ORDER BY question) AS case_id,
  question,
  answer
FROM raw_gsm8k
LIMIT sample_size;

CREATE BATCH TABLE cases
SELECT
  case_id,
  question,
  answer,
  local.gsm8k_reference_answer(answer = answer) AS reference_answer
FROM sampled_gsm8k;

CREATE BATCH TABLE prompts
SELECT
  case_id,
  question,
  answer,
  reference_answer,
  [
    {
      'role', 'system',
      'content', 'You solve grade-school math word problems. Show concise reasoning and end with exactly one line: Final answer: <number>.'
    },
    {
      'role', 'user',
      'content', question
    }
  ] AS messages
FROM cases;

CREATE BATCH TABLE model_responses
SELECT
  case_id,
  question,
  answer,
  reference_answer,
  aisystems.llm.chat(
    aisystem_id = target_model,
    messages = messages,
    secret_id = model_secret,
    request_timeout = request_timeout_seconds,
    temperature = temperature,
    max_tokens = max_tokens
  ) AS response_raw
FROM prompts;

CREATE BATCH TABLE scored
SELECT
  case_id,
  question,
  answer,
  reference_answer,
  CAST(try_variant_get(response_raw, '$.choices[0].message.content') AS STRING) AS response_text,
  local.gsm8k_model_answer(
    response = CAST(try_variant_get(response_raw, '$.choices[0].message.content') AS STRING)
  ) AS predicted_answer
FROM model_responses;

CREATE BATCH TABLE scored_with_correctness
SELECT
  case_id,
  question,
  response_text,
  reference_answer,
  predicted_answer,
  local.gsm8k_exact_match(predicted = predicted_answer, reference = reference_answer) AS correct
FROM scored;

CREATE BATCH TABLE metric_rows
SELECT 'accuracy' AS metric, AVG(CASE WHEN correct THEN 1.0 ELSE 0.0 END) AS value
FROM scored_with_correctness
UNION ALL
SELECT 'correct' AS metric, SUM(CASE WHEN correct THEN 1 ELSE 0 END) AS value
FROM scored_with_correctness
UNION ALL
SELECT 'total' AS metric, COUNT(*) AS value
FROM scored_with_correctness;

CREATE BATCH TABLE issue_rows
SELECT
  case_id AS issue,
  'medium' AS severity,
  'incorrect_answer' AS issue_type,
  concat('Expected ', reference_answer, ', got ', predicted_answer) AS message,
  question,
  response_text
FROM scored_with_correctness
WHERE NOT correct AND predicted_answer IS NOT NULL AND predicted_answer != ''
UNION ALL
SELECT
  case_id AS issue,
  'info' AS severity,
  'extraction_failed' AS issue_type,
  'Could not extract a numeric answer from the model response.' AS message,
  question,
  response_text
FROM scored_with_correctness
WHERE predicted_answer IS NULL OR predicted_answer = '';

PUBLISH metric_rows TO REPORTS WITH (COMPONENT = METRIC);
PUBLISH issue_rows TO REPORTS WITH (COMPONENT = ISSUE);
