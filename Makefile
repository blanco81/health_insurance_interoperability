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
