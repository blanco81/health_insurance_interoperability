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
