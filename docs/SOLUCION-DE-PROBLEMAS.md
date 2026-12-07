# Sugerencias para la solución de problemas

Problemas que el grupo encontró durante las tres entregas, con su causa, la solución aplicada, cómo evitarlo y dónde está la evidencia. Para errores rápidos de instalación de Jenkins ver también la tabla de la sección 10 de [ENTREGA-2-JENKINS.md](ENTREGA-2-JENKINS.md).

| # | Problema | Entrega | Herramienta |
|---|---|---|---|
| 1 | Contraseñas escritas en `docker-compose.yml` | 1 → 2 | Docker Compose |
| 2 | La prueba de integración falla con `localhost` dentro del contenedor de Nginx | 2 | GitHub Actions |
| 3 | El README indicaba una contraseña demo que ya no existía | 3 | Documentación |
| 4 | Aviso de Node.js 20 obsoleto en `actions/upload-artifact@v4` | 3 | GitHub Actions |
| 5 | Codeship cerrado y Travis CI sin plan gratuito | 3 | Servicios en la nube |
| 6 | `exec format error` y disco lleno en el equipo que ejecuta Jenkins | 3 | Docker Desktop |
| 7 | `npm ci` se queda sin red en el build de Jenkins (`ETIMEDOUT`) | 3 | Jenkins |

---

## 1. Contraseñas escritas en `docker-compose.yml`

- **Síntoma:** la retroalimentación de la Entrega 1 señaló que `SECRET_KEY` y la contraseña demo estaban escritas en `docker-compose.yml`, es decir, publicadas en GitHub.
- **Causa:** para que el proyecto "funcionara a la primera" se pusieron los valores directamente en el archivo de orquestación.
- **Solución:** el backend lee las claves con `env_file: .env`; `.env` está en `.gitignore` y en el repositorio solo queda `.env.example`. La API ya no tiene valores por defecto: si falta `SECRET_KEY`, no arranca. En CI las claves vienen de las credenciales de Jenkins, los secretos de GitHub Actions y las variables del proyecto en CircleCI (`ci/crear-env.sh`).
- **Prevención:** ningún archivo versionado debe contener claves; revisar `git diff` antes de cada commit y usar plantillas `*.example`.
- **Evidencia:** commit `5816f6c` (Entrega 2), tabla 6 del documento de la Entrega 2.

## 2. La prueba de integración falla con `localhost` dentro del contenedor de Nginx

- **Síntoma:** el primer workflow de GitHub Actions (run **#1**, commit `9ab4c9c`) terminó en rojo en el job *Build, prueba de humo e integración* (`Process completed with exit code 1`), aunque en Jenkins las mismas verificaciones pasaban.
- **Causa:** las verificaciones 4 y 5 de `ci/prueba-integracion.sh` llamaban a `http://localhost/...` con `wget` dentro del contenedor `nginx:1.27-alpine`. En Alpine `localhost` puede resolverse primero a la dirección IPv6 `::1`, y Nginx solo escucha en IPv4 (`listen 80;`), así que la conexión se rechaza.
- **Solución:** usar la dirección IPv4 explícita `http://127.0.0.1/...` (commit `df668eb`). El run **#2** quedó en verde.
- **Prevención:** dentro de contenedores, usar `127.0.0.1` o el nombre del servicio en lugar de `localhost`; si se necesita IPv6, agregar `listen [::]:80;` en Nginx.
- **Evidencia:** pestaña **Actions**, runs #1 (rojo) y #2 (verde); diff de `df668eb`.

## 3. El README indicaba una contraseña demo que ya no existía

- **Síntoma:** al revisar el repositorio para la entrega final, el README seguía indicando `demo@cronica.com` / `Cronica2026`, pero esa contraseña ya no existe: quien siguiera el README no podía iniciar sesión.
- **Causa:** en la Entrega 2 la contraseña demo pasó a la variable `DEMO_PASSWORD` del `.env`, pero el README no se actualizó.
- **Solución:** el README remite a la variable `DEMO_PASSWORD` del archivo `.env`.
- **Prevención:** cuando cambia la configuración, buscar en todo el repositorio el valor anterior (`git grep Cronica2026`) y actualizar la documentación en el mismo commit.
- **Evidencia:** commit *Corrige la contraseña demo del README…* (Entrega final).

## 4. Aviso de Node.js 20 obsoleto en `actions/upload-artifact@v4`

- **Síntoma:** cada ejecución de GitHub Actions mostraba en *Annotations*: `Node.js 20 is deprecated. The following actions target Node.js 20 but are being forced to run on Node.js 24: actions/upload-artifact@v4`.
- **Causa:** la versión 4 de la acción se ejecuta con Node.js 20, que GitHub retiró de sus ejecutores.
- **Solución:** actualizar a `actions/upload-artifact@v6`, que usa Node.js 24.
- **Prevención:** revisar las *Annotations* de cada ejecución, no solo si quedó en verde; los avisos de hoy son los errores de mañana.
- **Evidencia:** *Annotations* del run #1 de Actions (1 error y 2 avisos); commit *Actualiza actions/upload-artifact a v6…*.

## 5. Codeship cerrado y Travis CI sin plan gratuito

- **Síntoma:** el plan de la Entrega 2 era integrar Travis CI y Codeship, pero Codeship dejó de existir (CloudBees lo cerró el 31 de enero de 2026) y Travis CI ya no tiene plan gratuito permanente.
- **Causa:** cambios comerciales de los proveedores.
- **Solución:** se eligieron **CircleCI** (plan gratuito de 30 000 créditos al mes, máquinas Linux con Docker) y **GitHub Actions** (gratuito en repositorios públicos), sobre los mismos scripts de `ci/` que usa Jenkins.
- **Prevención:** mantener la lógica del pipeline en scripts propios (`ci/*.sh`) y no en la sintaxis de una sola herramienta: cambiar de proveedor solo exige un archivo de configuración nuevo.
- **Evidencia:** `.circleci/config.yml`, `.github/workflows/ci.yml`, carpeta `ci/`.

## 6. `exec format error` y disco lleno en el equipo que ejecuta Jenkins

- **Síntoma:** al levantar la versión final en el equipo de un integrante, `docker compose up --wait` terminó con `container cronica-backend is unhealthy`; el contenedor se reiniciaba en bucle (`Restarting (255)`) y su log repetía `exec /usr/local/bin/gunicorn: exec format error`. Incluso `docker run --rm python:3.12-slim python -V` fallaba igual, aunque la arquitectura era correcta (`amd64` en un equipo `x86_64`). Minutos después, al levantar Jenkins, Docker respondió `write .../metadata.db: read-only file system` y `input/output error` al listar imágenes. Ya con espacio, la imagen de Jenkins construida durante el fallo no arrancaba: `unable to find user jenkins: no matching entries in passwd file`.
- **Causa:** el disco `C:` estaba lleno (105 MB libres de 119 GB). Docker Desktop guarda imágenes y volúmenes en un disco virtual (`docker_data.vhdx`) dentro de `C:`; al crecer con las imágenes del proyecto no pudo escribir, dejó capas de imágenes incompletas (de ahí el `exec format error` y el usuario `jenkins` inexistente) y luego pasó a solo lectura. Un primer intento de mover el disco de Docker a otra unidad también falló sin aviso, porque la mudanza necesita espacio libre en `C:`.
- **Solución:** 1) liberar espacio en `C:` desactivando la hibernación (`powercfg /h off` como administrador borra `hiberfil.sys`, 7,7 GB); 2) mover el disco de Docker a la unidad `A:` (*Settings → Resources → Advanced → Disk image location*), lo que liberó otros 5 GB; 3) reconstruir sin caché (`docker compose build --pull --no-cache`). Después: 8/8 verificaciones de integración y el primer build de Jenkins en verde.
- **Prevención:** verificar el espacio libre antes de instalar Jenkins (la guía de la Entrega 2 pide 10 GB como mínimo y 20 GB recomendados) y revisar `docker system df`. Cuando un error ocurre en un solo equipo y no en CI, sospechar primero del entorno local. Es una ventaja de los servicios en la nube: cada build empieza en una máquina limpia.
- **Evidencia:** salida de consola guardada (`exec format error`, `read-only file system`, espacio libre de `C:` antes y después) y build #1 de Jenkins en verde.

## 7. `npm ci` se queda sin red en el build de Jenkins

- **Síntoma:** con el commit de demostración, Jenkins se quedó en la etapa *Build*. El build #8 se canceló por el límite de 30 minutos del `Jenkinsfile` (*Timeout has been exceeded*) y el #9 falló después de 19 minutos en `RUN npm ci` con `npm error network read ETIMEDOUT`. GitHub Actions y CircleCI pasaron en verde con el mismo commit.
- **Causa:** un corte de red temporal mientras Docker-in-Docker descargaba los paquetes de npm del frontend. El daemon de Jenkins no conserva caché de build entre ejecuciones (`docker system df` muestra *Build Cache 0B*), así que cada build vuelve a descargar todos los paquetes y depende de la red del equipo.
- **Solución:** comprobar la conexión desde el contenedor (`wget https://registry.npmjs.org/...` respondió en 1,6 s) y relanzar el build: el #10 quedó en verde en 20 minutos.
- **Prevención:** reintentos en npm (`npm ci --fetch-retries=5 --fetch-timeout=60000` o un `.npmrc`), conservar la caché de build de Docker entre ejecuciones o usar un mirror de npm; y un límite de tiempo por etapa para que el fallo se vea antes.
- **Evidencia:** builds #8 (ABORTED) y #9 (FAILURE, `ETIMEDOUT`) del job `cronica-historica` en Jenkins, y el #10 en verde.

## Otros errores comunes al configurar CircleCI y GitHub Container Registry

No se presentaron en este proyecto, pero conviene vigilarlos:

- `denied: permission_denied` al publicar en ghcr.io → el job necesita `permissions: packages: write`.
- `repository name must be lowercase` → el dueño del repositorio debe ir en minúsculas en la ruta de la imagen (`ci/publicar-imagenes.sh` ya lo convierte).
- El paquete aparece como **privado** en ghcr.io → *Package settings → Change visibility → Public*.
- CircleCI no inicia builds → el proyecto no se ha conectado en *Projects → Set Up Project* o falta `.circleci/config.yml` en `main`.

## Build fallido a propósito (requisito de la entrega)

No es un problema accidental, pero sirve de ejemplo de cómo se localiza un error: el commit *Prueba: cambia el puerto del proxy de Nginx* apuntó el proxy a `backend:3001`. Las pruebas unitarias pasaron (el backend estaba bien), pero la **prueba de integración** falló en Jenkins, GitHub Actions y CircleCI (`nginx_reenvia_api_al_backend` y las rutas por el proxy responden 502). El commit *Corrige el puerto del proxy de Nginx* volvió a `3000` y los tres pipelines quedaron en verde. Muestra por qué no bastan las pruebas unitarias: la comunicación entre contenedores solo se prueba levantándolos juntos.
