"""Configuracion por entorno y usuario implicito del piloto."""

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict

PILOT_USER = "agente piloto"


class Settings(BaseSettings):
    """Precedencia: variable de entorno real > archivo .env > valor por defecto."""

    model_config = SettingsConfigDict(
        env_file=".env", env_file_encoding="utf-8", extra="ignore"
    )

    app_name: str = "HIIP"
    plan_year: int = 2026
    database_url: str = "postgresql+psycopg://hiip:hiip@localhost:5432/hiip"
    redis_url: str = "redis://localhost:6379/0"
    neo4j_uri: str = "bolt://localhost:7687"
    neo4j_user: str = "neo4j"
    neo4j_password: str = ""
    cors_origins: list[str] = []
    generation_adapter: str = "reglas"
    otel_enabled: bool = False
    otel_endpoint: str = "http://localhost:3010/api/public/otel"


@lru_cache
def get_settings() -> Settings:
    """Ajustes con cache: una lectura por proceso."""
    return Settings()


def current_user() -> str:
    """Unica dependencia de usuario. Toda auditoria y revision la usa."""
    return PILOT_USER
