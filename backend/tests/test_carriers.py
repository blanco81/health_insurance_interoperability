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
