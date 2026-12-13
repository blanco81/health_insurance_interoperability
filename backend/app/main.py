"""Punto de entrada HTTP. /health sin prefijo para Docker; negocio bajo /api/v1."""

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse

from app.adapters.http.carriers import carriers_router
from app.core import get_settings
from app.domain.errors import HIIPError
from app.telemetry import init_telemetry


def create_app() -> FastAPI:
    """Construye la aplicacion: errores, salud y routers."""
    settings = get_settings()
    app = FastAPI(title=f"{settings.app_name} API del piloto", version="0.1.0")

    @app.exception_handler(HIIPError)
    def handle_error(_request: Request, exc: HIIPError) -> JSONResponse:
        """Formato unico de error: codigo, mensaje, detalle."""
        return JSONResponse(
            status_code=exc.http_status,
            content={
                "codigo": exc.code,
                "mensaje": exc.message,
                "detalle": exc.detail,
            },
        )

    @app.get("/health", tags=["health"])
    @app.get("/api/v1/health", tags=["health"])
    def health() -> dict[str, str]:
        """Comprobacion de vida (ADR-024)."""
        return {"status": "ok", "service": "api"}

    app.include_router(carriers_router, prefix="/api/v1")

    if settings.cors_origins:
        from fastapi.middleware.cors import CORSMiddleware

        app.add_middleware(
            CORSMiddleware,
            allow_origins=settings.cors_origins,
            allow_methods=["*"],
            allow_headers=["*"],
        )

    init_telemetry(app)
    return app


app = create_app()
