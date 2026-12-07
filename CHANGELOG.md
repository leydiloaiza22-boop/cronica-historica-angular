# Historial de cambios

Todos los cambios importantes del proyecto **Crónica Histórica** se registran en este archivo.

El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y el proyecto usa
[versionado semántico](https://semver.org/lang/es/) (`MAYOR.MENOR.PARCHE`):

- **MAYOR**: cambios que obligan a cambiar la forma de ejecutar el proyecto (por ejemplo, nuevas variables obligatorias).
- **MENOR**: funcionalidades nuevas compatibles con lo anterior.
- **PARCHE**: correcciones.

Cada versión tiene un tag en GitHub (`vX.Y.Z`) sobre el último commit de la entrega correspondiente.

## [3.0.0] - 2026-12-07

Entrega final: plataforma integrada con Jenkins y dos servicios de CI en la nube.

### Agregado
- Pipeline de **CircleCI** (`.circleci/config.yml`) con el mismo flujo de Jenkins y GitHub Actions: `pruebas` (ruff + pytest) → `imagen` (build, prueba de humo e integración y Trivy).
- Publicación de las imágenes del frontend y del backend en **GitHub Container Registry** (`ci/publicar-imagenes.sh`) en cada push a `main` (`latest` y `sha-<commit>`) y en cada tag (`X.Y.Z`).
- Etiqueta `org.opencontainers.image.source` en las imágenes para enlazar los paquetes de ghcr.io con el repositorio.
- El job `cronica-historica` de Jenkins se crea solo al arrancar (plugin **Job DSL** en `jenkins/jenkins.yaml`), con Poll SCM activo desde el inicio.
- Campo `version` en `GET /api/status` y su prueba unitaria.
- Insignias de GitHub Actions, CircleCI y versión en el README.
- Guías `docs/ENTREGA-3-NUBE.md` (comparación de herramientas) y `docs/SOLUCION-DE-PROBLEMAS.md`.
- Este `CHANGELOG.md` y los tags `v0.1.0`, `v1.0.0` y `v2.0.0` sobre el historial existente.

### Cambiado
- `actions/upload-artifact` pasa de v4 a v6 (la v4 usaba Node.js 20, retirado de los ejecutores de GitHub).

### Corregido
- El README indicaba una contraseña demo (`Cronica2026`) que ya no se usaba desde que las claves pasaron al archivo `.env`.
- Build fallido a propósito y su corrección en Jenkins, CircleCI y GitHub Actions: puerto equivocado en el proxy de Nginx (`backend:3001`), detectado por la prueba de integración.

## [2.0.0] - 2026-11-22

Entrega 2 (Semana 5): integración continua con Jenkins.

### Agregado
- Jenkins LTS en contenedor (`jenkins/`) con Docker-in-Docker y **Configuration as Code** (JCasC): usuario administrador, credenciales y plugins sin asistente de instalación.
- `Jenkinsfile`: Checkout → Test (ruff + pytest en contenedor efímero `python:3.12-slim`) → Preparar entorno → Build → Prueba de humo e integración → Escaneo de seguridad → post.
- Disparo automático con **Poll SCM** cada 2 minutos.
- 15 pruebas unitarias del backend (`backend/tests/`) y etapa `test` en `backend/Dockerfile`.
- Prueba de humo e integración (`ci/prueba-integracion.sh`): 8 verificaciones de comunicación entre los dos contenedores, con reporte JUnit.
- Escaneo de vulnerabilidades de las dos imágenes con **Trivy** (`ci/escaneo-seguridad.sh`).
- Workflow de **GitHub Actions** (`.github/workflows/ci.yml`) con los jobs `pruebas` → `imagen`.
- `.gitattributes` para que los scripts conserven saltos de línea LF.

### Cambiado
- **Cambio incompatible:** las claves (`SECRET_KEY`, `DEMO_PASSWORD`) salen de `docker-compose.yml` y se leen del archivo `.env` (no se sube a GitHub). La API ya no arranca sin `SECRET_KEY`. Por eso la versión mayor pasa a 2.
- Puerto de la API publicado solo en `127.0.0.1`, `no-new-privileges` en los dos contenedores y cabeceras de seguridad en Nginx.

### Corregido
- La prueba de integración usaba `http://localhost` dentro del contenedor de Nginx (Alpine), que resolvía a IPv6 (`::1`) mientras Nginx solo escucha en IPv4; ahora usa `127.0.0.1`.
- Bug intencional del estado de la API (`"activo"` en lugar de `"ok"`) detectado por el pipeline y corregido.

## [1.0.0] - 2026-11-08

Entrega 1 (Semana 3): contenerización con Docker.

### Agregado
- **Servicio 1 – frontend:** `Dockerfile` en dos etapas (Node.js 22 compila Angular → Nginx 1.27 lo sirve en el puerto 80).
- **Servicio 2 – backend:** API REST en Flask + SQLite con gunicorn (`backend/`), en el puerto 3000.
- `docker-compose.yml` con la red `red-cronica`, el volumen de datos y el healthcheck del backend.
- `nginx/default.conf`: proxy inverso `/api/` → `backend:3000` (Service Discovery por el DNS interno de Docker).
- Registro, inicio de sesión con token y página **Ingresar** en Angular.
- Guía `docs/ENTREGA-1-DOCKER.md`.

## [0.1.0] - 2026-10-12

### Agregado
- Proyecto **Crónica Histórica** en Angular 20 (Inicio, Crónicas, Personajes y Contacto).
- Despliegue estático en GitHub Pages.

[3.0.0]: https://github.com/leydiloaiza22-boop/cronica-historica-angular/compare/v2.0.0...v3.0.0
[2.0.0]: https://github.com/leydiloaiza22-boop/cronica-historica-angular/compare/v1.0.0...v2.0.0
[1.0.0]: https://github.com/leydiloaiza22-boop/cronica-historica-angular/compare/v0.1.0...v1.0.0
[0.1.0]: https://github.com/leydiloaiza22-boop/cronica-historica-angular/releases/tag/v0.1.0
