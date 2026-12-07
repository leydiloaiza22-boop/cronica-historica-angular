# Crónica Histórica

[![CI](https://github.com/leydiloaiza22-boop/cronica-historica-angular/actions/workflows/ci.yml/badge.svg)](https://github.com/leydiloaiza22-boop/cronica-historica-angular/actions/workflows/ci.yml) [![CircleCI](https://dl.circleci.com/status-badge/img/gh/leydiloaiza22-boop/cronica-historica-angular/tree/main.svg?style=shield)](https://dl.circleci.com/status-badge/redirect/gh/leydiloaiza22-boop/cronica-historica-angular/tree/main) ![Versión](https://img.shields.io/badge/versi%C3%B3n-3.0.0-blue)

Revista digital de memoria, historia y patrimonio, hecha en **Angular 20**, con una **API REST en Flask** y despliegue en **dos contenedores Docker**, integrada con **Jenkins**, **CircleCI** y **GitHub Actions**, que publica las imágenes en **GitHub Container Registry**.

**Grupo de trabajo 12 – Énfasis Profesional I (Integración Continua), Politécnico Grancolombiano**

## 1. Configurar las claves (una sola vez)

Las claves no están en el código. Copie la plantilla y edite los valores:

```bash
cp .env.example .env        # en PowerShell: Copy-Item .env.example .env
```

`.env` está en `.gitignore`, así que nunca se sube a GitHub.

## 2. Ejecutar con Docker

```bash
docker compose build
docker compose up -d
docker ps
```

- Sitio: **http://localhost:8080**
- API: **http://localhost:8080/api/status** (a través de Nginx) o http://localhost:3000/api/status (directo)
- Usuario de prueba: `demo@cronica.com` con la contraseña que definió en `DEMO_PASSWORD` (archivo `.env`)

Guía completa, explicación de cada archivo y pruebas de comunicación entre contenedores:
**[docs/ENTREGA-1-DOCKER.md](docs/ENTREGA-1-DOCKER.md)**

## Ejecutar sin Docker (Visual Studio Code)

```bash
# Terminal 1 – API (lee el archivo .env de la raíz)
cd backend
pip install -r requirements.txt
python app.py

# Terminal 2 – Angular
npm install
npm start
```

Abrir http://localhost:4200 (las peticiones a `/api` se reenvían a `http://localhost:3000`).

## Estructura

| Carpeta / archivo | Contenido |
|---|---|
| `src/` | Aplicación Angular (Inicio, Crónicas, Personajes, Contacto e Ingresar) |
| `backend/` | API REST Flask + SQLite y sus pruebas (`backend/tests/`) |
| `nginx/default.conf` | Servidor del frontend y proxy `/api` → `backend:3000` |
| `Dockerfile` | Frontend: build multi-etapa Node.js → Nginx |
| `docker-compose.yml` | Servicios `frontend` y `backend`, red `red-cronica`, volumen de datos |
| `Jenkinsfile` | Pipeline: Checkout → Test (ruff + pytest en contenedor efímero) → Build → prueba de humo e integración → Trivy → post |
| `jenkins/` | Jenkins en Docker (`jenkins/jenkins:lts-jdk21` + Docker-in-Docker) configurado como código (JCasC) |
| `ci/` | Scripts que usan Jenkins, CircleCI y GitHub Actions |
| `.github/workflows/ci.yml` | Pipeline equivalente en GitHub Actions; publica las imágenes en ghcr.io |
| `.circleci/config.yml` | Pipeline equivalente en CircleCI |
| `CHANGELOG.md` | Historial de versiones (versionado semántico) |
| `docs/` | Guías de cada entrega ([final](docs/ENTREGA-3-NUBE.md)) y [solución de problemas](docs/SOLUCION-DE-PROBLEMAS.md) |
