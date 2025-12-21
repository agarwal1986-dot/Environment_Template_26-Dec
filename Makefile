# ============================================================================
# Makefile
# Agentic mStock Trading Platform - Development Automation Commands
# ============================================================================
# PURPOSE:
#   This Makefile provides convenient shortcuts for common development tasks
#   including Docker operations, dependency management, testing, and formatting.
#   It simplifies daily development workflow by providing single-command
#   access to frequently used operations.
#
# WHAT IT PROVIDES:
#   - Virtual Environment: Create and manage Python virtual environment
#   - Dependency Management: Install Poetry dependencies
#   - Docker Operations: Build, start, stop, and manage Docker services
#   - Code Quality: Format, lint, and type-check code
#   - Testing: Run tests and export test data
#   - Model Management: Reload ML models and export requests
#
# USAGE:
#   Run any target with: make <target>
#   Example: make up, make logs, make format
#
# COMMON COMMANDS:
#   make venv          - Create Python virtual environment
#   make install       - Install all Poetry dependencies
#   make build         - Build Docker images (without PyTorch)
#   make build-torch   - Build Docker images (with PyTorch for ML)
#   make up            - Start all Docker services
#   make down          - Stop all Docker services
#   make logs          - View API service logs
#   make format        - Format code with Ruff
#   make lint          - Lint code with Ruff
#   make test          - Run pytest tests
#
# DOCKER CONFIGURATION:
#   - Uses docker/docker-compose.yml for service definitions
#   - Loads environment variables from .env file
#   - API port read from .env file dynamically
#
# DEPENDENCIES:
#   - Requires Docker and Docker Compose
#   - Requires Poetry for dependency management
#   - Requires Python 3.11+ for virtual environment
# ============================================================================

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
	$(COMPOSE) logs -f api --tail 120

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
