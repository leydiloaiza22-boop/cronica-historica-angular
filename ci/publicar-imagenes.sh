#!/usr/bin/env bash
# =========================================================
# Publica las dos imágenes en GitHub Container Registry (ghcr.io).
# Se ejecuta en GitHub Actions DESPUÉS de las pruebas, la prueba de
# integración y el escaneo: solo se publica lo que pasó todo.
# Etiquetas:
#   sha-<commit>  siempre (trazabilidad: qué commit generó la imagen)
#   latest        en la rama main
#   X.Y.Z         al subir un tag vX.Y.Z (versionado semántico)
# La clave es el GITHUB_TOKEN del workflow (permiso packages: write).
# =========================================================
set -euo pipefail

: "${GHCR_TOKEN:?Falta GHCR_TOKEN (GITHUB_TOKEN del workflow)}"
: "${GITHUB_REPOSITORY_OWNER:?Falta GITHUB_REPOSITORY_OWNER}"
: "${GITHUB_SHA:?Falta GITHUB_SHA}"

REGISTRO="ghcr.io"
# ghcr.io exige el nombre del dueño en minúsculas
DUENO="$(printf '%s' "$GITHUB_REPOSITORY_OWNER" | tr '[:upper:]' '[:lower:]')"

etiquetas=("sha-${GITHUB_SHA:0:7}")
if [ "${GITHUB_REF:-}" = "refs/heads/main" ]; then
  etiquetas+=("latest")
fi
if [[ "${GITHUB_REF:-}" == refs/tags/v* ]]; then
  etiquetas+=("${GITHUB_REF#refs/tags/v}")
fi

echo "$GHCR_TOKEN" | docker login "$REGISTRO" -u "${GITHUB_ACTOR:-$DUENO}" --password-stdin

for servicio in frontend backend; do
  origen="cronica-historica-$servicio:1.0"
  for etiqueta in "${etiquetas[@]}"; do
    destino="$REGISTRO/$DUENO/cronica-historica-$servicio:$etiqueta"
    echo "==> Publicando $destino"
    docker tag "$origen" "$destino"
    docker push "$destino"
  done
done

docker logout "$REGISTRO"
echo "OK Imágenes publicadas: https://github.com/$DUENO?tab=packages"
