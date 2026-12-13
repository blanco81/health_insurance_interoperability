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
