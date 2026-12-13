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
