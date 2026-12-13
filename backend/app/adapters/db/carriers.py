"""Implementacion SQLAlchemy del puerto CarrierRepository."""

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.adapters.db.models import CarrierORM
from app.domain.carriers import Carrier, FactClass, ValidationState


def to_domain(orm: CarrierORM) -> Carrier:
    """Traduce del modelo ORM a la entidad de dominio."""
    return Carrier(
        id=orm.id,
        name=orm.name,
        hios_issuer_id=orm.hios_issuer_id,
        fact_class=FactClass(orm.fact_class),
        validation_state=ValidationState(orm.validation_state),
        reviewed_by=orm.reviewed_by,
    )


class SqlAlchemyCarrierRepository:
    """Adaptador del puerto sobre una sesion inyectada."""

    def __init__(self, session: Session) -> None:
        self._session = session

    def add(self, carrier: Carrier) -> Carrier:
        orm = CarrierORM(
            name=carrier.name,
            hios_issuer_id=carrier.hios_issuer_id,
            fact_class=carrier.fact_class.value,
            validation_state=carrier.validation_state.value,
            reviewed_by=carrier.reviewed_by,
        )
        self._session.add(orm)
        self._session.commit()
        self._session.refresh(orm)
        return to_domain(orm)

    def list_all(self) -> list[Carrier]:
        return [to_domain(o) for o in self._session.scalars(select(CarrierORM))]

    def get_by_issuer_id(self, hios_issuer_id: str) -> Carrier | None:
        orm = self._session.scalar(
            select(CarrierORM).where(CarrierORM.hios_issuer_id == hios_issuer_id)
        )
        return to_domain(orm) if orm is not None else None
