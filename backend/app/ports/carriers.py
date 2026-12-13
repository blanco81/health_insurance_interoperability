"""Puerto de persistencia de aseguradoras.

Los repositorios de PostgreSQL se definen como protocolos de aplicacion.
No cuentan como puertos de servicios externos intercambiables.
"""

from typing import Protocol

from app.domain.carriers import Carrier


class CarrierRepository(Protocol):
    """Contrato que la aplicacion necesita para las aseguradoras."""

    def add(self, carrier: Carrier) -> Carrier:
        """Persiste una aseguradora y la devuelve con su id."""
        ...

    def list_all(self) -> list[Carrier]:
        """Devuelve las aseguradoras registradas."""
        ...

    def get_by_issuer_id(self, hios_issuer_id: str) -> Carrier | None:
        """Busca por identificador de emisor, para no duplicar al recargar."""
        ...
