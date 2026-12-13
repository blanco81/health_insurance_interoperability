#!/usr/bin/env bash
# ============================================================================
# scaffold_hiip.sh — Esqueleto base del piloto HIIP (Corte 1, paso 1.1)
#
# Monorepo: UN paquete backend hexagonal (domain -> ports -> services ->
# adapters), frontend Nuxt, compose en la raiz, Makefile, CI y un slice real
# que corre de verdad: carriers (InsuranceCarrier).
#
# Identificadores de codigo en ingles. Comentarios, documentacion y UI en
# espanol. Los valores de dominio fijados por el documento de construccion
# (fact_class, validation_state, claves de error) se conservan tal cual.
#
# Uso:  bash scaffold_hiip.sh [ruta]      # por defecto ./hiip
# Idempotente: no sobrescribe archivos existentes. No instala ni usa la red.
# ============================================================================
set -euo pipefail
ROOT="${1:-hiip}"

create_file() {
  local path="$ROOT/$1"
  if [[ -f "$path" ]]; then echo "  = $1"; return 0; fi
  mkdir -p "$(dirname "$path")"
  cat > "$path"
  echo "  + $1"
}

section() { echo ""; echo "==> $1"; }

echo "HIIP scaffold -> $ROOT"

# ---------------------------------------------------------------------------
section "Root: compose, Makefile, README, env, CI, ADR index"
# ---------------------------------------------------------------------------

create_file README.md <<'EOF'
# HIIP — Health Insurance Interoperability & Intelligence Platform

Piloto: capa de conocimiento semantico verificable y simulacion de escenarios
para agentes de seguros medicos. No sustituye cotizadores, CRM ni sistemas de
inscripcion. Ano de plan 2026. Solo datos publicos y sinteticos.

Documento rector: HIIP Piloto — Documento de construccion + ADR en
`docs/decisions/`. Estado: Corte 1 (esqueleto, datos estructurados y costes).

## Levantar el stack

Requisito: Docker.

    cp .env.example .env
    make up          # docker compose up --build
    make test        # pytest (SQLite en memoria: sin red ni claves)
    make smoke       # comprueba el stack levantado

| Servicio | URL |
| --- | --- |
| Frontend (Nuxt) | http://localhost:3000 |
| API (FastAPI) | http://localhost:8000 — docs en /docs |
| PostgreSQL | localhost:5432 |
| Neo4j (proyeccion, Corte 3) | http://localhost:7474 |
| Langfuse (perfil opcional, Corte 4) | http://localhost:3010 |

Observabilidad opcional: `docker compose --profile observability up`.
Sin ese perfil la aplicacion funciona igual (OTel desactivado por entorno).

## Estructura

    backend/app/
      domain/      reglas puras: carriers.py, errors.py
      ports/       Protocol: carriers.py
      services/    casos de uso: carriers.py
      adapters/    db/ (ORM, session, repos) http/ (routes) factory.py
      core.py      Settings + current_user ("agente piloto")
      telemetry.py OpenTelemetry opcional
      worker.py    Celery: colas ingesta, conocimiento, simulacion
      main.py      create_app(): /health + /api/v1
    backend/alembic/  0001: source, source_version, carrier, job, audit_log
    backend/tests/    SQLite en memoria + slice carriers
    frontend/         Nuxt: 7 pantallas del menu + proxy /api
    scripts/          smoke_stack.sh
    docs/decisions/   indice de ADR

Los 8 modulos funcionales se materializan como archivos dentro de cada capa
(`domain/cost_engine.py`, `services/cost_engine.py`, `ports/cost_engine.py`) y
se convierten en subpaquete solo si crecen. No se crean carpetas vacias.

## Slice de ejemplo

`carriers` cruza todas las capas: entidad -> puerto -> repositorio ORM -> caso
de uso -> ruta HTTP -> pagina Nuxt. Incluye `fact_class` y `validation_state`:
un hecho `extraido` no puede quedar `confirmado` sin revision humana.

## Convencion

Identificadores de codigo en ingles. Comentarios, docstrings, documentacion,
mensajes de error y toda la interfaz en espanol. Los terminos de las fuentes
en ingles se citan tal cual.

## Limites

Los resultados son hipoteticos: no constituyen cotizacion oficial, garantia de
cobertura ni decision de elegibilidad.
EOF

create_file .env.example <<'EOF'
# HIIP — configuracion. Copiar a .env. Los valores por defecto funcionan con
# `make up`. No contiene secretos reales.
APP_NAME=HIIP
PLAN_YEAR=2026

# Persistencia (en compose el host es "db"; en local, "localhost")
DATABASE_URL=postgresql+psycopg://hiip:hiip@localhost:5432/hiip
POSTGRES_USER=hiip
POSTGRES_PASSWORD=hiip
POSTGRES_DB=hiip

# Colas
REDIS_URL=redis://redis:6379/0

# Proyeccion de grafo (se usa desde el Corte 3)
NEO4J_URI=bolt://neo4j:7687
NEO4J_USER=neo4j
NEO4J_PASSWORD=change-me-local

# HTTP
CORS_ORIGINS=[]

# Generacion: reglas = plan B sin LLM externo | qwen
GENERATION_ADAPTER=reglas
QWEN_BASE_URL=
QWEN_API_KEY=
QWEN_MODEL=

# OpenTelemetry. Activar solo con el perfil observability.
OTEL_ENABLED=false
OTEL_ENDPOINT=http://langfuse-web:3000/api/public/otel

# Perfil observability (Corte 4)
LANGFUSE_NEXTAUTH_SECRET=change-me-local
LANGFUSE_SALT=change-me-local
MINIO_ROOT_USER=langfuse
MINIO_ROOT_PASSWORD=change-me-local
EOF

create_file .gitignore <<'EOF'
__pycache__/
*.py[cod]
.venv/
venv/
.pytest_cache/
.ruff_cache/
node_modules/
.nuxt/
.output/
dist/
.env
*.sqlite
data/raw/*
!data/raw/.gitkeep
data/rdf/*
!data/rdf/.gitkeep
.idea/
.vscode/
.DS_Store
EOF

create_file .python-version <<'EOF'
3.12
EOF

create_file Makefile <<'EOF'
# .RECIPEPREFIX evita depender de tabuladores al copiar el archivo.
.RECIPEPREFIX = >
.PHONY: up down logs test lint smoke observability

up:
> docker compose up --build

observability:
> docker compose --profile observability up --build

down:
> docker compose down -v

logs:
> docker compose logs -f

test:
> cd backend && pytest -q

lint:
> cd backend && ruff check app tests

smoke:
> bash scripts/smoke_stack.sh
EOF

create_file docker-compose.yml <<'EOF'
name: hiip

x-backend-env: &backend-env
  DATABASE_URL: postgresql+psycopg://hiip:${POSTGRES_PASSWORD:-hiip}@db:5432/hiip
  REDIS_URL: redis://redis:6379/0
  NEO4J_URI: bolt://neo4j:7687
  NEO4J_USER: neo4j
  NEO4J_PASSWORD: ${NEO4J_PASSWORD:-change-me-local}
  PLAN_YEAR: ${PLAN_YEAR:-2026}
  CORS_ORIGINS: ${CORS_ORIGINS:-[]}
  GENERATION_ADAPTER: ${GENERATION_ADAPTER:-reglas}
  OTEL_ENABLED: ${OTEL_ENABLED:-false}
  OTEL_ENDPOINT: http://langfuse-web:3000/api/public/otel

services:
  db:
    image: pgvector/pgvector:pg16
    environment:
      POSTGRES_USER: hiip
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:-hiip}
      POSTGRES_DB: hiip
    ports:
      - "5432:5432"
    volumes:
      - pgdata:/var/lib/postgresql/data
      - ./infrastructure/docker/init-db.sh:/docker-entrypoint-initdb.d/init-db.sh:ro
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U hiip -d hiip"]
      interval: 5s
      timeout: 3s
      retries: 12

  redis:
    image: redis:7-alpine
    command: redis-server --appendonly yes
    volumes:
      - redisdata:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 3s
      retries: 12

  neo4j:
    image: neo4j:5-community
    environment:
      NEO4J_AUTH: neo4j/${NEO4J_PASSWORD:-change-me-local}
    ports:
      - "7474:7474"
      - "7687:7687"
    volumes:
      - neo4jdata:/data
    healthcheck:
      test: ["CMD-SHELL", "cypher-shell -u neo4j -p $$NEO4J_PASSWORD 'RETURN 1'"]
      interval: 10s
      timeout: 5s
      retries: 12
      start_period: 40s

  api:
    build: ./backend
    command: sh -c "alembic upgrade head && uvicorn app.main:app --host 0.0.0.0 --port 8000"
    ports:
      - "8000:8000"
    environment:
      <<: *backend-env
    volumes:
      - ./data:/code/data
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')"]
      interval: 10s
      timeout: 5s
      retries: 12
      start_period: 30s

  # Misma imagen que api: el monolito en modo tarea.
  worker:
    build: ./backend
    command: celery -A app.worker:celery_app worker --loglevel=INFO -Q ingesta,conocimiento,simulacion
    environment:
      <<: *backend-env
    volumes:
      - ./data:/code/data
    depends_on:
      api:
        condition: service_healthy

  frontend:
    build: ./frontend
    ports:
      - "3000:3000"
    environment:
      API_PROXY_TARGET: http://api:8000
    depends_on:
      api:
        condition: service_healthy

  # ---------- Perfil opcional: observability (Corte 4) ----------
  clickhouse:
    profiles: ["observability"]
    image: clickhouse/clickhouse-server:24
    volumes:
      - clickhousedata:/var/lib/clickhouse
    healthcheck:
      test: ["CMD", "clickhouse-client", "--query", "SELECT 1"]
      interval: 10s
      timeout: 5s
      retries: 12

  minio:
    profiles: ["observability"]
    image: minio/minio
    command: server /data --console-address ":9001"
    environment:
      MINIO_ROOT_USER: ${MINIO_ROOT_USER:-langfuse}
      MINIO_ROOT_PASSWORD: ${MINIO_ROOT_PASSWORD:-change-me-local}
    volumes:
      - miniodata:/data

  langfuse-web:
    profiles: ["observability"]
    image: langfuse/langfuse:3
    ports:
      - "3010:3000"
    depends_on:
      clickhouse:
        condition: service_healthy
    environment:
      # Verificar contra la documentacion vigente de self-hosting de Langfuse v3
      # al activar el perfil (Corte 4). Si no encaja, registrar bloqueo en ADR-018.
      DATABASE_URL: postgresql://hiip:${POSTGRES_PASSWORD:-hiip}@db:5432/langfuse
      CLICKHOUSE_URL: http://clickhouse:8123
      REDIS_CONNECTION_STRING: redis://redis:6379/1
      NEXTAUTH_URL: http://localhost:3010
      NEXTAUTH_SECRET: ${LANGFUSE_NEXTAUTH_SECRET:-change-me-local}
      SALT: ${LANGFUSE_SALT:-change-me-local}
      TELEMETRY_ENABLED: "false"
      LANGFUSE_S3_EVENT_UPLOAD_ENABLED: "true"
      LANGFUSE_S3_EVENT_UPLOAD_BUCKET: langfuse
      LANGFUSE_S3_EVENT_UPLOAD_ENDPOINT: http://minio:9000
      LANGFUSE_S3_EVENT_UPLOAD_ACCESS_KEY_ID: ${MINIO_ROOT_USER:-langfuse}
      LANGFUSE_S3_EVENT_UPLOAD_SECRET_ACCESS_KEY: ${MINIO_ROOT_PASSWORD:-change-me-local}
      LANGFUSE_S3_EVENT_UPLOAD_FORCE_PATH_STYLE: "true"

  langfuse-worker:
    profiles: ["observability"]
    image: langfuse/langfuse-worker:3
    depends_on:
      clickhouse:
        condition: service_healthy
    environment:
      DATABASE_URL: postgresql://hiip:${POSTGRES_PASSWORD:-hiip}@db:5432/langfuse
      CLICKHOUSE_URL: http://clickhouse:8123
      REDIS_CONNECTION_STRING: redis://redis:6379/1
      NEXTAUTH_SECRET: ${LANGFUSE_NEXTAUTH_SECRET:-change-me-local}
      SALT: ${LANGFUSE_SALT:-change-me-local}
      LANGFUSE_S3_EVENT_UPLOAD_ENABLED: "true"
      LANGFUSE_S3_EVENT_UPLOAD_BUCKET: langfuse
      LANGFUSE_S3_EVENT_UPLOAD_ENDPOINT: http://minio:9000
      LANGFUSE_S3_EVENT_UPLOAD_ACCESS_KEY_ID: ${MINIO_ROOT_USER:-langfuse}
      LANGFUSE_S3_EVENT_UPLOAD_SECRET_ACCESS_KEY: ${MINIO_ROOT_PASSWORD:-change-me-local}
      LANGFUSE_S3_EVENT_UPLOAD_FORCE_PATH_STYLE: "true"

volumes:
  pgdata:
  redisdata:
  neo4jdata:
  clickhousedata:
  miniodata:
EOF

create_file infrastructure/docker/init-db.sh <<'EOF'
#!/bin/bash
# Base de datos de Langfuse en la instancia compartida (perfil observability).
set -e
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
  CREATE DATABASE langfuse;
EOSQL
EOF
chmod +x "$ROOT/infrastructure/docker/init-db.sh"

create_file docs/decisions/README.md <<'EOF'
# Indice de decisiones (ADR)

Una linea por decision. Todo cambio que se aparte del documento de
construccion necesita ADR y aprobacion explicita del responsable.

| ADR | Decision |
| --- | --- |
| 000 | El documento de construccion del piloto manda; Skill = protocolo; Fundamentos/Roadmap = referencia. Fase 0 y H5 fuera del piloto |
| 001 | Datos: Florida, Miami-Dade (rating area 43) y Broward (6); candidatas Ambetter + Florida Blue; sustitucion Oscar -> AvMed -> UnitedHealthcare. Justificacion pendiente de verificar contra los PUF (paso 1.6) |
| 002 | Variante de coste compartido estandar on-exchange (-01); se excluyen 00 y 02-06 |
| 003 | Prima segun plantillas de composicion del Rate PUF; sin plantilla aplicable -> no calculable; P5 recalcula desde el mes 7 |
| 004 | El maximo de bolsillo limita solo el coste compartido; la prima se reporta aparte |
| 005 | Conteos deterministas = round(tasa mensual x 12); MESA con Poisson sembrada |
| 006 | RDF materializado desde PostgreSQL, Turtle en data/rdf/ |
| 007 | BGE-M3 denso (1024) en CPU + HNSW; texto completo en ingles + etiquetas SKOS en espanol; fusion RRF |
| 008 | Adaptador de generacion por entorno; plan B automatico; validador de evidencia obligatorio |
| 009 | Intenciones: reglas + clasificador con semillas sinteticas |
| 010 | Informe PDF con ReportLab |
| 011 | Tipos del frontend generados desde el OpenAPI |
| 012 | (Superado por 016) trabajos con BackgroundTasks |
| 013 | qa_set construido desde hechos confirmados y fragmentos reales; validacion humana |
| 014 | Neo4j como proyeccion derivada; PostgreSQL sigue siendo la fuente de verdad |
| 015 | LangGraph orquesta el asistente tras un protocolo de aplicacion; no es un sexto puerto |
| 016 | Redis + Celery con 3 colas; la tabla job en PostgreSQL es el estado canonico |
| 017 | OpenTelemetry con exportacion OTLP directa, sin collector |
| 018 | Langfuse self-hosted bajo el perfil observability; contingencia: Langfuse Cloud |
| 019 | Topologia: 6 contenedores nucleo; observabilidad opcional |
| 020 | Estructura fisica por capas de primer nivel en un solo paquete app; los 8 modulos son archivos por capa |
| 021 | Migracion 0001 con 5 de las 23 tablas; el resto se incorpora en su corte |
| 022 | Slice vertical carriers como recurso ejecutable de referencia |
| 023 | Pruebas de dominio y servicios con SQLite en memoria; PostgreSQL + pgvector desde el Corte 2 |
| 024 | /health sin prefijo para los healthchecks; /api/v1/health como contrato de API |
| 025 | Identificadores de codigo en ingles; comentarios, documentacion, mensajes y UI en espanol. Se conservan los literales fijados por el documento (fact_class, validation_state, claves de error) |
EOF

create_file .github/workflows/ci.yml <<'EOF'
name: CI
on:
  push:
    branches: [main]
  pull_request:
jobs:
  backend:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: backend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.12"
      - run: pip install -r requirements.txt
      - run: ruff check app tests
      - run: pytest -q
  frontend:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: frontend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 20
      - run: npm install
      - run: npm run build
EOF

# ---------------------------------------------------------------------------
section "Backend: Dockerfile, requirements, alembic"
# ---------------------------------------------------------------------------

create_file backend/requirements.txt <<'EOF'
fastapi>=0.115
uvicorn[standard]>=0.32
pydantic>=2.9
pydantic-settings>=2.6
httpx>=0.27
sqlalchemy>=2.0.36
psycopg[binary]>=3.2
alembic>=1.14
pgvector>=0.3
celery[redis]>=5.4
redis>=5.2
opentelemetry-sdk>=1.29
opentelemetry-exporter-otlp-proto-http>=1.29
opentelemetry-instrumentation-fastapi>=0.48b0
pytest>=8.3
ruff>=0.8
# Se incorporan en su corte: Docling/PyMuPDF (2), RDFLib/pySHACL/neo4j (3),
# BGE-M3/LangGraph/Langfuse (4), MESA/ReportLab (5).
# Las versiones se fijan al instalar y se reportan en docs/roadmap/corte-1.md.
EOF

create_file backend/pyproject.toml <<'EOF'
[project]
name = "hiip-backend"
version = "0.1.0"
description = "HIIP backend del piloto (monolito modular hexagonal)"
requires-python = ">=3.11"

[tool.pytest.ini_options]
pythonpath = ["."]
testpaths = ["tests"]
addopts = "-q"

[tool.ruff]
line-length = 100

[tool.ruff.lint]
# B008: la llamada en el default es el idioma de FastAPI para Depends().
ignore = ["B008"]
EOF

create_file backend/Dockerfile <<'EOF'
FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
WORKDIR /code
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
EOF

create_file backend/.dockerignore <<'EOF'
__pycache__
.pytest_cache
.ruff_cache
.env
tests
EOF

create_file backend/alembic.ini <<'EOF'
[alembic]
script_location = alembic
prepend_sys_path = .
# La URL real la inyecta env.py desde el entorno; nunca aqui.
sqlalchemy.url =

[loggers]
keys = root,sqlalchemy,alembic
[handlers]
keys = console
[formatters]
keys = generic
[logger_root]
level = WARN
handlers = console
qualname =
[logger_sqlalchemy]
level = WARN
handlers =
qualname = sqlalchemy.engine
[logger_alembic]
level = INFO
handlers =
qualname = alembic
[handler_console]
class = StreamHandler
args = (sys.stderr,)
level = NOTSET
formatter = generic
[formatter_generic]
format = %(levelname)-5.5s [%(name)s] %(message)s
datefmt = %H:%M:%S
EOF

create_file backend/alembic/env.py <<'EOF'
"""Configuracion de Alembic: la URL llega por entorno, nunca hardcodeada."""

from logging.config import fileConfig

from alembic import context
from sqlalchemy import engine_from_config, pool

from app.adapters.db.models import Base
from app.core import get_settings

config = context.config
if config.config_file_name is not None:
    fileConfig(config.config_file_name)
config.set_main_option("sqlalchemy.url", get_settings().database_url)
target_metadata = Base.metadata


def run_migrations_offline() -> None:
    """Emite SQL sin conectar a la base."""
    context.configure(
        url=config.get_main_option("sqlalchemy.url"),
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
    )
    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    """Conecta y aplica las migraciones versionadas."""
    connectable = engine_from_config(
        config.get_section(config.config_ini_section, {}),
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )
    with connectable.connect() as connection:
        context.configure(connection=connection, target_metadata=target_metadata)
        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
EOF

create_file backend/alembic/script.py.mako <<'EOF'
"""${message}

Revision ID: ${up_revision}
Revises: ${down_revision | comma,n}
Create Date: ${create_date}
"""

from alembic import op
import sqlalchemy as sa
${imports if imports else ""}

revision = ${repr(up_revision)}
down_revision = ${repr(down_revision)}
branch_labels = ${repr(branch_labels)}
depends_on = ${repr(depends_on)}


def upgrade() -> None:
    ${upgrades if upgrades else "pass"}


def downgrade() -> None:
    ${downgrades if downgrades else "pass"}
EOF

create_file backend/alembic/versions/0001_core.py <<'EOF'
"""Nucleo: fuentes, versiones, aseguradoras, trabajos y auditoria.

Subconjunto inicial de las 23 tablas del documento de construccion (ADR-021).
El resto se incorpora en el corte que lo necesita.

Revision ID: 0001
Revises:
Create Date: 2026-12-13
"""

import sqlalchemy as sa
from alembic import op

revision = "0001"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "source",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("type", sa.String(50), nullable=False),
        sa.Column("url", sa.String(1000), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    op.create_table(
        "source_version",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column("source_id", sa.Integer(), sa.ForeignKey("source.id"), nullable=False),
        sa.Column("hash", sa.String(64), nullable=False),
        sa.Column("version", sa.String(50), nullable=False),
        sa.Column("published_at", sa.Date(), nullable=True),
        sa.Column("captured_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("valid_from", sa.Date(), nullable=True),
        sa.Column("valid_to", sa.Date(), nullable=True),
        sa.UniqueConstraint("source_id", "hash", name="uq_source_version_hash"),
    )
    op.create_table(
        "carrier",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("hios_issuer_id", sa.String(20), nullable=False, unique=True),
        sa.Column("fact_class", sa.String(20), nullable=False),
        sa.Column("validation_state", sa.String(20), nullable=False),
        sa.Column("reviewed_by", sa.String(100), nullable=True),
        sa.Column(
            "source_version_id", sa.Integer(), sa.ForeignKey("source_version.id"), nullable=True
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    op.create_table(
        "job",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column("type", sa.String(50), nullable=False),
        sa.Column("status", sa.String(20), nullable=False),
        sa.Column("task_id", sa.String(64), nullable=True),
        sa.Column("trace_id", sa.String(64), nullable=True),
        sa.Column("detail", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    op.create_table(
        "audit_log",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column("actor", sa.String(100), nullable=False),
        sa.Column("action", sa.String(50), nullable=False),
        sa.Column("entity", sa.String(50), nullable=False),
        sa.Column("entity_id", sa.String(50), nullable=True),
        sa.Column("detail", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )


def downgrade() -> None:
    op.drop_table("audit_log")
    op.drop_table("job")
    op.drop_table("carrier")
    op.drop_table("source_version")
    op.drop_table("source")
EOF

# ---------------------------------------------------------------------------
section "Backend: app (core, domain, ports, services, adapters)"
# ---------------------------------------------------------------------------

create_file backend/app/__init__.py <<'EOF'
"""HIIP backend: monolito modular con arquitectura hexagonal.

Capas de primer nivel: domain -> ports -> services -> adapters (ADR-020).
Los modulos funcionales se materializan como archivos dentro de cada capa.
"""
EOF

create_file backend/app/core.py <<'EOF'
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
EOF

create_file backend/app/domain/__init__.py <<'EOF'
"""Nucleo del negocio: reglas puras. Sin FastAPI, SQLAlchemy, RDFLib ni MESA."""
EOF

create_file backend/app/domain/errors.py <<'EOF'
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
EOF

create_file backend/app/domain/carriers.py <<'EOF'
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
EOF

create_file backend/app/ports/__init__.py <<'EOF'
"""Puertos (Protocol). Los servicios dependen de ellos; los adaptadores los implementan."""
EOF

create_file backend/app/ports/carriers.py <<'EOF'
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
EOF

create_file backend/app/services/__init__.py <<'EOF'
"""Casos de uso: orquestan el dominio a traves de los puertos."""
EOF

create_file backend/app/services/carriers.py <<'EOF'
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
EOF

create_file backend/app/adapters/__init__.py <<'EOF'
"""Adaptadores de entrada (HTTP) y de salida (persistencia)."""
EOF

create_file backend/app/adapters/db/__init__.py <<'EOF'
"""Persistencia: SQLAlchemy sobre PostgreSQL."""
EOF

create_file backend/app/adapters/db/models.py <<'EOF'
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
EOF

create_file backend/app/adapters/db/session.py <<'EOF'
"""Engine y fabrica de sesiones sobre DATABASE_URL."""

from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.core import get_settings

engine = create_engine(get_settings().database_url, pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)
EOF

create_file backend/app/adapters/db/carriers.py <<'EOF'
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
EOF

create_file backend/app/adapters/factory.py <<'EOF'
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
EOF

create_file backend/app/adapters/http/__init__.py <<'EOF'
"""Rutas FastAPI: traducen HTTP hacia los casos de uso. Sin logica de negocio."""
EOF

create_file backend/app/adapters/http/carriers.py <<'EOF'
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
EOF

create_file backend/app/telemetry.py <<'EOF'
"""OpenTelemetry opcional. Desactivado por defecto; el dominio no lo importa."""

from app.core import get_settings


def init_telemetry(app) -> None:
    """Instrumenta la API solo si OTEL_ENABLED=true. Exporta OTLP directo."""
    settings = get_settings()
    if not settings.otel_enabled:
        return

    from opentelemetry import trace
    from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
    from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor
    from opentelemetry.sdk.resources import Resource
    from opentelemetry.sdk.trace import TracerProvider
    from opentelemetry.sdk.trace.export import BatchSpanProcessor

    provider = TracerProvider(resource=Resource.create({"service.name": "hiip-api"}))
    provider.add_span_processor(
        BatchSpanProcessor(OTLPSpanExporter(endpoint=f"{settings.otel_endpoint}/v1/traces"))
    )
    trace.set_tracer_provider(provider)
    FastAPIInstrumentor.instrument_app(app)
EOF

create_file backend/app/worker.py <<'EOF'
"""Celery: el mismo monolito en modo tarea.

Tres colas: ingesta, conocimiento y simulacion. El estado canonico de los
trabajos vive en la tabla job de PostgreSQL, no en Redis.
"""

from celery import Celery

from app.core import get_settings

settings = get_settings()

celery_app = Celery("hiip", broker=settings.redis_url, backend=settings.redis_url)
celery_app.conf.task_default_queue = "ingesta"
celery_app.conf.task_routes = {
    "hiip.ingesta.*": {"queue": "ingesta"},
    "hiip.conocimiento.*": {"queue": "conocimiento"},
    "hiip.simulacion.*": {"queue": "simulacion"},
}


@celery_app.task(name="hiip.ingesta.ping")
def ping() -> str:
    """Comprueba que el worker procesa tareas. La usa make smoke."""
    return "pong"
EOF

create_file backend/app/main.py <<'EOF'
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
EOF

# ---------------------------------------------------------------------------
section "Backend: tests (SQLite en memoria, sin red ni claves)"
# ---------------------------------------------------------------------------

create_file backend/tests/conftest.py <<'EOF'
"""Hermetiza la suite: SQLite en memoria (ADR-023).

Las pruebas con PostgreSQL + pgvector se anaden en el Corte 2, cuando llegan
las tablas con columnas vector y tsvector.
"""

import os

os.environ["DATABASE_URL"] = "sqlite+pysqlite:///:memory:"

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.adapters.db.models import Base
from app.adapters.factory import get_db
from app.main import app


@pytest.fixture()
def client():
    """Cliente de pruebas con su propia base en memoria (una por prueba)."""
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    test_session = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        session = test_session()
        try:
            yield session
        finally:
            session.close()

    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
EOF

create_file backend/tests/test_health.py <<'EOF'
"""Pruebas de humo: la app arranca, responde y usa el usuario implicito."""

from fastapi.testclient import TestClient

from app.core import current_user
from app.main import app

client = TestClient(app)


def test_health() -> None:
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_api_health() -> None:
    assert client.get("/api/v1/health").status_code == 200


def test_pilot_user() -> None:
    assert current_user() == "agente piloto"
EOF

create_file backend/tests/test_carriers.py <<'EOF'
"""Slice vertical de aseguradoras a traves de la API."""

from fastapi.testclient import TestClient


def test_register_and_list(client: TestClient) -> None:
    response = client.post(
        "/api/v1/carriers",
        json={"name": "Aseguradora de ejemplo", "hios_issuer_id": "12345"},
    )
    assert response.status_code == 201
    body = response.json()
    assert body["fact_class"] == "original"
    assert body["validation_state"] == "confirmado"

    listing = client.get("/api/v1/carriers")
    assert listing.status_code == 200
    assert listing.json()["carriers"][0]["hios_issuer_id"] == "12345"


def test_empty_name_error_format(client: TestClient) -> None:
    response = client.post(
        "/api/v1/carriers", json={"name": "   ", "hios_issuer_id": "12345"}
    )
    assert response.status_code == 400
    body = response.json()
    assert body["codigo"] == "empty_name"
    assert "mensaje" in body and "detalle" in body


def test_duplicate_issuer_id(client: TestClient) -> None:
    payload = {"name": "Aseguradora de ejemplo", "hios_issuer_id": "12345"}
    client.post("/api/v1/carriers", json=payload)
    response = client.post("/api/v1/carriers", json=payload)
    assert response.status_code == 409
    assert response.json()["codigo"] == "duplicate_carrier"
EOF

create_file backend/tests/test_fact_classification.py <<'EOF'
"""Invariante: ningun hecho no original se confirma sin revision humana."""

import pytest

from app.domain.carriers import FactClass, ValidationState, validate_classification
from app.domain.errors import HIIPError


def test_original_confirmed_without_review() -> None:
    validate_classification(FactClass.ORIGINAL, ValidationState.CONFIRMED, None)


def test_extracted_confirmed_without_review_fails() -> None:
    with pytest.raises(HIIPError) as exc:
        validate_classification(FactClass.EXTRACTED, ValidationState.CONFIRMED, None)
    assert exc.value.code == "fact_without_review"


def test_extracted_confirmed_with_review() -> None:
    validate_classification(
        FactClass.EXTRACTED, ValidationState.CONFIRMED, "agente piloto"
    )


def test_extracted_pending_review() -> None:
    validate_classification(
        FactClass.EXTRACTED, ValidationState.PENDING_REVIEW, None
    )
EOF

# ---------------------------------------------------------------------------
section "Frontend: Nuxt con las 7 pantallas del menu y proxy /api"
# ---------------------------------------------------------------------------

create_file frontend/package.json <<'EOF'
{
  "name": "hiip-frontend",
  "private": true,
  "version": "0.1.0",
  "type": "module",
  "scripts": {
    "build": "nuxt build",
    "dev": "nuxt dev",
    "preview": "nuxt preview",
    "postinstall": "nuxt prepare",
    "test": "vitest run"
  },
  "dependencies": {
    "nuxt": "^3.13.0",
    "vue": "^3.5.0",
    "vue-router": "^4.4.0",
    "@nuxt/ui": "^3.0.0",
    "pinia": "^2.2.0",
    "zod": "^3.23.0"
  },
  "devDependencies": {
    "vitest": "^2.1.0"
  }
}
EOF

create_file frontend/nuxt.config.ts <<'EOF'
// Configuracion de Nuxt. ECharts (Corte 5) y Cytoscape (Corte 3) se anaden
// en el corte que los usa.
export default defineNuxtConfig({
  compatibilityDate: '2024-11-01',
  devtools: { enabled: true },
  modules: ['@nuxt/ui'],
  css: ['~/assets/css/main.css'],
})
EOF

create_file frontend/tsconfig.json <<'EOF'
{
  "extends": "./.nuxt/tsconfig.json"
}
EOF

create_file frontend/assets/css/main.css <<'EOF'
@import "tailwindcss";
@import "@nuxt/ui";
EOF

create_file frontend/app.vue <<'EOF'
<template>
  <NuxtLayout>
    <NuxtPage />
  </NuxtLayout>
</template>
EOF

create_file frontend/layouts/default.vue <<'EOF'
<script setup lang="ts">
// Menu principal: exactamente las 7 pantallas del documento. Sin login.
const screens = [
  { path: '/', label: 'Panel' },
  { path: '/sources', label: 'Fuentes y documentos' },
  { path: '/catalog', label: 'Catalogo y comparacion' },
  { path: '/mappings', label: 'Equivalencias' },
  { path: '/graph', label: 'Grafo y evidencias' },
  { path: '/assistant', label: 'Asistente' },
  { path: '/scenarios', label: 'Cliente y escenarios' },
]
</script>

<template>
  <div class="min-h-screen">
    <header class="border-b px-4 py-3">
      <h1 class="text-lg font-semibold">HIIP · Piloto</h1>
      <nav class="mt-2 flex flex-wrap gap-3 text-sm">
        <NuxtLink v-for="s in screens" :key="s.path" :to="s.path">
          {{ s.label }}
        </NuxtLink>
      </nav>
    </header>
    <main class="mx-auto max-w-5xl p-4">
      <slot />
    </main>
    <footer class="mx-auto max-w-5xl p-4 text-xs opacity-70">
      Escenario hipotetico. No constituye una cotizacion oficial, una garantia de
      cobertura ni una recomendacion. Confirme siempre con la aseguradora.
    </footer>
  </div>
</template>
EOF

create_file frontend/composables/useApi.ts <<'EOF'
// Cliente base de la API. Rutas relativas: el servidor Nitro las proxifica.
export function useApi() {
  const get = <T>(path: string): Promise<T> => $fetch<T>(path)
  const post = <T>(path: string, body: unknown): Promise<T> =>
    $fetch<T>(path, { method: 'POST', body })
  return { get, post }
}
EOF

create_file frontend/pages/index.vue <<'EOF'
<script setup lang="ts">
// Panel: estado de la API y del catalogo. Fuentes, trabajos y version de
// conocimiento se incorporan en los pasos 1.5 y 1.6.
interface Carrier { id: number; name: string; hios_issuer_id: string }

const { get } = useApi()
const apiStatus = ref('comprobando...')
const carrierCount = ref<number | null>(null)

onMounted(async () => {
  try {
    await get('/api/v1/health')
    apiStatus.value = 'ok'
    const data = await get<{ carriers: Carrier[] }>('/api/v1/carriers')
    carrierCount.value = data.carriers.length
  } catch {
    apiStatus.value = 'sin conexion (esta el stack levantado? make up)'
  }
})
</script>

<template>
  <section class="space-y-3">
    <h2 class="text-xl font-semibold">Panel</h2>
    <ul class="text-sm">
      <li>API: {{ apiStatus }}</li>
      <li>Aseguradoras registradas: {{ carrierCount ?? '—' }}</li>
      <li>Fuentes y trabajos: pendiente del paso 1.6</li>
      <li>Version de conocimiento: pendiente del Corte 3</li>
    </ul>
  </section>
</template>
EOF

create_file frontend/pages/catalog.vue <<'EOF'
<script setup lang="ts">
// Catalogo: aseguradoras registradas. Los planes y la comparacion con costes
// del motor llegan en los pasos 1.6 a 1.8.
interface Carrier {
  id: number
  name: string
  hios_issuer_id: string
  fact_class: string
  validation_state: string
}

const { get, post } = useApi()
const carriers = ref<Carrier[]>([])
const errorMessage = ref('')
const name = ref('')
const issuerId = ref('')

async function load(): Promise<void> {
  try {
    carriers.value = (await get<{ carriers: Carrier[] }>('/api/v1/carriers')).carriers
    errorMessage.value = ''
  } catch {
    errorMessage.value = 'No se pudo contactar la API.'
  }
}

async function register(): Promise<void> {
  if (!name.value.trim() || !issuerId.value.trim()) return
  try {
    await post('/api/v1/carriers', {
      name: name.value,
      hios_issuer_id: issuerId.value,
    })
    name.value = ''
    issuerId.value = ''
    await load()
  } catch (e: unknown) {
    const err = e as { data?: { mensaje?: string } }
    errorMessage.value = err?.data?.mensaje ?? 'No se pudo registrar la aseguradora.'
  }
}

onMounted(load)
</script>

<template>
  <section class="space-y-4">
    <h2 class="text-xl font-semibold">Catalogo y comparacion</h2>

    <form class="flex flex-wrap gap-2" @submit.prevent="register">
      <input v-model="name" class="border rounded px-2 py-1" placeholder="Nombre" />
      <input v-model="issuerId" class="border rounded px-2 py-1" placeholder="HIOS Issuer ID" />
      <button type="submit" class="border rounded px-3 py-1">Registrar</button>
    </form>

    <p v-if="errorMessage" class="text-sm text-red-700">{{ errorMessage }}</p>

    <table v-else class="w-full text-sm">
      <thead>
        <tr class="text-left">
          <th>Nombre</th><th>Issuer ID</th><th>Clase</th><th>Validacion</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="c in carriers" :key="c.id">
          <td>{{ c.name }}</td>
          <td>{{ c.hios_issuer_id }}</td>
          <td>{{ c.fact_class }}</td>
          <td>{{ c.validation_state }}</td>
        </tr>
      </tbody>
    </table>

    <p class="text-xs opacity-70">
      Planes, filtros y comparacion con costes del motor: pasos 1.6 a 1.8.
    </p>
  </section>
</template>
EOF

create_file frontend/pages/sources.vue <<'EOF'
<template>
  <section>
    <h2 class="text-xl font-semibold">Fuentes y documentos</h2>
    <p class="text-sm opacity-70">Disponible en el Corte 2.</p>
  </section>
</template>
EOF

create_file frontend/pages/mappings.vue <<'EOF'
<template>
  <section>
    <h2 class="text-xl font-semibold">Equivalencias</h2>
    <p class="text-sm opacity-70">Disponible en el Corte 2.</p>
  </section>
</template>
EOF

create_file frontend/pages/graph.vue <<'EOF'
<template>
  <section>
    <h2 class="text-xl font-semibold">Grafo y evidencias</h2>
    <p class="text-sm opacity-70">Disponible en el Corte 3.</p>
  </section>
</template>
EOF

create_file frontend/pages/assistant.vue <<'EOF'
<template>
  <section>
    <h2 class="text-xl font-semibold">Asistente</h2>
    <p class="text-sm opacity-70">Disponible en el Corte 4.</p>
  </section>
</template>
EOF

create_file frontend/pages/scenarios.vue <<'EOF'
<template>
  <section>
    <h2 class="text-xl font-semibold">Cliente y escenarios</h2>
    <p class="text-sm opacity-70">Disponible en el Corte 5.</p>
  </section>
</template>
EOF

create_file frontend/server/routes/health.get.ts <<'EOF'
// Salud del servidor Nitro, para el smoke del stack.
export default defineEventHandler(() => ({ status: 'ok', service: 'frontend' }))
EOF

create_file frontend/server/routes/api/[...path].ts <<'EOF'
// Proxy de /api/** hacia el backend, resuelto en RUNTIME (no en build):
//   desarrollo      -> http://localhost:8000
//   docker compose  -> http://api:8000 (API_PROXY_TARGET)
import { proxyRequest } from 'h3'

export default defineEventHandler((event) => {
  const target = process.env.API_PROXY_TARGET || 'http://localhost:8000'
  return proxyRequest(event, target + event.path)
})
EOF

create_file frontend/Dockerfile <<'EOF'
FROM node:20-bookworm-slim AS build
WORKDIR /code
COPY package.json ./
RUN npm install
COPY . .
RUN npm run build

FROM node:20-bookworm-slim
WORKDIR /code
ENV NODE_ENV=production NITRO_PORT=3000 NITRO_HOST=0.0.0.0
COPY --from=build /code/.output ./.output
EXPOSE 3000
CMD ["node", ".output/server/index.mjs"]
EOF

create_file frontend/.dockerignore <<'EOF'
node_modules
.nuxt
.output
dist
.env
EOF

# ---------------------------------------------------------------------------
section "Scripts y datos"
# ---------------------------------------------------------------------------

create_file scripts/smoke_stack.sh <<'EOF'
#!/usr/bin/env bash
# Smoke del stack LEVANTADO (make up): API, frontend, proxy y worker.
set -euo pipefail

echo "==> API /health"
curl -fsS http://localhost:8000/health; echo

echo "==> API /api/v1/carriers"
curl -fsS http://localhost:8000/api/v1/carriers; echo

echo "==> Frontend /health (Nitro)"
curl -fsS http://localhost:3000/health; echo

echo "==> Frontend /api/v1/carriers (proxy Nitro -> api)"
curl -fsS http://localhost:3000/api/v1/carriers; echo

echo "==> Worker Celery (colas ingesta, conocimiento, simulacion)"
docker compose exec -T worker celery -A app.worker:celery_app inspect ping

echo "Smoke OK."
EOF
chmod +x "$ROOT/scripts/smoke_stack.sh"

create_file data/raw/.gitkeep <<'EOF'
EOF

# ---------------------------------------------------------------------------
section "Resumen"
# ---------------------------------------------------------------------------

if command -v git >/dev/null 2>&1 && [[ ! -d "$ROOT/.git" ]]; then
  git -C "$ROOT" init -q
fi

echo ""
echo "Carpetas: $(find "$ROOT" -type d -not -path '*/.git*' | wc -l | tr -d ' ')"
echo "Archivos: $(find "$ROOT" -type f -not -path '*/.git/*' | wc -l | tr -d ' ')"

cat <<'HELP'

Siguientes pasos:
  1. cd hiip && cp .env.example .env
  2. make up          # 6 contenedores nucleo
  3. make test        # pytest: 10 pruebas, SQLite en memoria
  4. make smoke       # comprueba el stack levantado

Pendiente del Corte 1 (pasos 1.5 a 1.9):
  - resto de tablas del nucleo y carga de los 7 PUFs (1.6)
  - scripts/descargar_datos.py, docs/domain/mapeo_puf.md, ADR-001 verificado (1.6)
  - cost_engine con >=15 casos calculados a mano (1.7)
  - catalogo de planes y comparacion con costes del motor (1.8)
  - informe docs/roadmap/corte-1.md (1.9)
HELP
echo ""
echo "Esqueleto listo en: $ROOT"