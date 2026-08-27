from __future__ import annotations

import re
from decimal import Decimal, InvalidOperation

from agentcicd import Bool, Str, function


_FINAL_ANSWER_RE = re.compile(r"####\s*([-+]?\$?\d[\d,]*(?:\.\d+)?)")
_NUMBER_RE = re.compile(r"[-+]?\$?\d[\d,]*(?:\.\d+)?")


@function
def gsm8k_reference_answer(answer: Str) -> Str:
    """Extract the GSM8K final answer after the #### marker."""
    match = _FINAL_ANSWER_RE.search(answer or "")
    if match:
        return _normalize_number(match.group(1))
    numbers = _NUMBER_RE.findall(answer or "")
    return _normalize_number(numbers[-1]) if numbers else ""


@function
def gsm8k_model_answer(response: Str) -> Str:
    """Extract the last numeric answer from a model response."""
    text = response or ""
    marker_match = _FINAL_ANSWER_RE.search(text)
    if marker_match:
        return _normalize_number(marker_match.group(1))
    answer_match = re.search(r"(?is)(?:final answer|answer)\s*(?:is|:)?\s*([-+]?\$?\d[\d,]*(?:\.\d+)?)", text)
    if answer_match:
        return _normalize_number(answer_match.group(1))
    numbers = _NUMBER_RE.findall(text)
    return _normalize_number(numbers[-1]) if numbers else ""


@function
def gsm8k_exact_match(predicted: Str, reference: Str) -> Bool:
    return bool(predicted) and bool(reference) and predicted == reference


def _normalize_number(value: str) -> str:
    cleaned = value.strip().replace("$", "").replace(",", "")
    try:
        number = Decimal(cleaned)
    except InvalidOperation:
        return cleaned
    normalized = number.normalize()
    if normalized == normalized.to_integral():
        return str(normalized.quantize(Decimal(1)))
    return format(normalized, "f").rstrip("0").rstrip(".")

