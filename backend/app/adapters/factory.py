"""Cableado puerto -> adaptador. Unico punto donde se decide la implementacion."""

from collections.abc import Generator

from fastapi import Depends
from sqlalchemy.orm import Session

from app.adapters.db.carriers import SqlAlchemyCarrierRepository
from app.adapters.db.session import SessionLocal
from app.ports.carriers import CarrierRepository


def get_db() -> Generator[Session]:
    """Abre una sesion por peticion y la cierra al terminar."""
    session = SessionLocal()
    try:
        yield session
    finally:
        session.close()


def get_carrier_repository(
    session: Session = Depends(get_db),
) -> CarrierRepository:
    """Inyecta el adaptador que implementa el puerto de aseguradoras."""
    return SqlAlchemyCarrierRepository(session)
