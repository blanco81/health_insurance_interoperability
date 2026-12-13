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
