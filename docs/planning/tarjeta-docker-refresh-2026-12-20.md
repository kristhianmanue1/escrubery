# Tarjeta: docker-refresh — sandboxes sobre bases con soporte y reconstrucción por receta (T1)

**Fecha:** 2026-12-20 · **Clase:** Architectural (incumple Bounded: cambia dependencias —imágenes base— y añade archivos de producción nuevos: la biblioteca de reconstrucción y su prueba)
**Estado:** APROBADA (Operador, por conducto del supervisor, 2026-12-20 05:06), EJECUTADA (05:39, `escrubery-eje-glm54-docker`) y VERIFICADA. Adversarial r1 (05:45): **`fix-and-retry`** — 0 BLOCKER/HIGH, 2 MED, 3 LOW. Ronda 2 del ejecutor (05:57–06:04): 5 arreglos documentales y de prueba, sin reconstruir. Adversarial r2 (06:09): **`proceed`** (`escrubery-rev-deepseek-docker`, DeepSeek) — 0 BLOCKER/HIGH/MED, 3 LOW que van al dossier.
**Plan:** `plan-refresco-infra-2026-12-20.md` (cubre D2, D3, D5 y D1).

## Diagnóstico (medido por el orquestador, 2026-12-20)

| Hallazgo | Evidencia |
|---|---|
| 7 de 8 recetas en `node:20-alpine`; Node 20 sin soporte desde 2026-04-30 | La etiqueta del registro está congelada en 20.20.2; las imágenes corren `v20.20.2` |
| `kimi-code` roto | `--version` da `SyntaxError`: `node:zlib` no exporta `createZstdDecompress`; el paquete exige Node ≥ 24.15 |
| `cline` degradado | `Cannot open directory /etc/ssl/certs`; después imprime `3.0.76` |
| `qwen-code` fuera de requisito | 0.29.0 sobre Node 20; el paquete exige Node ≥ 22 |
| Un sandbox roto nunca se reconstruye | `scripts/vigilancia_diaria.sh` sólo reconstruye si la versión es legible y mayor, y construye sin `--pull` |

Sanos a la fecha: `claude-code` 2.1.353, `codex-cli` 0.180.0-alpha.8, `opencode` 1.19.6.

## Alcance

1. **Bases.** `node:20-alpine` → `node:24-alpine` en las 7 recetas; `Dockerfile.cline`: `node:22-slim` → `node:24-slim` más `ca-certificates`. Si un CLI no arranca en Alpine, ese Dockerfile pasa a `node:24-slim` y se declara. `grok-build` y `grok-cli-community`: sólo cambio de base; no se construyen ni ejecutan (sin ToS curado para ejecución) y quedan `inconclusive`.
2. **Reconstrucción.** `construir()` usa `--pull` y etiqueta la imagen con `io.escrubery.receta-sha256=<sha256 del Dockerfile>`. Se reconstruye cuando la imagen falta, cuando la etiqueta falta o difiere del hash de la receta, cuando la versión del sandbox es ilegible, o cuando la publicada es mayor que la del sandbox (regla vigente). La decisión vive en `scripts/lib/f3_rebuild.sh` (función pura `f3_decidir`), con prueba en `scripts/tests/test_f3_rebuild.sh`; ejecutada directamente con `construir <cli> [VERSION]` reconstruye una imagen con la misma función que usa la vigilancia.
3. **Reconstrucción única** de las 6 imágenes desde el worktree, con `VERSION` igual a la versión publicada en BD (consulta `consultar_version` de `scripts/vigilancia_diaria.sh`) o `latest` si está vacía. Antes de construir se anotan los IDs de las imágenes viejas; al terminar se borran sólo esos IDs. Sin `prune`.
4. **Documentación:** `docs/VIGILANCIA.md`, §Semántica de versiones (F3): cuándo se reconstruye y cómo reconstruir a mano.

## Contrato

**Presupuesto de contexto:** cabe holgado.
**Entradas:** esta tarjeta; `scripts/vigilancia_diaria.sh` (bloque F3); `docs/VIGILANCIA.md`; `AGENTS.md`.
**Salidas:** 8 Dockerfiles; `scripts/vigilancia_diaria.sh`; `scripts/lib/f3_rebuild.sh`; `scripts/tests/test_f3_rebuild.sh`; `docs/VIGILANCIA.md`; reporte.

### Definition of Done (checks ejecutables)
- [ ] D3: `grep -h '^FROM' docker/sandbox/Dockerfile.* | sort -u` sólo devuelve `FROM node:24-alpine` y `FROM node:24-slim`.
- [ ] D2, para cada `cli` en `claude-code codex-cli opencode qwen-code kimi-code cline`: `docker run --rm --network none escrubery-sandbox-$cli --version` sale 0 e imprime una versión; en `cline` la salida no contiene `/etc/ssl/certs`.
- [ ] `docker run --rm --network none --entrypoint node escrubery-sandbox-kimi-code --version` empieza por `v24.`.
- [ ] D5: `bash scripts/tests/test_f3_rebuild.sh` sale 0; con la lógica anterior (sin etiqueta ni caso «ilegible») la prueba falla (control negativo).
- [ ] `bash -n scripts/vigilancia_diaria.sh` y `bash -n scripts/lib/f3_rebuild.sh` salen 0.
- [ ] Para cada imagen reconstruida, `docker image inspect --format '{{index .Config.Labels "io.escrubery.receta-sha256"}}'` coincide con `shasum -a 256` de su Dockerfile.
- [ ] No queda ninguna imagen `escrubery-sandbox-*` vieja: `docker images --format '{{.Repository}} {{.ID}}' | grep escrubery-sandbox` lista 6 y ninguno tiene los IDs anotados antes de construir.
- [ ] D1: `bash scripts/ci_local.sh` sale 0.
- [ ] `git status --porcelain` no lista nada bajo `datos/`.

### Procedencia (§7)
- [ ] No se ejecuta introspección ni ingesta a mano: las capturas las produce la vigilancia de las 09:00 sobre las imágenes nuevas.

## Límites declarados

- `grok-build` y `grok-cli-community`: base actualizada sin prueba.
- La vigilancia del checkout raíz sigue con el script viejo hasta integrarse esta tarjeta (§Riesgos del plan).

## Resultado (2026-12-20)

- **Sandboxes:** 8 recetas en Node 24 (7 `node:24-alpine`; `cline`, `node:24-slim` con `ca-certificates`). Las 6 imágenes reconstruidas responden `--version` con exit 0 sobre Node v24.24.0; `kimi-code` y `cline` quedaron sanos. Ningún CLI necesitó glibc.
- **Reconstrucción:** `scripts/lib/f3_rebuild.sh` (función pura `f3_decidir`: `ausente > receta > ilegible > version > ninguna`) y `construir` con `--pull` y etiqueta de receta; `scripts/vigilancia_diaria.sh` la usa en el bloque F3. Prueba: 44 OK en el bash 3.2 del sistema; control negativo independiente del revisor: 12 fallos.
- **Gate (D1):** `scripts/ci_local.sh` exit 0 en la rama `agent/docker` con T0 integrado (HEAD `2df8362`), por ejecución del revisor.
- **Desviaciones declaradas:**
  1. Tres recetas no fijan versión por no declarar `ARG VERSION`: `kimi-code` y `grok-cli-community` (última de npm) y `grok-build` (instalador `curl`). Hoy la imagen de `kimi-code` quedó en 2.10.1 con 2.7.2 en la base de datos. Fijarlas va en otro ticket.
  2. Un caso `ilegible` con receta, base y `VERSION` sin cambios reutiliza la capa cacheada de `npm install`: reintenta a diario sin reparar solo. Visible por `FALLOS` (exit 2).
- **Para el dossier (LOW del revisor):**
  1. La etiqueta ata cada imagen al árbol que la construyó: no ejecutar el script nuevo desde un árbol con Dockerfiles distintos, y antes del primer ciclo de las 09:00 tras el merge comprobar que las 6 dan `ninguna`.
  2. En `docs/VIGILANCIA.md`, el mapa real es `codex-cli` → `Dockerfile.codex`.
  3. Ticket pendiente de decreto para `ARG VERSION`.
- **Grok:** `grok-build` y `grok-cli-community` sólo cambiaron de base; no se construyeron ni ejecutaron (`inconclusive`).

## Git propuesto (aplica el Mediador)

- **Permitido al ejecutor:** `docker build`, `pull`, `run --rm`, `image inspect` y `rmi`, sólo sobre imágenes `escrubery-sandbox-*`. Sin `prune`; sin otros contenedores o imágenes; no levantar Docker si está apagado; no construir entre 08:55 y 09:15; no ejecutar `scripts/vigilancia_diaria.sh` (su bloque de custodia hace commit y push). Sin `commit`, `push`, `stash` ni `install`.
- Rama: `agent/docker` · Commit sugerido: `build(sandbox): bases Node 24 y reconstrucción por receta`. El mensaje cita las rutas nuevas `scripts/lib/f3_rebuild.sh` y `scripts/tests/test_f3_rebuild.sh` (gate `scripts/hooks/commit-msg`).
- **Lote:** folio `ESC-LOTE-20261220-02`. Commit hecho en la rama por el orquestador el 2026-12-20, por ruta explícita, tras `proceed` (autorización de Git del Operador por conducto del supervisor, 05:06). **PROPUESTO** al Mediador: push de la rama y merge a `main` por avance rápido, después de `agent/lint` y `agent/infra`.
