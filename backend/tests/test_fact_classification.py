"""Invariante: ningun hecho no original se confirma sin revision humana."""

import pytest

from app.domain.carriers import FactClass, ValidationState, validate_classification
from app.domain.errors import HIIPError


def test_original_confirmed_without_review() -> None:
    validate_classification(FactClass.ORIGINAL, ValidationState.CONFIRMED, None)


def test_extracted_confirmed_without_review_fails() -> None:
    with pytest.raises(HIIPError) as exc:
        validate_classification(FactClass.EXTRACTED, ValidationState.CONFIRMED, None)
    assert exc.value.code == "fact_without_review"


def test_extracted_confirmed_with_review() -> None:
    validate_classification(
        FactClass.EXTRACTED, ValidationState.CONFIRMED, "agente piloto"
    )


def test_extracted_pending_review() -> None:
    validate_classification(
        FactClass.EXTRACTED, ValidationState.PENDING_REVIEW, None
    )
