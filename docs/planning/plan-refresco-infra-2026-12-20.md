# Plan: refresco de infraestructura Docker (gate, sandboxes, versiones)

**Fecha:** 2026-12-20 · **Clase:** Architectural (plan multi-tarea; T1 y T2 cambian dependencias: imágenes base)
**Estado:** APROBADO por el Operador (por conducto del supervisor, 2026-12-20 05:06: «si autorizado las tres») y EJECUTADO: T0, T1 y T2 con `proceed` de su revisor independiente; dossiers `ESC-LOTE-20261220-01` a `03` PROPUESTOS; sin push ni merge.

## Notas al cierre (2026-12-20)

- **Antes del primer ciclo de las 09:00 tras el merge:** comprobar con `f3_decidir` que los seis sandboxes dan `ninguna`. No ejecutar el script nuevo desde un árbol cuyos Dockerfiles no sean los que construyeron las imágenes.
- **Sin verificar:** `ci.yml` en la nube (sin presupuesto de Actions); `grok-build` y `grok-cli-community` (sólo cambiaron de base).
- **Para quien tenga un volumen de la versión 16:** requiere `pg_upgrade`; `container_name` es fijo (preexistente).
- **Candidatos que salieron de las rondas, sin ticket ni decreto:** fijar por versión las recetas sin `ARG VERSION` (`kimi-code`, `grok-cli-community`, `grok-build`); el caso «ilegible» con la capa cacheada; leer la versión del sandbox con `--network none`; el fallo intermitente de `backend/src/http/auth.spec.ts` (`Received: 404`).
**Origen:** orden directa del Operador al orquestador (pane w8G:p1): «analiza tu proyecto, creo debes actualizar lo que tenemos en docker». El diagnóstico con evidencia vive en las tarjetas.
**DoD:** este plan es la fuente única de criterios; cada tarjeta referencia los que cubre (ADR-0001, «Fuente única de DoD»).

## Objetivo y criterio de cierre

Que lo que escrubery tiene en Docker vuelva a ser reproducible y sostenido: sandboxes sobre bases con soporte y funcionando, un mecanismo que reconstruya cuando cambia la receta o el sandbox queda ilegible, `compose` y CI en versiones vigentes, y el gate local en verde.

### Criterios del plan (D1–D6)

- **D1** `bash scripts/ci_local.sh` sale 0 e imprime `CI LOCAL: VERDE`.
- **D2** Las seis imágenes `escrubery-sandbox-{claude-code,codex-cli,opencode,qwen-code,kimi-code,cline}` responden `--version` con exit 0 y versión legible, sobre Node 24.
- **D3** Ningún `docker/sandbox/Dockerfile.*` usa una base fuera de soporte.
- **D4** `docker compose` levanta PostgreSQL 18 en un puerto configurable sin chocar con el local; `db:migrate`, `db:verificar` y `npm test` pasan contra ella.
- **D5** Un cambio de receta o un sandbox ilegible provocan reconstrucción, verificado por prueba automática.
- **D6** Intacto lo duro: sin secretos ni rutas personales; `datos/` no se edita a mano.

## Hitos

- **H-R1 — cierre del plan** (merge a `main` de las tres ramas): dispara ronda adversarial. Cada tarjeta lleva además su revisor independiente antes de su dossier.

## Tareas

| Tarea | Tarjeta | Clase | Depende de | Cubre |
|---|---|---|---|---|
| T0 | `tarjeta-lint-higiene-2026-12-20.md` | Bounded | — | D1 |
| T1 | `tarjeta-docker-refresh-2026-12-20.md` | Architectural | T0 | D2, D3, D5, D1 |
| T2 | `tarjeta-infra-versions-2026-12-20.md` | Architectural | T0 | D4, D1 |

## Orquestación

- Ejecutores: GLM 5.4 con OpenCode. Revisor: OpenCode con DeepSeek o Qwen de Alibaba (orden directa del Operador, 2026-12-20). Máximo dos ejecutores a la vez: uno toma T1; otro, T0 y después T2.
- Un worktree y una rama `agent/<tarea>` por ejecutor: `agent/lint`, `agent/docker`, `agent/infra`. La política §8 cita `feat/` y `fix/` como buena práctica; se usa `agent/` porque la herramienta de nombres de la flota liga rama y nombre de agente.
- Sin `commit`, `push` ni merge sin autorización del Mediador; al cierre, dossier con folio por rama (skevi ADR-044).

## Riesgos / supuestos

- **Las imágenes son estado compartido.** Hasta integrarse T1, la vigilancia de las 09:00 corre desde el checkout raíz con el script viejo: funciona con las imágenes nuevas y, si un CLI publica una versión mayor en ese lapso, lo reconstruiría una vez con la receta vieja. Transitorio.
- **musl:** un CLI puede no arrancar en Alpine; T1 prevé pasar ese Dockerfile a `node:24-slim`.
- **Docker compartido:** paca-runner, actions-runner, agentmemory y emd-stack usan el mismo Docker Desktop. T1 sólo toca imágenes `escrubery-sandbox-*` y no corre cerca de las 09:00.
- **CI de GitHub sin verificar:** sin presupuesto de Actions, el cambio en `ci.yml` no se puede probar en la nube; T2 lo declara.

## Fuera de alcance (actos del Operador)

- Docker Desktop 4.50.0: actualizarlo es una instalación y detiene servicios de otros proyectos.
- PostgreSQL local 14.21 (fin de soporte 2026-11-12): actualizarlo exige migrar datos.
- Versiones de `actions/checkout` y `actions/setup-node` en `ci.yml`: no se pueden verificar sin presupuesto de Actions.
- Migración Docker→servidor: tarjeta aparcada por decreto (2026-10-27).

## Enlaces

- Diagnóstico: secciones «Diagnóstico» de las tarjetas, medido el 2026-12-20. Fin de soporte de Node y PostgreSQL según endoflife.date; versiones de las acciones según la API de GitHub.
- Gate estructural de planes E1–E5 de skevi: disparado por este plan; sigue aplazado con la causa de ADR-0001 y ADR-0002.
