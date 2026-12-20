# Tarjeta: infra-versions — PostgreSQL 18 en `compose` y CI, puerto configurable (T2)

**Fecha:** 2026-12-20 · **Clase:** Architectural (incumple Bounded: cambia una dependencia, `postgres:16` → `postgres:18`)
**Estado:** APROBADA (Operador, por conducto del supervisor, 2026-12-20 05:06), EJECUTADA y VERIFICADA. Ronda 1 (05:50): BLOQ por el montaje del volumen, alcance enmendado. Ronda 2 (05:58): D4 de punta a punta. Ronda 3 (06:21): arreglo del comentario del puerto. Adversarial r1 (06:13): **`fix-and-retry`** — 1 MED, 2 LOW. Adversarial r2 (06:26): **`proceed`** (`escrubery-rev-deepseek-infra`, DeepSeek) — 1 LOW de redacción, corregido en la tarjeta.
**Plan:** `plan-refresco-infra-2026-12-20.md` (cubre D4 y D1).

## Diagnóstico (medido por el orquestador, 2026-12-20)

- `docker-compose.yml`: `postgres:16` y `5432:5432`. El PostgreSQL local de Homebrew escucha en 5432. No existe el volumen `escrubery_pgdata`: el compose no se ha usado aquí. **Errata del orquestador (06:14, medida por el revisor):** aquí decía que `docker compose up` «no puede arrancar» en esta máquina. Es falso con Docker 28.5.1: arranca y publica en `0.0.0.0:5432`, pero como el servidor local está en `127.0.0.1` y `[::1]`, una conexión a `localhost:5432` o `127.0.0.1:5432` sigue llegando al PostgreSQL local y no al contenedor. Por eso el puerto por defecto es 5433.
- `.github/workflows/ci.yml`: servicio `postgres:16`. El flujo sólo corre por `workflow_dispatch` (sin presupuesto de Actions).
- PostgreSQL 18: publicado 2025-09-25, soporte hasta 2030-11-14. Se propone 18 y no 19 (publicado 2026-11-19) por madurez; decide el Mediador.

**Enmienda del orquestador (05:58), tras el bloqueo de la ronda 1:** el punto de entrada de `postgres:18` no arranca con el volumen montado en `/var/lib/postgresql/data`: las imágenes 18+ guardan los datos en subdirectorios por versión mayor y rechazan ese montaje (medido por el ejecutor: `docker compose up` sale 1 en dos corridas). El alcance no preveía esa línea; se añade al punto 1. Es reversible y no la consume nadie: el compose no se usa en esta máquina y no existe el volumen `escrubery_pgdata`. Quien tuviera datos de la versión 16 en un volumen viejo necesitaría `pg_upgrade`; se declara en el dossier.

## Alcance

1. `docker-compose.yml`: `image: postgres:18`; puerto `"${POSTGRES_PORT:-5433}:5432"`; comentario que explique el 5433; y el volumen `escrubery_pgdata` montado en `/var/lib/postgresql` en vez de `/var/lib/postgresql/data`, con un comentario que diga por qué (imágenes 18+).
2. `backend/.env.example`: la línea comentada de la URL para Docker, con el puerto 5433.
3. `.github/workflows/ci.yml`: `image: postgres:18` y el comentario «sin verificar en Actions (sin presupuesto); verificar con `gh workflow run ci` cuando haya presupuesto». No se tocan las versiones de las acciones ni la de Node.

## Contrato

**Presupuesto de contexto:** cabe holgado.
**Entradas:** esta tarjeta; `docker-compose.yml`; `backend/.env.example`; `.github/workflows/ci.yml`; `backend/src/db/migrate.ts` y `backend/src/db/verificar.ts`.
**Salidas:** 3 archivos con cambios pequeños; reporte.

### Definition of Done (checks ejecutables)
- [ ] `docker compose config` sale 0.
- [ ] D4, en un proyecto de compose con nombre único `escrubery-verif-<marca de tiempo>` y una contraseña efímera pasada por entorno (nunca escrita a un archivo):
  - [ ] `docker compose -p <proyecto> up -d --wait` deja el servicio `healthy`.
  - [ ] Desde `backend/`, con `DATABASE_URL=postgresql://escrubery:<efímera>@localhost:5433/escrubery` en el entorno, `node --import tsx src/db/migrate.ts` y `node --import tsx src/db/verificar.ts` salen 0. (Errata del orquestador: el enunciado usaba `npm run db:migrate` y `db:verificar`; esos scripts existen, pero cargan `backend/.env` con `--env-file=.env` y fallan en un worktree donde ese archivo no existe.)
  - [ ] `ESCRUBERY_TEST_DATABASE_URL=postgresql://escrubery:<efímera>@localhost:5433/escrubery_test npm test` imprime `Tests: 363 passed, 363 total`. Si el arnés no crea `escrubery_test`, se crea con `docker exec` en ese contenedor.
  - [ ] `docker compose -p <proyecto> down -v` deja sin restos: `docker ps -a | grep escrubery` y `docker volume ls | grep escrubery` no devuelven nada.
- [ ] `grep -n 'postgres:1[0-9]' docker-compose.yml .github/workflows/ci.yml` sólo devuelve `postgres:18`.
- [ ] En `docker-compose.yml`, el volumen `escrubery_pgdata` se monta en `/var/lib/postgresql`.
- [ ] D1: `bash scripts/ci_local.sh` sale 0.
- [ ] El reporte y el diff no contienen la contraseña efímera ni rutas personales.

### Procedencia (§7)
- [ ] No aplica: el ticket no toca datos.

## Límites declarados

- `ci.yml` queda sin verificar en la nube hasta que haya presupuesto de Actions.
- La base local donde corren desarrollo y pruebas sigue en PostgreSQL 14.21; actualizarla es acto del Operador (§Fuera de alcance del plan).

## Resultado (2026-12-20)

- **Archivos:** `docker-compose.yml` (`postgres:18`; puerto `${POSTGRES_PORT:-5433}`; volumen en `/var/lib/postgresql`), `.github/workflows/ci.yml` (`postgres:18`) y `backend/.env.example` (URL comentada con el puerto 5433).
- **D4, por ejecución del revisor sobre el árbol T0+T1+T2:** PostgreSQL 18.7 `healthy`; migración y verificación contra el contenedor; 363/363 contra el contenedor; `down -v` sin restos.
- **D1:** `ci_local.sh` exit 0 con los tres tickets juntos.
- **Para el dossier:**
  1. `ci.yml` queda sin verificar en la nube (sin presupuesto de Actions).
  2. Un volumen con datos de la versión 16 no sirve tal cual: requiere `pg_upgrade`.
  3. `container_name: escrubery-postgres` es fijo y preexistente: dos proyectos de compose a la vez chocarían.
  4. No publicar el contenedor en 5432 si hay un PostgreSQL local en `127.0.0.1` o `[::1]`: las conexiones a `localhost` seguirían llegando al local.

## Git propuesto (aplica el Mediador)

- **Permitido al ejecutor:** crear y borrar sólo el proyecto de compose `escrubery-verif-*`; ejecutar migraciones y pruebas sólo contra ese contenedor. Sin `commit`, `push`, `stash` ni `install`; sin tocar `backend/.env`.
- Rama: `agent/infra` · Commit sugerido: `chore(infra): postgres 18 en compose y CI, puerto configurable`
- **Lote:** folio `ESC-LOTE-20261220-03`. Commit hecho en la rama por el orquestador el 2026-12-20, por ruta explícita, tras `proceed` (autorización de Git del Operador por conducto del supervisor, 05:06). **PROPUESTO** al Mediador: push y merge a `main` por avance rápido. `agent/infra` es la punta lineal de T0 → T1 → T2.
