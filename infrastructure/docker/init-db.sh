#!/bin/bash
# Base de datos de Langfuse en la instancia compartida (perfil observability).
set -e
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
  CREATE DATABASE langfuse;
EOSQL
