PYTHON ?= python3.12
# Change if another project already uses these ports: make dev-backend API_PORT=8001
API_PORT ?= 8000
WEB_PORT ?= 5173
VENV := backend/.venv
BIN := $(VENV)/bin

.PHONY: dev-backend dev-web dev-frontend dev-mobile dev-mechanic test test-mobile test-mechanic lint lint-mobile lint-mechanic seed install

$(BIN)/activate: backend/requirements.txt backend/requirements-dev.txt
	$(PYTHON) -m venv $(VENV)
	$(BIN)/pip install -r backend/requirements-dev.txt
	touch $(BIN)/activate

web/node_modules: web/package-lock.json
	cd web && npm ci
	touch web/node_modules

install: $(BIN)/activate web/node_modules

dev-backend: $(BIN)/activate
	cd backend && .venv/bin/uvicorn app.main:app --reload --port $(API_PORT)

dev-web: web/node_modules
	cd web && API_PORT=$(API_PORT) WEB_PORT=$(WEB_PORT) npm run dev

dev-frontend: dev-web

dev-mobile:
	cd mobile && flutter pub get && flutter run

dev-mechanic:
	cd mechanic && flutter pub get && flutter run

test: install
	cd backend && .venv/bin/pytest -m "not pending"
	cd web && npm test

test-mobile:
	cd mobile && flutter test

test-mechanic:
	cd mechanic && flutter test

lint: install
	cd backend && .venv/bin/ruff check .
	cd web && npm run lint && npm run typecheck

lint-mobile:
	cd mobile && flutter analyze

lint-mechanic:
	cd mechanic && flutter analyze

seed: $(BIN)/activate
	cd backend && .venv/bin/python -m app.seed
