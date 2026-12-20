# Reporte — infra-versions (T2: PostgreSQL 18 en `compose` y CI, puerto configurable)

> **Estado general:** OK
> **Modelo/Versión:** zai-coding-plan/glm-5.4 · **Agente:** OpenCode (ronda 1: sesión `ses_d6cc0eba2ffehPNUUZayPJq446`; ronda 2: sesión `ses_d6cb07621ffedqSSqBwxw0Z9QW`; ronda 3: sesión `ses_d6ca002c0ffeTX9J85FeaLeSZH`)
> **Plan/Fase:** `plan-refresco-infra-2026-12-20.md` · T2 `tarjeta-infra-versions-2026-12-20.md` (cubre D4 y D1) · **Fecha:** 2026-12-20 — ronda 1 05:50 (BLOQ) · **ronda 2 05:58 (OK, alcance enmendado)** · **ronda 3 06:16 (OK, arreglo tras fix-and-retry)**
> **Hito:** ninguno (tarea; aporta a H-R1 — cierre del plan) · **Duración/tokens:** ronda 1 ~7 min de ejecución; ronda 2 ~5 min; ronda 3 ~5 min (tokens no medidos)

**Resumen (2-3 líneas):** Con el alcance enmendado (volumen montado en `/var/lib/postgresql`), D4 pasa
completo en el proyecto `escrubery-verif-20261220-055751`: `up -d --wait` deja `postgres:18` en `healthy`,
migración y verificación salen 0, `npm test` imprime `Tests: 363 passed, 363 total` y `down -v` no deja
restos. Los checks sin contenedor salen en verde sobre el árbol de la ronda 2, D1 incluido. **DoD 9/9 en
verde.** La ronda 3 aplica el arreglo que prescribe el dictamen adversarial (`fix-and-retry`, hallazgo MED):
sólo el comentario del puerto de `docker-compose.yml`, sin cambio funcional, así que D4 no se repite.
**Arreglo aplicado y verificado con `docker compose config`; resta el reintento de la revisión y el commit
del orquestador.** Evidencia de D4 y D1 en «Ronda 2 (alcance enmendado)»; del arreglo, en la última
sección, «Ronda 3 (arreglo tras fix-and-retry)». El relato de la ronda 1 se conserva abajo como antecedente.

> **Resumen de la ronda 1 (antecedente, 05:50, BLOQ):** Las tres ediciones del alcance están aplicadas
> tal como está escrito, y los checks que no dependen del contenedor salen en verde (`docker compose
> config`, `grep`, D1). El check central de D4 **no se puede cumplir dentro del alcance**: la imagen
> `postgres:18` se niega a arrancar mientras el volumen siga montado en `/var/lib/postgresql/data` (guard
> propio de las imágenes 18+), y esa línea de `docker-compose.yml` no está en el alcance de la tarjeta. No
> amplié el alcance (regla 7); abajo va el cambio de una línea propuesto para decreto. **No commitear el
> estado actual como cierre de T2.**

**Lógica y subagentes:** supuesto clave: con alcance y DoD en conflicto manda la regla 7 del mandato
(detenerse y reportar bloqueo), no la iniciativa de arreglar. Subagentes: **no** (prohibidos por el
mandato) — *por qué*: tarea acotada de tres archivos; además el mandato reserva la revisión
independiente al cierre de cada tarjeta.
**Ronda 2:** supuesto clave: la «Enmienda del orquestador» de la tarjeta es la autoridad que añade la
línea del volumen al punto 1 del alcance, así que aplicarla ya no es ampliar el alcance. Subagentes:
**no** (prohibidos por el mandato; además el ciclo de D4 es un bloque de shell único por diseño, para que
la contraseña efímera nazca y muera en el mismo proceso).

**Supuestos y notas de transparencia:**

*Ronda 1 (antecedente):*

- **Orden D1 → D4.** En el worktree no había `backend/node_modules` y `npm ci` sólo está autorizado
  como paso de `scripts/ci_local.sh`; D4 (`node --import tsx`, `npm test`) necesita esas dependencias.
  D1 se corrió **después** de las tres ediciones, así que valida el estado final del árbol (D4 no
  modifica archivos del repo). `backend/.env` no se creó: migración y verificación se invocan a mano.
- **Contraseña efímera.** Generada con `openssl rand -hex 16` en una variable de shell, pasada por
  entorno en cada orden (`POSTGRES_PASSWORD="$PW" docker compose -p <proyecto> …`). Nunca escrita a
  archivo ni impresa: cada salida pasó por un filtro que la sustituye por `<redactada>`. Cada bloque de
  shell generó la suya y el ciclo `up` → `down -v` completo ocurrió dentro del mismo proceso.
- **Línea base antes de crear nada:** sin contenedores ni volúmenes `escrubery`, 13 volúmenes en total,
  puerto 5433 libre, Docker 28.5.1 / Compose v2.40.3, Node v26.7.0.
- **Diagnóstico del fallo.** El segundo arranque se hizo sólo para capturar el motivo, con las formas
  permitidas sobre el proyecto (`docker compose -p <proyecto> ps -a` y `… logs`).
- **Desviación de forma:** al inicio se ejecutó una consulta de sólo lectura `git branch --show-current`
  (`branch` está prohibido por nombre; no muta nada; no se repitió).
- La primera edición de `docker-compose.yml` fue rechazada una vez por el gate de permisos del harness
  y pasó en el reintento que el propio gate indicaba.

*Ronda 2:*

- **Orden.** Edición del montaje → D4 completo → checks sin contenedor sobre el árbol final. D4 no
  modifica archivos del repo, así que `docker compose config`, el `grep`, el check del montaje y D1
  corrieron sobre el mismo árbol que se propone commitear. `backend/node_modules` ya existía (lo creó D1
  en la ronda 1); `npm ci` sólo corrió dentro de `scripts/ci_local.sh`. `backend/.env` no se creó.
- **Contraseña efímera (ronda 2).** Dos bloques de shell, cada uno con la suya (`openssl rand -hex 16`),
  sólo en variable de shell y en el entorno de cada orden. El ciclo `up` → pruebas → `down -v` ocurrió
  dentro del primer bloque; el segundo sólo la usó para interpolar en `docker compose config`. Toda la
  salida de ambos bloques pasó por un filtro que sustituye la contraseña antes de imprimir (va en el
  propio comando, como `sed "s/$PW/<redactada>/g"`); no se escribió a archivo ni se imprimió.
- **`escrubery_test` la creó el arnés.** El helper de pruebas la crea y migra de forma idempotente
  (`backend/src/evidentia/fixtures/test_db.ts`, `asegurarBdCreada`), así que la cláusula condicional del
  DoD no hizo falta: no se creó a mano. Se comprobó que existe con una consulta de sólo lectura.
- **Lecturas extra dentro del contenedor (fuera del DoD, sólo lectura):** `select version()` y un `ls`
  del directorio de datos, ambas con `docker exec` sobre el contenedor del proyecto (autorizado por la
  regla 3). Sirven para respaldar el comentario nuevo del compose; resultado en la última sección.
- **Desviaciones de forma (menores):**
  - La edición del compose fue rechazada una vez por el gate de permisos del harness y pasó en el
    reintento que el propio gate indicaba (igual que en la ronda 1).
  - Un filtro mío dentro del bloque de D4 (`grep -cE '^PASS '`) contó 0 suites porque el formato de
    salida de jest no casa con ese patrón; es un defecto de mi filtro, no de las pruebas. La evidencia
    válida es el resumen de jest y el código de salida (`Tests: 363 passed, 363 total`, `exit=0`).
  - El bloque de D4 no incluyó un `grep -F "$PW"` literal contra los archivos (en la ronda 1 existía y
    tampoco llegó a ejecutarse). La comprobación equivalente sobre lo entregado es el barrido de
    cadenas hexadecimales de 32 caracteres: 0 en el diff y 0 en este reporte.
  - Las horas de la ronda 2 son del reloj de la máquina (`date`): el proyecto de compose queda marcado
    `…-055751`, un minuto antes de la hora que la tarjeta asigna a la enmienda (05:58).

**Contrato (DoD) + verificación** (la marca es el resultado de la **ronda 2**; entre paréntesis, el
antecedente de la ronda 1):
- [x] `docker compose config` sale 0 — **R2:** `exit=0`; resuelto: `image: postgres:18`,
  `published: "5433"` → `target: 5432`, `source: escrubery_pgdata` → `target: /var/lib/postgresql`. Con
  `POSTGRES_PORT=5544` → `published: "5544"` (puerto configurable; sólo configuración, no se levantó
  nada). Sin `POSTGRES_PASSWORD` → `exit=1` (el `:?` sigue protegiendo). (R1: igual, sin el montaje.)
- [x] D4, en el proyecto `escrubery-verif-<marca de tiempo>` con contraseña efímera por entorno —
  **R2:** proyecto `escrubery-verif-20261220-055751`, una sola corrida.
  - [x] `docker compose -p <proyecto> up -d --wait` deja el servicio `healthy` — **R2:** `up exit=0`,
    `Container escrubery-postgres Healthy`; `ps` → `Up 5 seconds (healthy)`, `0.0.0.0:5433->5432/tcp`.
    (R1: **FALLA**, dos corridas con `up exit=1` por el guard del montaje; log abajo, como antecedente.)
  - [x] `DATABASE_URL=<url del contenedor> node --import tsx src/db/migrate.ts` y `…/verificar.ts` salen
    0 — **R2:** `migrate exit=0` (18 migraciones aplicadas, de `001_nucleo_fase0.sql` a
    `018_benchmark_observaciones.sql`); `verificar exit=0` →
    `modelos=0 cli_productos=0 cli_comandos=0 consultas_log=0` / `OK`. (R1: no ejecutado.)
  - [x] `ESCRUBERY_TEST_DATABASE_URL=<url del contenedor>/escrubery_test npm test` imprime
    `Tests: 363 passed, 363 total` — **R2:** `npm test exit=0`, `Test Suites: 23 passed, 23 total`,
    `Tests:       363 passed, 363 total`, `Snapshots:   0 total`. (R1: no ejecutado.)
  - [x] `docker compose -p <proyecto> down -v` deja sin restos — **R2:** `down exit=0`;
    `docker ps -a | grep escrubery` → vacío; `docker volume ls | grep escrubery` → vacío; total de
    volúmenes 13 = línea base. (R1: igual, tras el `up` fallido.)

  Log del guard en la ronda 1 (antecedente, recortado, verbatim; con el montaje enmendado ya no
  aparece — el contenedor arrancó a la primera):
  ```
    Error: in 18+, these Docker images are configured to store database data in a
           format which is compatible with "pg_ctlcluster" (specifically, using
           major-version-specific directory names).  This better reflects how
           PostgreSQL itself works, and how upgrades are to be performed.

           Counter to that, there appears to be PostgreSQL data in:
             /var/lib/postgresql/data (unused mount/volume)

           This is usually the result of upgrading the Docker image without
           upgrading the underlying database using "pg_upgrade" (which requires both
           versions).

           The suggested container configuration for 18+ is to place a single mount
           at /var/lib/postgresql which will then place PostgreSQL data in a
           subdirectory, allowing usage of "pg_upgrade --link" without mount point
           boundary issues.
  ```
  Corridas de la ronda 1: `escrubery-verif-20261220-054621` y `escrubery-verif-20261220-054748`
  (`up exit=1`; `docker compose -p <proyecto> ps -a` → `exited 1`).
- [x] `grep -n 'postgres:1[0-9]' docker-compose.yml .github/workflows/ci.yml` sólo devuelve `postgres:18` —
  **R2:** `docker-compose.yml:7`, `.github/workflows/ci.yml:23`. (R1: igual.)
- [x] En `docker-compose.yml`, el volumen `escrubery_pgdata` se monta en `/var/lib/postgresql` —
  **R2 (check añadido por la enmienda):** la línea de montaje
  `grep -nE '^\s*-\s*escrubery_pgdata:/var/lib/postgresql\s*$' docker-compose.yml` → una sola
  coincidencia, `docker-compose.yml:23`; `docker compose config` resuelve `target: /var/lib/postgresql`.
  La ruta vieja `/var/lib/postgresql/data` sólo aparece en el comentario explicativo (línea 19), nunca
  como montaje.
- [x] D1: `bash scripts/ci_local.sh` sale 0 — **R2:** `exit=0`, `CI LOCAL: VERDE (20 s)`;
  `Tests:       363 passed, 363 total` (`Test Suites: 23 passed, 23 total`) sobre `escrubery_test_infra`
  (socket local, sin anular la variable del entorno); lint `0 errors, 8 warnings` (mismo conteo que en la
  ronda 1); `check_sizes: OK`; `divergencia-opencode: OK`. (R1: `exit=0`, `CI LOCAL: VERDE (19 s)`.)
- [x] El reporte y el diff no contienen la contraseña efímera ni rutas personales — **R2:** cadenas
  hexadecimales de 32 caracteres → 0 en el diff y 0 en este reporte; prefijo del directorio personal →
  0 y 0; la contraseña no se imprimió ni se escribió a archivo (salidas filtradas). (R1: igual; su
  bloque `grep -F "$PW"` no llegó a ejecutarse porque el guion cortó en el `up` fallido.)

Estado DoD: **OK** — 9/9 checks en verde en la ronda 2 (el del montaje es nuevo desde la enmienda).
Antecedente ronda 1: BLOQ, 5/8 (1 fallido por causa entonces fuera de alcance; 2 no ejecutables).

**Verificación adicional (fuera del DoD):**

*Ronda 1 (antecedente):*

- **Causa raíz.** El guard de la imagen 18+ salta por el *montaje* en `/var/lib/postgresql/data`: saltó
  con un volumen con nombre recién creado y vacío. Según el propio mensaje, las imágenes 18+ guardan los
  datos en directorios por versión mayor (no lo medí dentro del contenedor: no llegó a arrancar).
- **Cambio propuesto (no aplicado, no verificado por mí), una línea en `docker-compose.yml`:**
  ```yaml
      volumes:
        - escrubery_pgdata:/var/lib/postgresql   # antes: /var/lib/postgresql/data
  ```
  Es la configuración que el propio mensaje de la imagen recomienda. Otras variantes no se evaluaron.
  En esta máquina no existe el volumen `escrubery_pgdata` (diagnóstico de la tarjeta y línea base), así
  que no hay datos que migrar aquí; quien tuviera datos de la versión 16 en un volumen necesitaría
  `pg_upgrade` (el mensaje de la imagen enlaza la discusión).
  → *Ronda 2: la enmienda del orquestador autorizó este cambio; está aplicado y verificado (D4 en verde).*
- La imagen `postgres:18` se descargó (695 MB) y queda en la caché local de imágenes: `docker rmi` no
  está autorizado y el DoD sólo exige limpiar contenedores y volúmenes.
- `backend/node_modules/` y `backend/dist/` los crearon `npm ci` y `npm run build` dentro de
  `scripts/ci_local.sh`; ambos están ignorados por git (`git status` limpio salvo el diff esperado).

*Ronda 2:*

- **Layout de datos medido dentro del contenedor.** `docker exec escrubery-postgres ls /var/lib/postgresql
  /var/lib/postgresql/18` → `/var/lib/postgresql: 18` y `/var/lib/postgresql/18: docker`. El volumen
  montado en `/var/lib/postgresql` aloja los datos en el subdirectorio por versión mayor (`18/docker`),
  que es justo lo que afirma el comentario nuevo del compose; queda medido lo que en la ronda 1 sólo
  afirmaba el mensaje de la imagen.
- **Versión real del servidor.** `select version()` → `PostgreSQL 18.7 (Debian 18.7-1.pgdg13+5) on
  aarch64-unknown-linux-gnu`. La etiqueta `postgres:18` es flotante dentro de la serie: el número menor
  puede cambiar en cada `pull`.
- **Puerto publicado.** `0.0.0.0:5433->5432/tcp` (y `[::]:5433`): el 5432 del host no se toca y el
  PostgreSQL local sigue intacto.
- **Sin descarga y sin restos.** El `up` no muestra líneas de `Pull` (la imagen ya estaba en caché) y,
  tras `down -v`, la línea base es idéntica a la de la ronda 1: 13 volúmenes en total, ninguno
  `escrubery`.

**Adversarial (si hito):** NA — no es hito. La revisión independiente por tarjeta que reserva el plan ya
ocurrió (dictamen `adversarial-infra-intento-1-2026-12-20.md`): `fix-and-retry`, con 1 hallazgo MED y 2 LOW;
el arreglo del MED se aplicó en la ronda 3 (última sección) y el reintento queda pendiente.

**Tabla de estado:**

| Aspecto | Estado | Detalle |
|---|---|---|
| Secretos (§7) | OK | contraseña efímera sólo en variable de shell y entorno, salidas filtradas (rondas 1 y 2); diff y reporte sin ella ni rutas personales; `backend/.env` del checkout raíz ni leído ni impreso |
| Procedencia (§7) | OK | no aplica: el ticket no toca datos; `datos/` intacto |
| Contrato DoD | OK | 9/9 checks en la ronda 2 (ronda 1: BLOQ, 5/8); D4 completo con el montaje enmendado |
| Adversarial | NA | no es hito. Revisión independiente por tarjeta: dictamen intento 1 = `fix-and-retry` (1 MED, 2 LOW); arreglo del MED aplicado en la ronda 3; reintento pendiente |
| Git commit | PARCIAL (espera-admin) | sin commit ni `add` (prohibido al ejecutor); commitea el orquestador con el mensaje sugerido en la tarjeta |
| Tamaño §3 | OK | `check_sizes: OK` (dentro de `ci_local.sh` y repetido tras escribir este reporte) |
| Archivos cambiados | 3 + reporte | `docker-compose.yml`, `backend/.env.example`, `.github/workflows/ci.yml` (22 inserciones, 6 borrados tras la ronda 3; 17/6 al cierre de la ronda 2) + este reporte |
| Continuidad | OK | este reporte hace de checkpoint; `bitacora_ciclos.md` sin tocar porque el ticket no cierra |

**Próximos pasos:**

1. El orquestador commitea los tres archivos y este reporte (commit sugerido en la tarjeta:
   `chore(infra): postgres 18 en compose y CI, puerto configurable`) y propone el dossier del lote
   `ESC-LOTE-20261220-03`.
2. En el dossier va la advertencia de la enmienda: un volumen viejo con datos de la versión 16 no sirve
   tal cual con `postgres:18` (hace falta `pg_upgrade`). En esta máquina no existe tal volumen. Además, el
   dossier no debe repetir «no puede arrancar» como hecho medido (dictamen, hallazgo 1; ver ronda 3).
3. `ci.yml` sigue sin verificar en la nube hasta que haya presupuesto de Actions (`gh workflow run ci`).

*Antecedente (ronda 1):* se pedía al Mediador decretar la línea del volumen y relanzar T2; ambas cosas
ocurrieron (enmienda del orquestador y esta ronda).

**Plan:** refresco de infraestructura Docker, tarea T2. **Próximo hito:** H-R1 — cierre del plan (merge
de las tres ramas). **Bloqueos:** ninguno en la ronda 2.

**Decisión/acción solicitada al Mediador:** ninguna para cerrar T2 por parte del ejecutor; resta el commit
del orquestador y la aceptación del dossier cuando se proponga.

---

## Ronda 2 (alcance enmendado)

**Sesión:** `ses_d6cb07621ffedqSSqBwxw0Z9QW` · **Hora:** 2026-12-20 05:57–05:58 (reloj de la máquina) ·
**Base de partida:** el árbol sin commit de la ronda 1 (tres archivos) y esta tarjeta enmendada.

**Cambio aplicado.** Sólo `docker-compose.yml` (punto 1 enmendado): el volumen `escrubery_pgdata` pasa de
`/var/lib/postgresql/data` a `/var/lib/postgresql`, con el comentario que explica por qué. Zona del diff
(`git diff`, verbatim):
```diff
-      - escrubery_pgdata:/var/lib/postgresql/data
+      # Montado en /var/lib/postgresql y no en /var/lib/postgresql/data: las
+      # imágenes 18+ guardan los datos en subdirectorios por versión mayor y
+      # rechazan arrancar con el montaje viejo. Un volumen con datos de la
+      # versión 16 no sirve tal cual: requiere pg_upgrade.
+      - escrubery_pgdata:/var/lib/postgresql
```
`backend/.env.example` y `.github/workflows/ci.yml` no se tocaron en esta ronda. Total del diff: 3
archivos, 17 inserciones, 6 borrados.

**D4, en un solo bloque de shell.** Proyecto `escrubery-verif-20261220-055751`; contraseña efímera en una
variable (`openssl rand -hex 16`), pasada por entorno en cada orden; toda la salida del bloque pasa por
`sed "s/$PW/<redactada>/g"` antes de imprimirse (no aparece ninguna `<redactada>` porque ninguna salida
la contenía). Verbatim, con un recorte señalado abajo:
```
--- up -d --wait
 Network escrubery-verif-20261220-055751_default  Creating
 Network escrubery-verif-20261220-055751_default  Created
 Volume escrubery-verif-20261220-055751_escrubery_pgdata  Creating
 Volume escrubery-verif-20261220-055751_escrubery_pgdata  Created
 Container escrubery-postgres  Creating
 Container escrubery-postgres  Created
 Container escrubery-postgres  Starting
 Container escrubery-postgres  Started
 Container escrubery-postgres  Waiting
 Container escrubery-postgres  Healthy
up exit=0
NAME                 IMAGE         COMMAND                  SERVICE    CREATED         STATUS                   PORTS
escrubery-postgres   postgres:18   "docker-entrypoint.s…"   postgres   6 seconds ago   Up 5 seconds (healthy)   0.0.0.0:5433->5432/tcp, [::]:5433->5432/tcp
ps exit=0
PostgreSQL 18.7 (Debian 18.7-1.pgdg13+5) on aarch64-unknown-linux-gnu, compiled by gcc (Debian 14.2.0-19) 14.2.0, 64-bit
version exit=0
--- layout de datos en el contenedor
/var/lib/postgresql:
18

/var/lib/postgresql/18:
docker
ls exit=0
--- migrate
aplicada: 001_nucleo_fase0.sql
aplicada: 018_benchmark_observaciones.sql
migrate exit=0
--- verificar
modelos=0 cli_productos=0 cli_comandos=0 consultas_log=0
OK
verificar exit=0
--- npm test
npm test exit=0
Test Suites: 23 passed, 23 total
Tests:       363 passed, 363 total
Snapshots:   0 total
Time:        4.775 s, estimated 5 s
suites PASS=0 FAIL=0
--- bases en el contenedor
escrubery
escrubery_test
psql exit=0
volumen: [escrubery-verif-20261220-055751_escrubery_pgdata]
--- down -v
 Container escrubery-postgres  Stopping
 Container escrubery-postgres  Stopped
 Container escrubery-postgres  Removing
 Container escrubery-postgres  Removed
 Volume escrubery-verif-20261220-055751_escrubery_pgdata  Removing
 Network escrubery-verif-20261220-055751_default  Removing
 Volume escrubery-verif-20261220-055751_escrubery_pgdata  Removed
 Network escrubery-verif-20261220-055751_default  Removed
down exit=0
--- limpieza
ps -a: []
volume ls: []
volumenes totales: 13
```
Recorte: en `--- migrate` se omiten 16 líneas `aplicada:` intermedias (de `002_…` a `017_…`; la salida
completa lista las 18 en orden). La línea `suites PASS=0 FAIL=0` es el filtro propio que no casa con el
formato de jest (ver «Desviaciones de forma»); no es evidencia de nada. Las URL con contraseña no se
reproducen aquí por diseño.

**Checks sin contenedor, sobre el árbol final** (segundo bloque de shell, misma forma; verbatim):
```
--- docker compose config
config exit=0
4:    container_name: escrubery-postgres
16:    image: postgres:18
21:        target: 5432
22:        published: "5433"
26:        source: escrubery_pgdata
27:        target: /var/lib/postgresql
con POSTGRES_PORT=5544: [        published: "5544"]
config sin password exit=1 :: error while interpolating services.postgres.environment.POSTGRES_PASSWORD: required variable POSTGRES_PASSWORD is missing a value: falta POSTGRES_PASSWORD (ver .env)
--- grep postgres:1[0-9]
docker-compose.yml:7:    image: postgres:18
.github/workflows/ci.yml:23:        image: postgres:18
grep exit=0
--- montaje del volumen (linea de montaje, sin comentarios)
23:      - escrubery_pgdata:/var/lib/postgresql
grep montaje exit=0
otras apariciones del montaje viejo (se espera solo el comentario): 
19:      # Montado en /var/lib/postgresql y no en /var/lib/postgresql/data: las
--- ci_local
ci_local exit=0
=== 1/6 dependencias (npm ci) ===
=== 2/6 build ===
=== 3/6 lint (sin --fix) ===
✖ 8 problems (0 errors, 8 warnings)
=== 4/6 tests (PostgreSQL activo; specs de BD incluidas) ===
Test Suites: 23 passed, 23 total
Tests:       363 passed, 363 total
=== 5/6 gate de tamaños (politica-agentes §3) ===
check_sizes: OK — todos los archivos dentro del límite duro.
=== 6/6 consistencia ficha↔captura sandbox (issue #3) ===
divergencia-opencode: ficha=opencode.json captura=2026-12-19T15:01:32.563Z.txt version=1.19.6
divergencia-opencode: OK
CI LOCAL: VERDE (20 s)
```
D1 corrió con la base de pruebas ya definida en el entorno (`escrubery_test_infra`, socket local), sin
anular la variable.

**Autocomprobación sobre lo entregado** (tras escribir este reporte y repetida tras añadirla):

- Cadenas hexadecimales de 32 caracteres (formato de la contraseña efímera): 0 en el reporte, 0 en
  `git diff`.
- Prefijo del directorio personal: 0 en el reporte, 0 en `git diff`.
- `python3 scripts/check_sizes.py` → `check_sizes: OK — todos los archivos dentro del límite duro.`
  (el reporte queda muy por debajo de las 1500 líneas de `docs/`).
- Git: 3 archivos modificados (17 inserciones, 6 borrados) + este reporte y la tarjeta sin seguimiento;
  sin `commit`, `add` ni `stash` por parte del ejecutor. `.opencode/opencode.json` ya estaba sin
  seguimiento al empezar la ronda y no es de este ticket (no se tocó).
- Docker al cierre: `docker ps -a | grep escrubery` y `docker volume ls | grep escrubery` vacíos; 13
  volúmenes en total (= línea base). `backend/.env` no existe en el worktree.

---

## Ronda 3 (arreglo tras fix-and-retry)

**Sesión:** `ses_d6ca002c0ffeTX9J85FeaLeSZH` · **Hora:** 2026-12-20 06:16–06:21 (reloj de la máquina) ·
**Base de partida:** el árbol sin commit de la ronda 2 (tres archivos) y el dictamen
`adversarial-infra-intento-1-2026-12-20.md` (decisión `fix-and-retry`: 1 MED, 2 LOW).

**Arreglo aplicado (1 en total): hallazgo 1 [MED], el comentario del puerto de `docker-compose.yml`.** Sólo
ese comentario; ninguna línea funcional cambia (`"${POSTGRES_PORT:-5433}:5432"` sigue igual). Cambios, tal
como los prescribe el dictamen:

- Fuera el ejemplo `POSTGRES_PORT=5432 docker compose up -d`; entra `POSTGRES_PORT=5434 docker compose up -d`
  (puerto libre distinto del local).
- Fuera «chocaría»: el comentario ya no dice que el puerto publicado choce con el PostgreSQL local.
- Razón real del 5433, tal como la midió el revisor: si el servidor local escucha en `127.0.0.1` y `[::1]`,
  el contenedor puede publicar en 5432 sin error, pero una conexión a `localhost:5432` o `127.0.0.1:5432`
  sigue llegando al servidor local y no al contenedor; una `DATABASE_URL` con ese puerto apuntaría al
  servidor equivocado. Se indica usar siempre un puerto libre que no use el servidor local y ajustar el
  puerto de `DATABASE_URL`.

Comentario final, verbatim (`docker-compose.yml:14-21`):
```yaml
      # 5433 en el host por defecto porque el PostgreSQL local (p. ej. Homebrew)
      # suele escuchar en 5432. Si ese servidor escucha en 127.0.0.1 y [::1], el
      # contenedor puede publicar en 5432 sin error, pero una conexión a
      # localhost:5432 o 127.0.0.1:5432 sigue llegando al servidor local y no al
      # contenedor: una DATABASE_URL con ese puerto apuntaría al servidor
      # equivocado. Se cambia con POSTGRES_PORT, siempre a un puerto libre que
      # no use el servidor local, y se ajusta el puerto de DATABASE_URL en
      # consecuencia (p. ej. POSTGRES_PORT=5434 docker compose up -d).
```

**`backend/.env.example`: sin cambios.** Su comentario dice que el compose «publica en 5433 por defecto,
configurable con POSTGRES_PORT» y la URL de ejemplo usa 5433. Las dos afirmaciones siguen siendo ciertas y
coherentes con el comentario nuevo (no dan el 5432 como ejemplo ni dicen que choque), así que no había nada
que ajustar.

**Verificación** (sólo lectura y `docker compose config`; ningún contenedor levantado; contraseña dummy
`verificacion`, valor cualquiera y no secreto). Comandos tal como se ejecutaron, con el valor dummy
sustituido por `<dummy>`; salida verbatim:
```
$ POSTGRES_PASSWORD=<dummy> docker compose -p escrubery-check config > /dev/null 2>&1
$ echo "config exit=$?"
config exit=0
$ POSTGRES_PASSWORD=<dummy> docker compose -p escrubery-check config | grep -nA4 'ports:'
19:    ports:
20-      - mode: ingress
21-        target: 5432
22-        published: "5433"
23-        protocol: tcp
$ POSTGRES_PASSWORD=<dummy> POSTGRES_PORT=5434 docker compose -p escrubery-check config > /dev/null 2>&1
$ echo "config exit=$?"
config exit=0
$ POSTGRES_PASSWORD=<dummy> POSTGRES_PORT=5434 docker compose -p escrubery-check config | grep -nA4 'ports:'
19:    ports:
20-      - mode: ingress
21-        target: 5432
22-        published: "5434"
23-        protocol: tcp
$ grep -nE 'choc|POSTGRES_PORT=5432 ' docker-compose.yml backend/.env.example
$ echo "grep exit=$? (1 = sin coincidencias)"
grep exit=1 (1 = sin coincidencias)
$ lsof -nP -iTCP:5432 -sTCP:LISTEN -Fpcn
p1132
cpostgres
f7
n[::1]:5432
f8
n127.0.0.1:5432
$ lsof -nP -iTCP:5433 -sTCP:LISTEN -Fpcn
$ echo "lsof 5433 exit=$?"
lsof 5433 exit=1
$ lsof -nP -iTCP:5434 -sTCP:LISTEN -Fpcn
$ echo "lsof 5434 exit=$?"
lsof 5434 exit=1
```
La lectura de `lsof` (no la exige el mandato; sólo lectura) respalda la premisa del comentario (el servidor
local escucha en `127.0.0.1` y `[::1]`) y el puerto del ejemplo (5434 libre en esta máquina). La salida con
`POSTGRES_PORT=5434` es sólo configuración: no se levantó nada en 5434.

**Lo que no se repitió, y por qué.** D4 no: el dictamen dice que no cambia (arreglo de comentario, sin
efecto funcional). D1 tampoco: el mandato de esta ronda limita la verificación a `config` y la relectura del
hunk, y `docker-compose.yml` no es entrada de `scripts/ci_local.sh` ni de las pruebas (comprobado con
`grep`); sí se repitió el gate de tamaños (abajo). La evidencia de D4 y D1 sigue siendo la de la ronda 2.

**Relectura del hunk** (`git diff -- docker-compose.yml backend/.env.example`): el hunk del compose muestra
el comentario nuevo (8 líneas `+`) inmediatamente antes de `+      - "${POSTGRES_PORT:-5433}:5432"`, y el
resto igual que en la ronda 2 (imagen 18, montaje en `/var/lib/postgresql` y su comentario). El hunk de
`backend/.env.example` es el de la ronda 2, sin cambios. `git diff --stat`: 3 archivos, **22 inserciones,
6 borrados** (17/6 al cierre de la ronda 2: el comentario del puerto pasa de 3 a 8 líneas).

**Hallazgos LOW del dictamen (2 y 3): no tocados.** El 2 (scripts `db:migrate` / `db:verificar` con
`--env-file=.env`) y el 3 (`container_name` fijo) no forman parte del arreglo prescrito para el MED ni del
mandato de esta ronda; quedan anotados para el dossier, como propone el propio dictamen.

**Coherencia del informe** (ediciones fuera de esta sección; sólo estado, sin tocar el relato de las rondas
1 y 2): encabezado (sesión, fecha y duración de la ronda 3) y resumen; el apartado «Adversarial (si hito)»;
en la tabla de estado, las filas «Adversarial» y «Archivos cambiados»; y el punto 2 de «Próximos pasos».

**Autocomprobación sobre lo entregado (ronda 3):**

- Cadenas hexadecimales de 32 caracteres (formato de la contraseña efímera): 0 en el reporte, 0 en
  `git diff`. Prefijo del directorio personal: 0 y 0. En esta ronda no hubo contraseña efímera (sólo el
  valor dummy de `config`).
- `python3 scripts/check_sizes.py` → `check_sizes: OK — todos los archivos dentro del límite duro.`
- Git: 3 archivos modificados (22 inserciones, 6 borrados) + este reporte, la tarjeta y el dictamen sin
  seguimiento; sin `commit`, `add`, `stash` ni otras mutaciones por parte del ejecutor.
  `.opencode/opencode.json` sigue sin seguimiento y no se tocó.
- Docker al cierre: `docker ps -a` y `docker volume ls` sin nada `escrubery`; 13 volúmenes en total (=
  línea base). `backend/.env` no existe en el worktree; no se leyó ni pegó ningún secreto.

**Bloqueos:** ninguno. **Próximo paso:** el reintento de la revisión lo corre el orquestador; después, el
commit y el dossier `ESC-LOTE-20261220-03` (ver «Próximos pasos» arriba).
