"""Casos de uso de aseguradoras. Solo conocen el dominio y los puertos."""

from app.domain.carriers import Carrier, validate_classification, validate_identity
from app.domain.errors import HIIPError
from app.ports.carriers import CarrierRepository


def register_carrier(repository: CarrierRepository, carrier: Carrier) -> Carrier:
    """Registra una aseguradora validando identificacion y clasificacion."""
    validate_identity(carrier.name, carrier.hios_issuer_id)
    validate_classification(
        carrier.fact_class, carrier.validation_state, carrier.reviewed_by
    )
    existing = repository.get_by_issuer_id(carrier.hios_issuer_id)
    if existing is not None:
        raise HIIPError(
            "duplicate_carrier",
            "Ya existe una aseguradora con ese identificador de emisor.",
            detail=carrier.hios_issuer_id,
            http_status=409,
        )
    return repository.add(carrier)


def list_carriers(repository: CarrierRepository) -> list[Carrier]:
    """Devuelve las aseguradoras registradas."""
    return repository.list_all()
