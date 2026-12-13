"""Modelos ORM. El dominio no los conoce: el repositorio traduce entre ambos."""

import sqlalchemy as sa
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class Base(DeclarativeBase):
    """Base declarativa de los modelos del backend."""


class CarrierORM(Base):
    """Tabla carrier."""

    __tablename__ = "carrier"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    name: Mapped[str] = mapped_column(sa.String(200), nullable=False)
    hios_issuer_id: Mapped[str] = mapped_column(sa.String(20), nullable=False, unique=True)
    fact_class: Mapped[str] = mapped_column(sa.String(20), nullable=False)
    validation_state: Mapped[str] = mapped_column(sa.String(20), nullable=False)
    reviewed_by: Mapped[str | None] = mapped_column(sa.String(100), nullable=True)
    source_version_id: Mapped[int | None] = mapped_column(nullable=True)
