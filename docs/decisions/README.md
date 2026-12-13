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
