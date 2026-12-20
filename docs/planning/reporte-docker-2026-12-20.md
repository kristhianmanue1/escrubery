# Reporte — T1 docker-refresh (tarjeta `tarjeta-docker-refresh-2026-12-20.md`)

> **Estado general:** PARCIAL (espera-admin)
> **Modelo/Versión:** zai-coding-plan/glm-5.4 · **Agente:** escrubery-eje-glm54-docker
> **Plan/Fase:** plan-refresco-infra · T1 (cubre D2, D3, D5 y D1) · **Fecha:** 2026-12-20 05:39 CST
> **Hito:** H-R1 — cierre del plan (reporte de tarea, no de hito) · **Duración/tokens:** 05:19–05:39 CST; sin medición de tokens

**Resumen (2-3 líneas):** Las 8 recetas pasan a Node 24 (`node:24-alpine` ×7, `node:24-slim` +
`ca-certificates` en `cline`) y las 6 imágenes se reconstruyeron desde el worktree con la nueva
biblioteca `scripts/lib/f3_rebuild.sh` (misma función para la vigilancia y para la reconstrucción
manual); las 6 responden `--version` con exit 0, `kimi-code` y `cline` quedaron sanos. La decisión
de reconstrucción (`f3_decidir`, pura) cubre `ausente | receta | ilegible | version` con prueba en
verde y control negativo. **Pendiente de decisión del Mediador:** el check D1 (`ci_local.sh`) sale 1
con el alcance de T1 solo (lint preexistente, ámbito de T0) y sale 0 sólo gracias a 5 archivos de
`backend/` que **otro actor** escribió en este worktree a las 05:30:36 (§Incidente).

**Lógica y subagentes:** supuesto clave: el Mediador valida el DoD sobre el estado *real* del
worktree, por eso se reportan las dos corridas de `ci_local.sh` en lugar de una. Subagentes: **no**
— *por qué*: lo prohíbe el mandato y la tarea es acotada a un worktree.

## Contrato (DoD) + verificación

- [x] **D3** `grep -h '^FROM' docker/sandbox/Dockerfile.* | sort -u` → exactamente 2 líneas:
  `FROM node:24-alpine` y `FROM node:24-slim`.
- [x] **D2** `docker run --rm --network none escrubery-sandbox-<cli> --version` → 6/6 rc=0 con
  versión (tabla de abajo); en `cline` la salida completa es `3.0.76` y no contiene `/etc/ssl/certs`
  (`grep -q '/etc/ssl/certs'` → sin coincidencia).
- [x] `docker run --rm --network none --entrypoint node escrubery-sandbox-kimi-code --version` →
  `v24.24.0` (las 6 imágenes imprimen `v24.24.0`).
- [x] **D5** `bash scripts/tests/test_f3_rebuild.sh` → rc=0, 40 OK, `== fin: 0 fallos`. Control
  negativo (ramas `receta` e `ilegible` de `f3_decidir` comentadas a mano) → rc=1,
  `== fin: 9 fallos`; restituido a mano → rc=0 (40 OK). Salidas recortadas en §D5.
- [x] `bash -n scripts/vigilancia_diaria.sh` → rc=0 · `bash -n scripts/lib/f3_rebuild.sh` → rc=0.
- [x] Etiqueta `io.escrubery.receta-sha256` == `shasum -a 256` del Dockerfile → 6/6 (`docker image
  inspect --format '{{index .Config.Labels "io.escrubery.receta-sha256"}}'`).
- [x] `docker images --format '{{.Repository}} {{.ID}}' | grep escrubery-sandbox` → lista 6 y
  ninguno con los 6 IDs anotados antes de construir (§Imágenes).
- [ ] **D1** `bash scripts/ci_local.sh` → **CONDICIONADO**: rc=1 con el alcance de T1 solo
  (corrida A) · rc=0 `CI LOCAL: VERDE (22 s)` con los 5 archivos ajenos presentes (corrida B). Ver §D1.
- [x] `git status --porcelain -- datos` → 0 entradas (nada bajo `datos/`).
- [x] **Procedencia (§7):** no se ejecutó introspección ni ingesta; sobre las imágenes sólo
  `build`, `run --rm --network none … --version`, `image inspect` y `images`.

Estado DoD: PARCIAL — 8/9 ejecutables en verde por el alcance de T1 + procedencia OK; D1 verde sólo
con cambios ajenos.

## Por CLI: base usada y versión que imprime

| CLI | Receta | Base | `VERSION` (build-arg) | `--version` imprime | Node |
|---|---|---|---|---|---|
| claude-code | `Dockerfile.claude-code` | `node:24-alpine` | 2.1.353 | `2.1.353 (Claude Code)` | v24.24.0 |
| codex-cli | `Dockerfile.codex` | `node:24-alpine` | 0.180.0-alpha.8 | `codex-cli 0.180.0-alpha.8` | v24.24.0 |
| opencode | `Dockerfile.opencode` | `node:24-alpine` | 1.19.6 | `1.19.6` | v24.24.0 |
| qwen-code | `Dockerfile.qwen-code` | `node:24-alpine` | 0.30.0 | `0.30.0` | v24.24.0 |
| kimi-code | `Dockerfile.kimi-code` | `node:24-alpine` | 2.7.2 (no consumido) | **`2.10.1`** (ver desviación 1) | v24.24.0 |
| cline | `Dockerfile.cline` | `node:24-slim` + `ca-certificates` | 3.0.76 | `3.0.76` | v24.24.0 |
| grok-build | `Dockerfile.grok-build` | `node:24-alpine` | — | no construido (`inconclusive`) | — |
| grok-cli-community | `Dockerfile.grok-cli-community` | `node:24-alpine` | — | no construido (`inconclusive`) | — |

Ningún CLI necesitó pasar de Alpine a `slim` (todos arrancan en musl). Construcción secuencial
05:28:21–05:34:12 CST con `bash scripts/lib/f3_rebuild.sh construir <cli> <VERSION>`: claude-code
208 s · codex-cli 28 s · opencode 35 s · qwen-code 16 s · kimi-code 9 s · cline 55 s; rc=0 ×6.

Etiquetas (= `shasum -a 256` de cada receta, 6/6 coinciden): claude-code `99d071e2…c7096f1` ·
codex-cli `a01cabac…68342607` · opencode `34484392…662c981` · qwen-code `c56629fc…620fb5c6aed` ·
kimi-code `755c8536…eba705f` · cline `f67ceb8e…0320d6a0`.

## Imágenes: IDs anotados antes y estado después

- **Antes (anotados con `docker images --format '{{.Repository}} {{.ID}}' | grep escrubery-sandbox`):**
  codex-cli `1611efe76621` · claude-code `1f315ca0e0bd` · kimi-code `5f34e03cc856` · cline
  `a8dfe6e64f42` · qwen-code `9c144ad2e140` · opencode `e022bbd2565d`.
- **Después:** cline `6df9aef41efd` · kimi-code `fe4b038a095a` · qwen-code `c69eb7656be0` ·
  opencode `cdf8fa58b262` · codex-cli `3a6224e91cc1` · claude-code `435321e8f335` (6, ninguno viejo).
- **Borrado de los viejos: no hizo falta y no se ejecutó ningún `rmi`.** Tras moverse las etiquetas,
  `docker image inspect <id-viejo>` devuelve «ya no existe» para los 6 y `docker images --filter
  dangling=true` está vacío. El almacén es el *containerd snapshotter* y `docker events` (12 min)
  sólo muestra `create`/`tag` de las imágenes nuevas, sin `delete`: los viejos desaparecen por el
  almacén, no por una acción de esta sesión.

## D5: control negativo

Comentadas a mano las dos ramas nuevas de `f3_decidir` (`receta`, `ilegible`):

```
== 1. f3_decidir: función pura (sin PATH, sin docker), tabla de casos
  FALLO: f3_decidir si "" H 1.0 no -> esperaba 'receta' (1 palabra, sin comandos externos), obtuve 'ninguna'
  FALLO: f3_decidir si x H 1.0 no -> esperaba 'receta' (1 palabra, sin comandos externos), obtuve 'ninguna'
  FALLO: f3_decidir si H H "" no -> esperaba 'ilegible' (1 palabra, sin comandos externos), obtuve 'ninguna'
  FALLO: f3_decidir si H H "" si -> esperaba 'ilegible' (1 palabra, sin comandos externos), obtuve 'version'
== fin: 9 fallos                                   (rc=1; también fallan 5 escenarios del bloque F3: builds=0)
```

Restituido a mano (sin `stash`/`checkout`):

```
== 1. f3_decidir: función pura (sin PATH, sin docker), tabla de casos
  OK: f3_decidir si "" H 1.0 no -> receta
  OK: f3_decidir si x H 1.0 no -> receta
  OK: f3_decidir si H H "" no -> ilegible
  OK: f3_decidir si H H "" si -> ilegible
== fin: 0 fallos                                   (rc=0; 40 OK)
```

La prueba (224 líneas, sin Docker real ni BD) cubre: tabla de `f3_decidir` bajo `env -i` con
`PATH=/nonexistent` (pureza: stderr vacío obligatorio); mapa `codex-cli → Dockerfile.codex`;
`f3_receta_sha` contra vectores SHA-256 conocidos; `f3_etiqueta` vacío si falla o no hay etiqueta;
argv **exacto** de `construir` (`-q --pull --build-arg VERSION=… --label io.escrubery.receta-sha256=… -t …
<contexto> -f …`), que no toca `FALLOS`, y que no llama a docker si falta la receta; ejecución
directa (`VERSION` por defecto `latest`, exit 2 en uso incorrecto); y el **bloque F3 real de
`scripts/vigilancia_diaria.sh`** (texto extraído, corrido con stubs de `consultar_version`,
`version_es_mayor` y `run_node`): 9 escenarios — `ausente`, `receta` ×2, `ilegible` ×2, `version`,
`ninguna` (sin build), y build que falla → `FALLOS=1` sin introspección.

## D1: dos corridas de `scripts/ci_local.sh`

- **Corrida A (05:29:19–05:29:31, base `4348132` + sólo cambios de T1) → rc=1** en
  `=== 3/6 lint (sin --fix) ===`: `✖ 39 problems (31 errors, 8 warnings)` en 7 archivos de
  `backend/` que T1 no toca (`src/benchmarks/{adaptador_lmarena,adaptador_swebench,dominio}.ts`,
  `src/benchmarks/{benchmarks,swebench}.spec.ts`, `src/http/{auth,benchmarks_http}.spec.ts`). Los
  pasos siguientes, corridos por separado, pasan: `npm test` → 23 suites, 363/363; `check_sizes` →
  OK; `verificar_divergencia_opencode.py` → OK. Es deuda preexistente de la base; T1 depende de T0
  según el plan. **No la corregí** (fuera de alcance; regla 9).
- **Corrida B (05:37:50, mismo worktree con los 5 archivos del incidente ya presentes) → rc=0**,
  `CI LOCAL: VERDE (22 s)` (`✖ 8 problems (0 errors, 8 warnings)`). **No acredita el DoD de T1 por
  sí sola**: depende de 5 archivos sin commitear que no son de esta tarea.

## Incidente: cambios ajenos en este worktree

A las **05:30:36** (mismo segundo) 5 archivos de `backend/src/benchmarks/` aparecieron modificados:
`adaptador_lmarena.ts`, `adaptador_swebench.ts`, `benchmarks.spec.ts`, `dominio.ts`,
`swebench.spec.ts` (+90/−40, formato Prettier; `prettier --check` da conformes los 5). A las 05:29
había 0 cambios bajo `backend/`; en ese instante mis únicos procesos eran builds de Docker (mi
`npm test` había terminado a las 05:30:23). **No fueron escritos por esta sesión.** Son idénticos
byte a byte a los mismos archivos de los worktrees `agent-lint` y `agent-infra` (5/5): es el trabajo
de T0 propagado aquí. No los revertí ni los modifiqué. Deben quedar **fuera** del commit de T1
(staging por ruta explícita).

## Supuestos y desviaciones

1. **kimi-code imprime `2.10.1`, no `2.7.2`:** su receta no declara `ARG VERSION` (instala `latest`
   de npm) y el build-arg no se consume. La tarjeta sólo ordena cambio de base; no lo amplié. La
   vigilancia no reconstruirá en bucle (2.7.2 no es mayor que 2.10.1), pero el sandbox va por delante
   de la versión publicada en BD.
2. `f3_decidir` toma `imagen_existe` como `si|no` (misma convención que `publicada_es_mayor`) y trata
   cualquier otro valor como ausente (reconstruye: *fail-closed*).
3. En los cuatro casos la `VERSION` del build es la publicada en BD, o `latest` si está vacía (regla
   de la tarjeta para la reconstrucción manual, aplicada también al caso `ausente`, que antes usaba
   `latest` siempre). Por eso `consultar_version` ahora corre para cada CLI del bloque F3.
4. Límite conocido (documentado en `docs/VIGILANCIA.md`): sin `--no-cache`, un caso `ilegible` con
   receta, base y `VERSION` sin cambios reutiliza la capa cacheada de `npm install`.
5. `scripts/lib/f3_rebuild.sh` es bash (probado con el bash 3.2.57 del sistema, el que usa launchd);
   los dos archivos nuevos llevan bit de ejecución, como `test_docker_remoto.sh`.
6. El gate `ankla-gate` del harness rechazó una primera edición (sello *lazy*) y la admitió al
   reintentar; sin efecto. No se usó AN-KLA.

**Verificación adicional (fuera del DoD):** decisión de `f3_decidir` sobre el estado real con Docker
real y `versionMayor` del backend → `ninguna` para las 6 (el mecanismo converge: la próxima corrida
no reconstruye) · `f3_etiqueta` contra Docker real → vacío para la imagen vieja sin etiqueta y para
una inexistente · `docker events` → sin `delete` en 12 min.

**Adversarial:** NA (no es hito).

## Tabla de estado

| Aspecto | Estado | Detalle |
|---|---|---|
| Secretos (§7) | OK | no se leyó ni imprimió `backend/.env`; diff de T1 sin claves/tokens ni rutas personales |
| Procedencia (§7) | OK | sin introspección ni ingesta manual; `datos/` intacto (0 entradas en `git status`) |
| Contrato DoD | PARCIAL (espera-admin) | 8/9 ejecutables por el alcance de T1 + procedencia; D1 condicionado (§D1) |
| Adversarial | NA | reporte de tarea |
| Git commit | PARCIAL (espera-admin) | sin commit; dossier propuesto abajo |
| Tamaño §3 | OK | `check_sizes`: OK (corrido en A-pasos y en B) |
| Archivos cambiados | 10 + 3 nuevos + este informe | modificados: 8 `docker/sandbox/Dockerfile.*`, `scripts/vigilancia_diaria.sh` (+42/−34, sólo bloque F3), `docs/VIGILANCIA.md`; nuevos: `scripts/lib/f3_rebuild.sh`, `scripts/tests/test_f3_rebuild.sh`, `docs/planning/reporte-docker-2026-12-20.md`. **No de T1:** 5 `backend/src/benchmarks/*.ts` (incidente), `.opencode/opencode.json` y los dos `docs/planning/*refresco*`/tarjeta (untracked preexistentes) |
| Continuidad | NA | sin checkpoint (presupuesto holgado) |

**Próximos pasos:** 1) el orquestador confirma la procedencia de los 5 archivos de `backend/` y los
mantiene fuera del commit de T1; 2) integrar T0 antes de T1 y repetir `bash scripts/ci_local.sh` en
la rama integrada para cerrar D1 sin condiciones; 3) decidir sobre kimi-code: abrir tarjeta para
`ARG VERSION` (el sandbox queda en 2.10.1 con BD en 2.7.2) o aceptarlo; 4) valorar `--no-cache` sólo
para el caso `ilegible` (supuesto 4); 5) la vigilancia de las 09:00 (script viejo, checkout raíz) no
debería reconstruir (ninguna publicada es mayor que la del sandbox) y generará las capturas sobre
las imágenes nuevas, como prevé la tarjeta.

**Plan:** refresco de infraestructura Docker, T1. **Próximo hito:** H-R1 — cierre del plan (merge de
las tres ramas; dispara ronda adversarial). **Bloqueos:** D1 no puede cumplirse con el alcance de T1
solo (lint preexistente, ámbito de T0) y su estado verde depende de archivos ajenos sin confirmar.

**Decisión/acción solicitada al Mediador:** 1) confirmar la procedencia de los 5 archivos de
`backend/`; 2) fijar el orden de integración T0 → T1 y re-verificar D1; 3) pronunciarse sobre la
desviación de kimi-code (2.10.1); 4) si se acepta, aplicar el commit por dossier.

## Git propuesto (aplica el Mediador)

- **Folio:** `ESC-LOTE-20261220-02` — PROPUESTO · **Destino:** `main` vía `agent/docker`, después de
  T0 (`agent/lint`) · **Commit:** `build(sandbox): bases Node 24 y reconstrucción por receta`.
- **Staging por ruta explícita** (sin `git add -A`): los 10 modificados y los 3 nuevos de T1. El
  mensaje debe citar las rutas nuevas `scripts/lib/f3_rebuild.sh`,
  `scripts/tests/test_f3_rebuild.sh` y `docs/planning/reporte-docker-2026-12-20.md` (gate
  `scripts/hooks/commit-msg`). **Excluir:** los 5 `backend/src/benchmarks/*.ts`,
  `.opencode/opencode.json` y, a criterio del orquestador, el plan y la tarjeta untracked.
- **Evidencia:** este reporte · **Riesgos:** supuestos 1 y 4 · **Recomendación:** no cerrar D1 hasta
  el paso 2.

## Ronda 2 (arreglos tras fix-and-retry)

> **Dictamen aplicado:** `adversarial-docker-intento-1-2026-12-20.md` (fix-and-retry) · **Modelo/Agente:**
> zai-coding-plan/glm-5.4 · escrubery-eje-glm54-docker · **Árbol:** rama `agent/docker`, HEAD `2df8362`
> (T0 integrado), cambios de T1 sin commitear encima · **Hora:** ediciones y verificación 06:00–06:04 CST.

**Resumen:** 5 arreglos, todos documentales y de prueba; **nada se reconstruyó**. Archivos tocados:
`docs/VIGILANCIA.md`, `scripts/tests/test_f3_rebuild.sh` y este informe. `scripts/lib/f3_rebuild.sh` sólo
se editó de forma temporal para el control negativo (arreglo 4) y quedó byte a byte igual;
`scripts/vigilancia_diaria.sh` y los 8 `docker/sandbox/Dockerfile.*` no se tocaron.

### 1. [MED] `docs/VIGILANCIA.md`: recetas sin `ARG VERSION`

- **Lista sacada por comando**, no copiada del mandato: `grep -L 'ARG VERSION' docker/sandbox/Dockerfile.*`
  → `Dockerfile.grok-build`, `Dockerfile.grok-cli-community`, `Dockerfile.kimi-code` (tres, no sólo
  kimi-code: corrección del orquestador de las 06:00 aplicada).
- **Forma de instalación**, leída de cada receta: `kimi-code` (`npm install -g @moonshot-ai/kimi-code`) y
  `grok-cli-community` (`npm install -g grok-cli`), ambos sin versión → instalan la última que publique
  npm en el momento del build; `grok-build` (`curl -fsSL https://x.ai/build/install | bash`) → descarga
  lo que publique el proveedor en el momento del build.
- **Texto añadido:** viñeta «Recetas sin `ARG VERSION` (su contenido no queda fijado)» en §Semántica de
  versiones (F3), entre la viñeta de reconstrucción y la de reconstrucción manual. Declara que el
  build-arg `VERSION` no se consume, que el contenido no queda fijado por la receta ni por la etiqueta,
  que la línea `rebuild [<caso>]: … -> @<VERSION>` no describe la versión del binario, que el caso
  `version` reconstruye en cada corrida mientras la fuente no publique la versión de BD, y que fijarlas
  va en otro ticket. Añade un dato verificado en el script: hoy sólo `kimi-code` está entre los CLIs de
  la vigilancia (`DIARIOS` + `F3_SEMANALES`).
- **Evidencia:** `git diff --numstat -- docs/VIGILANCIA.md` → `43 1` (eran `30 1` tras T1: +13 líneas);
  `check_sizes: OK` dentro de `ci_local.sh`.

### 2. [LOW] Cobertura en `scripts/tests/test_f3_rebuild.sh`

- **Dos filas en `CASOS`** (columnas: `esperado imagen_existe etiqueta hash_actual v_sandbox
  publicada_es_mayor`): `receta si x H "" no` (etiqueta distinta y `v_sandbox` vacía → `receta` gana a
  `ilegible`) y `ausente x x H "" si` → `ausente`. **Interpretación declarada:** en el dictamen
  «`imagen_existe=x`» se tomó literal: `imagen_existe` vale `x`, ni `si` ni `no`, con etiqueta distinta,
  sandbox ilegible y publicada mayor a la vez — fija el fail-closed y que `ausente` gana a los otros
  tres casos.
- **Dos escenarios del bloque F3** (sección 7): `receta (etiqueta distinta) sin versión en BD` → build
  `@latest`; `Dockerfile inexistente` (CLI `cli-sin-receta`, sin receta en la raíz falsa) → `FALLOS=1`,
  0 builds, sin introspección. Para el segundo hizo falta parametrizar el CLI del bloque
  (`DIARIOS=("${S_CLI:-cli-prueba}")` en `correr_bloque` y el nombre del CLI en el `grep` de `run_node`
  de `espera_bloque`); sin eso el bloque sólo podía correr `cli-prueba`, que siempre tiene receta.
- **Evidencia (verde, con `bash` = `/bin/bash` 3.2.57, el de launchd):**

```
  OK: f3_decidir si x H "" no -> receta
  OK: f3_decidir x x H "" si -> ausente
  OK: receta (etiqueta distinta) sin versión en BD -> [receta], build @latest, FALLOS=0, introspección=si, compara versión=no
  OK: Dockerfile inexistente -> [receta], build @-, FALLOS=1, introspección=no, compara versión=si
== fin: 0 fallos                                   (rc=0; 44 OK = 40 + 4; bash -n OK en los tres scripts)
```

- **Control negativo del DoD (D5: sin las ramas `receta` e `ilegible`)**, repetido sobre una copia
  temporal de la biblioteca (la real no se toca): rc=1, **12 fallos** (5 de la tabla + 7 del bloque;
  eran 9) → las cuatro piezas nuevas también distinguen la lógica nueva de la anterior.

### 3. [LOW] Guarda en la extracción del bloque F3

- **Qué:** tras el `awk`, la prueba exige que el texto extraído termine en `fi` y tenga exactamente un
  `fi` en columna 0; si no, `FALLO: bloque F3 mal extraído: …` y el bloque **no se evalúa**.
- **Evidencia:** copia temporal de `vigilancia_diaria.sh` con todos los `fi` de columna 0 reindentados
  (`sed 's/^fi$/  fi/'`), misma prueba, symlinks al resto del árbol:

```
  FALLO: bloque F3 mal extraído: debe terminar en 'fi' y tener exactamente un 'fi' en columna 0; obtuve última línea 'exit $RC' y 0 'fi' en columna 0 — no se ejecuta el bloque
== fin: 1 fallos                                  (rc=1; la sección 7 no ejecuta ningún escenario)
```

- **Alcance (seguimiento H4):** la guarda, tal como está prescrita, detiene el bloque reindentado sin
  cierre en columna 0 y el texto que no termina en `fi`. No detiene el caso en que el texto se prolongue
  hasta un `fi` posterior de columna 0 del script (entonces termina en `fi` y pasa). El arreglo
  estructural que propone el dictamen (mover el bucle a una función de la biblioteca) sigue abierto.

### 4. Control negativo de las filas nuevas

Comentada a mano, de forma temporal, la rama `receta` de `f3_decidir` (línea 57 de
`scripts/lib/f3_rebuild.sh`), sin `stash` ni `checkout`:

```
  FALLO: f3_decidir si "" H 1.0 no -> esperaba 'receta' (1 palabra, sin comandos externos), obtuve 'ninguna'
  FALLO: f3_decidir si x H 1.0 no -> esperaba 'receta' (1 palabra, sin comandos externos), obtuve 'ninguna'
  FALLO: f3_decidir si x H "" no -> esperaba 'receta' (1 palabra, sin comandos externos), obtuve 'ilegible'   ← fila nueva
  OK: f3_decidir x x H "" si -> ausente                                                                        ← su rama no es la comentada
  FALLO: build falla (receta): esperaba [receta] build@1.0.0 FALLOS=1 introspección=no comparación=si; obtuve rc=0 builds=0 …
  FALLO: receta (etiqueta distinta) sin versión en BD: esperaba [receta] build@latest FALLOS=0 introspección=si comparación=no; obtuve rc=0 builds=0 …   ← escenario nuevo
  FALLO: Dockerfile inexistente: esperaba [receta] build@- FALLOS=1 introspección=no comparación=si; obtuve rc=0 builds=0 VERSION=- FALLOS=0 …              ← escenario nuevo
== fin: 8 fallos                                   (rc=1; 36 OK; 3 filas de la tabla + 5 escenarios)
```

Restituido a mano:

```
6f766ccc0f2334ac2762927c20970564673f8ecb36aae1f31cdc5da6c0de0af3  scripts/lib/f3_rebuild.sh   (idéntico antes y después)
== fin: 0 fallos                                   (rc=0; 44 OK)
```

### 5. D1: verde en la rama `agent/docker` con T0 integrado (HEAD `2df8362`)

`bash scripts/ci_local.sh` a las 06:01:34–06:01:54 CST, en este árbol, con la base de pruebas
`ESCRUBERY_TEST_DATABASE_URL` ya definida en el entorno (sin cambiarla; `npm ci` sólo como paso 1/6):

```
✖ 8 problems (0 errors, 8 warnings)
Test Suites: 23 passed, 23 total
Tests:       363 passed, 363 total
check_sizes: OK — todos los archivos dentro del límite duro.
divergencia-opencode: OK
CI LOCAL: VERDE (20 s)                             (rc=0)
```

Cierra el H2 del dictamen: el verde ya no depende de archivos de T0 sin commitear (`git status` no lista
nada bajo `backend/`). Actualiza la §D1 y el «Bloqueos» de las secciones anteriores, que quedan como
constancia de la ronda 1.

### Alcance y límites de la ronda 2

| Aspecto | Estado | Detalle |
|---|---|---|
| `docker/sandbox/` | sin cambios | `git diff --numstat` idéntico al de la ronda 1 (7 × `1 1`, `cline` `6 1`); la etiqueta `io.escrubery.receta-sha256` de las 6 imágenes coincide con el sha256 de su receta (`99d071e2…`, `a01cabac…`, `34484392…`, `c56629fc…`, `755c8536…`, `f67ceb8e…`) |
| `scripts/vigilancia_diaria.sh` | sin cambios | sha256 `b9cf4cf4…` antes y después |
| `scripts/lib/f3_rebuild.sh` | temporal, restituido | sólo para el arreglo 4; hash idéntico antes y después |
| Docker | sólo lectura | `info`, `image inspect`, `images`; sin `build`, `rmi` ni `prune`; no se ejecutó la vigilancia, la introspección ni la ingesta |
| Git | sólo lectura | `status`, `diff`, `log`, `rev-parse`; sin `add`, `commit`, `stash` ni `checkout` |
| `datos/` | intacto | 0 entradas en `git status --porcelain -- datos` |
| Archivos tocados | 3 | `docs/VIGILANCIA.md` (+13 líneas), `scripts/tests/test_f3_rebuild.sh` (224 → 246 líneas), este informe |

**Pendiente para el Mediador:** 1) ticket aparte para fijar `ARG VERSION` en las tres recetas (o
excluir del caso `version` los CLIs sin fijar); editar un Dockerfile cambia el hash de su receta y la
vigilancia reconstruirá esa imagen (caso `receta`); 2) seguimiento H4: la guarda no cubre la
prolongación hasta un `fi` posterior; 3) confirmar la interpretación de `imagen_existe=x`.
