"""Aseguradoras: entidad y reglas de clasificacion de hechos.

Slice vertical de referencia del esqueleto (ADR-022). Sin frameworks.
Los valores de fact_class y validation_state son literales del documento.
"""

from dataclasses import dataclass
from enum import Enum

from app.domain.errors import HIIPError


class FactClass(str, Enum):
    """Clasificacion obligatoria de todo dato almacenado."""

    ORIGINAL = "original"
    EXTRACTED = "extraido"
    NORMALIZED = "normalizado"
    DERIVED = "derivado"
    INFERRED = "inferido"
    ESTIMATED = "estimado"
    SIMULATED = "simulado"


class ValidationState(str, Enum):
    """Estados de validacion."""

    PENDING_REVIEW = "pendiente_revision"
    CONFIRMED = "confirmado"
    REJECTED = "rechazado"


@dataclass
class Carrier:
    """Aseguradora emisora. Los datos del piloto provienen de PUFs estructurados."""

    name: str
    hios_issuer_id: str
    id: int | None = None
    fact_class: FactClass = FactClass.ORIGINAL
    validation_state: ValidationState = ValidationState.CONFIRMED
    reviewed_by: str | None = None


def validate_identity(name: str, hios_issuer_id: str) -> None:
    """Toda aseguradora necesita nombre e identificador de emisor."""
    if not name.strip():
        raise HIIPError("empty_name", "El nombre de la aseguradora no puede estar vacio.")
    if not hios_issuer_id.strip():
        raise HIIPError(
            "empty_issuer_id",
            "Falta el identificador de emisor (HIOS/Issuer ID).",
        )


def validate_classification(
    fact_class: FactClass,
    validation_state: ValidationState,
    reviewed_by: str | None,
) -> None:
    """Un dato que no es original solo se confirma con revision humana."""
    if (
        validation_state is ValidationState.CONFIRMED
        and fact_class is not FactClass.ORIGINAL
        and not reviewed_by
    ):
        raise HIIPError(
            "fact_without_review",
            "Un dato extraido no puede pasar a confirmado sin revision humana.",
            detail=f"fact_class={fact_class.value}",
            http_status=409,
        )
