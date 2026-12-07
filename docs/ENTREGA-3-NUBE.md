# Entrega final – Jenkins, CircleCI y GitHub Actions

Guía de la entrega final: la plataforma queda integrada con **dos contenedores**, **Jenkins** y **dos servicios de CI en la nube** que ejecutan el mismo flujo sobre los mismos scripts de `ci/`. Cada paso indica **qué captura tomar** (📸) y con qué nombre guardarla para el documento.

| Criterio | Dónde está |
|---|---|
| Contenedores + Jenkins con disparo automático | `docker-compose.yml`, `Jenkinsfile`, `jenkins/` (job creado con Job DSL y Poll SCM desde el arranque) |
| 1er servicio en la nube (equivalente a Travis CI) | **CircleCI**: `.circleci/config.yml` |
| 2º servicio en la nube (en lugar de Codeship) + publicación | **GitHub Actions**: `.github/workflows/ci.yml` + `ci/publicar-imagenes.sh` → **GitHub Container Registry** |
| Comparación de herramientas | Sección 6 de esta guía |
| Historial de cambios | [`CHANGELOG.md`](../CHANGELOG.md) y tags `v0.1.0` … `v3.0.0` |
| Solución de problemas | [`SOLUCION-DE-PROBLEMAS.md`](SOLUCION-DE-PROBLEMAS.md) |

## Flujo completo

```mermaid
flowchart LR
    dev[Integrante<br/>git push] --> gh[(GitHub<br/>main)]
    gh -- Poll SCM cada 2 min --> jk[Jenkins local<br/>Docker-in-Docker]
    gh -- webhook --> cc[CircleCI]
    gh -- evento push / PR --> ga[GitHub Actions]
    subgraph Mismo flujo en las tres herramientas
      t[ruff + pytest] --> b[docker compose build] --> i[Prueba de humo<br/>e integración] --> s[Trivy]
    end
    jk --> t
    cc --> t
    ga --> t
    s -- solo GitHub Actions,<br/>push a main o tag --> reg[(ghcr.io<br/>frontend y backend)]
```

Si una prueba falla, el pipeline se detiene en esa etapa en las tres herramientas: el código defectuoso no se convierte en imagen ni se publica.

---

## 1. CircleCI (primer servicio en la nube)

1. Entrar a <https://circleci.com> con **Log in with GitHub** (la cuenta dueña del repositorio).
2. **Projects → Set Up Project** en `cronica-historica-angular` → *Fastest: use the `.circleci/config.yml` in my repo* (rama `main`).
3. **Project Settings → Environment Variables**: crear `SECRET_KEY` (mínimo 16 caracteres) y `DEMO_PASSWORD`. Si no existen, el pipeline genera valores aleatorios de un solo uso.
4. Cada push o pull request ejecuta el workflow `ci`: **pruebas** (ruff + pytest, imagen `cimg/python:3.12`) → **imagen** (máquina `ubuntu-2404` con Docker: build, integración y Trivy).

📸 **circleci-proyecto.png**: proyecto conectado.
📸 **circleci-variables.png**: variables del proyecto (los valores no se ven).
📸 **circleci-workflow.png**: workflow `ci` en verde con los jobs `pruebas` → `imagen`.
📸 **circleci-tests.png**: pestaña **Tests** con las pruebas unitarias y de integración (JUnit).
📸 **circleci-artefactos.png**: pestaña **Artifacts** con `reportes/`.

## 2. GitHub Actions + GitHub Container Registry (segundo servicio)

El workflow que ya existía desde la Entrega 2 ahora **publica las imágenes** cuando todo pasa:

| Evento | Etiquetas publicadas |
|---|---|
| Push a `main` | `latest` y `sha-<commit>` |
| Tag `vX.Y.Z` | `X.Y.Z` y `sha-<commit>` |
| Pull request | No publica (solo prueba) |

Imágenes: `ghcr.io/leydiloaiza22-boop/cronica-historica-frontend` y `ghcr.io/leydiloaiza22-boop/cronica-historica-backend`. Se publican con el `GITHUB_TOKEN` del workflow (`permissions: packages: write`), sin crear tokens ni cuentas adicionales.

Después de la primera publicación, la dueña del repositorio debe hacer públicos los paquetes: perfil → **Packages** → cada paquete → **Package settings → Change visibility → Public**.

Cualquier persona puede descargar la imagen publicada:

```bash
docker pull ghcr.io/leydiloaiza22-boop/cronica-historica-backend:latest
```

📸 **actions-publicar.png**: ejecución en verde con el paso *Publicar en GitHub Container Registry*.
📸 **ghcr-paquetes.png**: pestaña **Packages** con las dos imágenes y sus etiquetas.

## 3. Jenkins (servidor propio)

```bash
cp jenkins/.env.example jenkins/.env          # editar las claves
docker compose -f jenkins/docker-compose.yml up -d --build
```

Entrar a <http://localhost:8090>. El job **cronica-historica** ya existe (Job DSL) y revisa GitHub cada 2 minutos. La primera ejecución tarda más porque descarga las imágenes base.

📸 **jenkins-job.png**: job creado automáticamente, con *Poll SCM* en su configuración.
📸 **jenkins-etapas.png**: vista de etapas en verde.
📸 **jenkins-test-result.png**: *Test Result*.

## 4. Build fallido y su corrección

1. Commit *Prueba: cambia el puerto del proxy de Nginx (build fallido a propósito)*: `nginx/default.conf` apunta a `backend:3001`.
2. Resultado en las tres herramientas: pruebas unitarias en verde, **prueba de integración en rojo** (`nginx_reenvia_api_al_backend` y las rutas por el proxy responden 502). GitHub Actions no publica imágenes.
3. Commit *Corrige el puerto del proxy de Nginx*: vuelve a `3000` y todo queda en verde.

📸 **circleci-rojo-verde.png**: historial de CircleCI con el build rojo y el verde.
📸 **circleci-falla-integracion.png**: el paso *Prueba de humo e integración* con las líneas `[FALLA]`.
📸 **actions-rojo-verde.png** y **jenkins-rojo-verde.png**: lo mismo en las otras dos herramientas.

## 5. Versiones (versionado semántico)

Los tags marcan el último commit de cada entrega:

| Tag | Commit | Entrega |
|---|---|---|
| `v0.1.0` | `9193b65` | Proyecto Angular y GitHub Pages |
| `v1.0.0` | `025a0cb` | Entrega 1: Docker |
| `v2.0.0` | `a385ec0` | Entrega 2: Jenkins |
| `v3.0.0` | commit *Publica la versión 3.0.0* | Entrega final |

```bash
git tag -a v1.0.0 025a0cb -m "Entrega 1: contenerización con Docker"
git push origin --tags
```

En GitHub: **Releases → Draft a new release** sobre cada tag, con el texto de esa versión en el `CHANGELOG.md`.

📸 **tags-releases.png**: página **Releases** con las cuatro versiones.

## 6. Comparación de las herramientas

### Tiempos medidos (mismo commit en las tres herramientas)

Commit de demostración `390a69b` (*Agrega la versión de la API en /api/status*), enviado a las tres herramientas con un solo push:

| Herramienta | Pruebas (ruff + pytest) | Build + integración + Trivy | Total | Espera hasta iniciar |
|---|---|---|---|---|
| Jenkins (local) | 2 min 29 s | 15 min 31 s | 20 min 24 s | unos 3 min (Poll SCM cada 2 min) |
| CircleCI | 12 s | 1 min 4 s | 1 min 23 s | 3 s |
| GitHub Actions | 19 s | 1 min 14 s | 1 min 40 s | 3 s |

> Jenkins: build #10. Los builds #8 y #9 del mismo commit no terminaron por un corte de red al descargar los paquetes de npm (problema 7 de [SOLUCION-DE-PROBLEMAS.md](SOLUCION-DE-PROBLEMAS.md)); el #10 se relanzó a mano. Jenkins corre en un portátil con Docker Desktop y no conserva caché de build entre ejecuciones, por eso cada build vuelve a descargar las imágenes base y los paquetes. En la nube, las máquinas son más rápidas y los jobs arrancan en segundos.

### Configuración, costos y operación

| Concepto | Jenkins | CircleCI | GitHub Actions |
|---|---|---|---|
| Archivo | `Jenkinsfile` (+ `jenkins/` para el servidor) | `.circleci/config.yml` | `.github/workflows/ci.yml` |
| ¿Quién opera el servidor? | El grupo (contenedor en un equipo, JCasC + Job DSL) | CircleCI (nube) | GitHub (nube) |
| Entorno de ejecución | Contenedor efímero `python:3.12-slim` + Docker-in-Docker | Contenedor `cimg/python:3.12` + VM `ubuntu-2404` | VM `ubuntu-latest` |
| Disparo | Poll SCM cada 2 min (webhook requiere un túnel público) | Webhook de GitHub en cada push / PR | Evento de GitHub en cada push / PR |
| Secretos | Credenciales de Jenkins | Variables del proyecto | Secretos del repositorio |
| Reportes | *Test Result*, vista de etapas, artefactos | Pestañas *Tests* y *Artifacts* | Registro por paso, artefactos |
| Publicación de imágenes | No configurada | No configurada | ghcr.io con `GITHUB_TOKEN` |
| Costo | Software gratuito; el costo es el equipo encendido (≥ 4 GB de RAM libres) y el tiempo de mantenimiento | Plan gratuito: 30 000 créditos al mes (hasta 6 000 minutos en la clase pequeña), 5 usuarios activos | Gratuito en repositorios públicos |
| Disponibilidad | Solo mientras el equipo esté encendido | Siempre | Siempre |

### Recomendación para el proyecto

Para **Crónica Histórica** recomendamos **GitHub Actions** como herramienta principal: el código ya está en GitHub, no hay servidor que mantener, es gratuito en repositorios públicos y publica las imágenes en ghcr.io sin credenciales adicionales. **CircleCI** fue unos segundos más rápida y presenta mejor las pruebas (pestaña *Tests*), pero exige otra cuenta y otra configuración de secretos; es una buena segunda opción. **Jenkins** conviene cuando el código o las imágenes no pueden salir de la infraestructura propia o se necesitan plugins a medida; para un proyecto académico, el costo de mantenerlo encendido y actualizado es mayor que su beneficio.
