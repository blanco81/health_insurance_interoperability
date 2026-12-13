"""Rutas de aseguradoras. Los modelos de transporte son distintos del dominio."""

from fastapi import APIRouter, Depends
from pydantic import BaseModel

from app.adapters.factory import get_carrier_repository
from app.core import current_user
from app.domain.carriers import Carrier, FactClass, ValidationState
from app.ports.carriers import CarrierRepository
from app.services.carriers import list_carriers, register_carrier

carriers_router = APIRouter(tags=["sources"])


class CarrierIn(BaseModel):
    """Alta de aseguradora desde fuente estructurada (PUF)."""

    name: str
    hios_issuer_id: str


class CarrierOut(BaseModel):
    """Aseguradora con su clasificacion de hecho visible."""

    id: int
    name: str
    hios_issuer_id: str
    fact_class: str
    validation_state: str


def to_out(carrier: Carrier) -> CarrierOut:
    """Traduce de la entidad de dominio al contrato de salida."""
    return CarrierOut(
        id=carrier.id or 0,
        name=carrier.name,
        hios_issuer_id=carrier.hios_issuer_id,
        fact_class=carrier.fact_class.value,
        validation_state=carrier.validation_state.value,
    )


@carriers_router.get("/carriers")
def list_endpoint(
    repository: CarrierRepository = Depends(get_carrier_repository),
) -> dict[str, list[CarrierOut]]:
    """Aseguradoras registradas."""
    return {"carriers": [to_out(c) for c in list_carriers(repository)]}


@carriers_router.post("/carriers", status_code=201)
def register_endpoint(
    payload: CarrierIn,
    repository: CarrierRepository = Depends(get_carrier_repository),
    actor: str = Depends(current_user),
) -> CarrierOut:
    """Registra una aseguradora. Los datos de PUF entran como original."""
    carrier = Carrier(
        name=payload.name.strip(),
        hios_issuer_id=payload.hios_issuer_id.strip(),
        fact_class=FactClass.ORIGINAL,
        validation_state=ValidationState.CONFIRMED,
        reviewed_by=actor,
    )
    return to_out(register_carrier(repository, carrier))
