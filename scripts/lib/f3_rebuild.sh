#!/usr/bin/env bash
# f3_rebuild.sh — biblioteca de reconstrucción de los sandboxes F3 (tarjeta
# docker-refresh, 2026-12-20). Se carga con `source` desde
# scripts/vigilancia_diaria.sh (hereda su RAIZ y su DOCKER_BIN) y también se
# ejecuta directamente, para reconstruir a mano con la MISMA función:
#
#   bash scripts/lib/f3_rebuild.sh construir <cli> [VERSION]   # VERSION=latest
#
# Cada imagen lleva la etiqueta io.escrubery.receta-sha256 = sha256 de su
# Dockerfile en el momento del build: así la vigilancia detecta si la receta
# cambió. La decisión de reconstruir vive en f3_decidir (función pura: ni
# docker ni red); su prueba es scripts/tests/test_f3_rebuild.sh.
#
# Contrato con el llamador: construir() devuelve distinto de 0 si falla y NO
# toca FALLOS; el contador lo incrementa quien llama.

# Ejecución directa: defaults propios. Cargada con source ya vienen del
# llamador (${VAR:-} no dispara `set -u`).
RAIZ="${RAIZ:-$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/../.." && pwd)}"
DOCKER_BIN="${DOCKER_BIN:-${ESCRUBERY_DOCKER_BIN:-docker}}"

# Ruta del Dockerfile de un CLI (codex-cli usa Dockerfile.codex).
f3_dockerfile_de() {
  local nombre="Dockerfile.$1"
  if [ "$1" = "codex-cli" ]; then nombre="Dockerfile.codex"; fi
  echo "$RAIZ/docker/sandbox/$nombre"
}

# sha256 del contenido del Dockerfile (la «receta»); vacío si no se puede leer.
f3_receta_sha() {
  local df
  df=$(f3_dockerfile_de "$1") || return 1
  shasum -a 256 "$df" 2>/dev/null | awk '{print $1}'
}

# Etiqueta io.escrubery.receta-sha256 de una imagen; vacío si la imagen no existe,
# no lleva la etiqueta o docker falla.
f3_etiqueta() {
  "$DOCKER_BIN" image inspect --format '{{index .Config.Labels "io.escrubery.receta-sha256"}}' "$1" 2>/dev/null || true
}

# Decisión de reconstrucción para un CLI. Función pura: ni docker ni red.
#   $1 imagen_existe         si | no
#   $2 etiqueta              valor de io.escrubery.receta-sha256 en la imagen
#   $3 hash_actual           sha256 del Dockerfile vigente (f3_receta_sha)
#   $4 v_sandbox             versión que imprime el binario (vacío = ilegible)
#   $5 publicada_es_mayor    si | no (version_es_mayor, fail-closed)
# Imprime UNA palabra, en este orden de prioridad:
#   ausente   la imagen no existe
#   receta    la etiqueta falta o difiere del hash del Dockerfile
#   ilegible  receta vigente pero el sandbox no imprime versión
#   version   receta vigente, versión legible y la publicada es mayor
#   ninguna   no hay motivo de reconstruir
f3_decidir() {
  local imagen_existe="$1" etiqueta="$2" hash_actual="$3" v_sandbox="$4" publicada_es_mayor="$5"
  if [ "$imagen_existe" != "si" ]; then echo ausente; return; fi
  if [ -z "$etiqueta" ] || [ "$etiqueta" != "$hash_actual" ]; then echo receta; return; fi
  if [ -z "$v_sandbox" ]; then echo ilegible; return; fi
  if [ "$publicada_es_mayor" = "si" ]; then echo version; return; fi
  echo ninguna
}

# Construye la imagen del CLI con la versión indicada (build-arg), --pull y la
# etiqueta de receta. Devuelve 0 si construye; distinto de 0 si falla (el
# llamador incrementa FALLOS: la corrida es resiliente y continúa).
construir() {
  local cli="$1" imagen="$2" version="$3"
  local dockerfile hash
  dockerfile=$(f3_dockerfile_de "$cli")
  if [ ! -f "$dockerfile" ]; then
    echo "FALLO construyendo $imagen (receta ausente: $dockerfile)"
    return 1
  fi
  hash=$(f3_receta_sha "$cli")
  if [ -z "$hash" ]; then
    echo "FALLO construyendo $imagen (receta ilegible: $dockerfile)"
    return 1
  fi
  if ! "$DOCKER_BIN" build -q --pull --build-arg "VERSION=$version" \
    --label "io.escrubery.receta-sha256=$hash" -t "$imagen" \
    "$RAIZ/docker/sandbox" -f "$dockerfile" >/dev/null; then
    echo "FALLO construyendo $imagen (continuando con el resto)"
    return 1
  fi
  return 0
}

# Ejecución directa: `construir <cli> [VERSION]` reconstruye
# escrubery-sandbox-<cli> con la misma función que usa la vigilancia.
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  set -uo pipefail
  if [ "$#" -lt 2 ] || [ "$1" != "construir" ]; then
    echo "uso: bash scripts/lib/f3_rebuild.sh construir <cli> [VERSION]" >&2
    exit 2
  fi
  cli="$2"
  version="${3:-latest}"
  imagen="escrubery-sandbox-$cli"
  if construir "$cli" "$imagen" "$version"; then
    echo "OK: $imagen reconstruida (VERSION=$version, receta-sha256=$(f3_etiqueta "$imagen"))"
    exit 0
  fi
  exit 1
fi
