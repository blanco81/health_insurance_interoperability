"""Errores del dominio y la aplicacion, con formato unico de respuesta."""


class HIIPError(Exception):
    """Error con codigo, mensaje y detalle, independiente del transporte."""

    def __init__(
        self,
        code: str,
        message: str,
        detail: str = "",
        http_status: int = 400,
    ) -> None:
        self.code = code
        self.message = message
        self.detail = detail
        self.http_status = http_status
        super().__init__(message)
