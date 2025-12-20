## Target Day 2 Day Docker/Compose usage Makefile

SHELL := /bin/sh
COMPOSE := docker compose -f docker/docker-compose.yml --env-file .env
API_PORT := $(shell grep API_PORT .env | cut -d '=' -f2)

.PHONY: venv install export build build-torch up down ps logs reload-model export-request test lint format

venv:
	python -m venv .venv

install:
	poetry install --with api,db,vector,ml,dev

export:
	pwsh ./scripts/export_requirements_for_docker.ps1

build: export
	${COMPOSE} build --no-cache

build-torch: export
	${COMPOSE} build --no-cache --build-arg INSTALL_TORCH=1

up:
	$(COMPOSE) up -d

down:
	$(COMPOSE) down

ps:
	$(COMPOSE) ps

logs:
	$(COMPOSE) logs -f api -tail 120

reload-model:
	curl -faS -X POST http://localhost:${API_PORT}/ml/reload

export-request:
	curl -faS -X GET http://localhost:${API_PORT}/ml/export -o exported_request.json

test:
	pytest

lint:
	ruff check .

format:
	ruff format . && ruff check . --fix
