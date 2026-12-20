# Reporte — T0 lint-higiene (devolver `ci_local.sh` a verde)

> **Estado general:** PARCIAL
> **Modelo/Versión:** zai-coding-plan/glm-5.4 · **Agente:** escrubery-eje-glm54-lint
> **Plan/Fase:** Plan refresco-infra 2026-12-20 · T0 (cubre D1) · fase del proyecto F0 · **Fecha:** 2026-12-20 05:28
> **Hito:** T0 — `bash scripts/ci_local.sh` sale 0 e imprime `CI LOCAL: VERDE`

**Resumen (2-3 líneas):** `eslint --fix` sólo sobre los 5 archivos de la tarjeta (30 errores `prettier/prettier`) y una corrección manual de `require-await` en `backend/src/benchmarks/benchmarks.spec.ts` (retirada de `async`, sin exclusión de regla). Las dos últimas corridas de `scripts/ci_local.sh` sobre el árbol final salen 0 con `CI LOCAL: VERDE`, eslint queda en 0 errores (los mismos 8 avisos) y `npm test` en 363/363. **Dos reservas:** (1) una de las cinco ejecuciones de la suite tras el arreglo falló por un test intermitente de `src/http/auth.spec.ts`, archivo fuera del diff (sección «Fallo intermitente»); (2) el check D4 no se cumple en lectura literal y necesita decisión del Mediador.

**Tarjeta:** `docs/planning/tarjeta-lint-higiene-2026-12-20.md` · **Worktree:** `agent/lint` sobre `main` 4348132 · **Git:** sin commit (aplica el orquestador).

**Lógica y subagentes:** supuesto clave: quitar `async` de un callback de `it` cuyo cuerpo no tiene `await` no altera lo que la suite verifica (jest acepta callbacks síncronos; las aserciones pasan o fallan igual). Subagentes: no (prohibido por el mandato).
— *por qué*: tarea acotada a 5 archivos, sin necesidad de aislamiento de contexto ni verificación independiente dentro del ejecutor (la revisión la hace el revisor del plan).

**Supuestos:**
1. **`require-await` sin exclusión.** El test «adversarial r1/incidente real…» sólo llama a `normalizarFila` y lee `DEFINICIONES_LMARENA`: es síncrono. La corrección mínima es retirar `async` del callback; no hizo falta `eslint-disable` y no se añadió ninguno.
2. **Qué cuenta como formato.** La salida de `eslint --fix` (prettier) incluye, además de reflows, comas finales (`trailingComma: "all"`) y un `;` que faltaba en `adaptador_swebench.ts` (antes l.45). Se declara como formato por provenir íntegramente de prettier; no hubo retoque manual de formato.
3. **`npm ci` sólo dentro de `scripts/ci_local.sh`.** `backend/node_modules` no existía en el worktree, así que la línea base se midió corriendo `scripts/ci_local.sh` (falló en 3/6, como estaba previsto), que ejecuta `npm ci` como paso propio. No se corrió `npm ci` suelto ni se tocó `package.json` / `package-lock.json`.
4. **Logs fuera del repo.** Las salidas completas quedaron en el directorio temporal de la sesión (`…/T/opencode/lint-2026-12-20/`), para no añadir entradas a `git status --porcelain`.
5. **Base de pruebas propia.** Todas las corridas de `npm test`, `jest` y `scripts/ci_local.sh` heredaron `ESCRUBERY_TEST_DATABASE_URL` (comprobado definida por guarda, sin imprimir su valor).

**Contrato (DoD) + verificación:**
- [x] D1: `bash scripts/ci_local.sh` → **no determinista**. Cuatro corridas tras el arreglo sobre el mismo código: tres con exit 0 y `CI LOCAL: VERDE` (19 s, 21 s, 20 s; las dos últimas ya con este informe en el árbol) y una con exit 1 en 4/6 (`Tests: 1 failed, 362 passed, 363 total`). Las verdes recorren 1/6–6/6 (`✖ 8 problems (0 errors, 8 warnings)` · `Tests: 363 passed, 363 total` · `check_sizes: OK — todos los archivos dentro del límite duro.` · `divergencia-opencode: OK`).
- [x] D2: `cd backend && npx eslint "{src,apps,libs,test}/**/*.ts"` → exit 0; `✖ 8 problems (0 errors, 8 warnings)`, en las cuatro corridas. Mismos 8 avisos que la línea base (`no-unsafe-argument`: `src/http/auth.spec.ts` 63/71/113; `src/http/benchmarks_http.spec.ts` 78/88/93/106/115).
- [x] D3: `cd backend && npm test` → exit 0; `Tests: 363 passed, 363 total` (`Test Suites: 23 passed, 23 total`); 0 tests marcados `✕`. Corrido una vez suelto; expuesto al mismo fallo intermitente que D1.
- [ ] D4: `git status --porcelain` → lista 5 ` M` bajo `backend/src/benchmarks/` **y 4 `??` fuera de ese árbol**. **No se cumple en lectura literal** (salida íntegra más abajo).
- [x] D5: `git diff -U0 --word-diff=plain --word-diff-regex='[^[:space:]]+'` → único cambio de token que no proviene de prettier: `[-async-]` en `backend/src/benchmarks/benchmarks.spec.ts` (test «adversarial r1/incidente real…», antes l.332). El resto son reflows, comas finales y el `;` citado. La confirmación formal corresponde al revisor.
- [x] Procedencia (§7) — No aplica: el ticket no toca datos.

Estado DoD: PARCIAL (4/5 checks ejecutables; Procedencia N/A) — D4 espera decisión del Mediador; D1 y D3 pasan pero con la reserva del fallo intermitente.

Salida de D4 (árbol final, con este informe ya escrito):

```
 M backend/src/benchmarks/adaptador_lmarena.ts
 M backend/src/benchmarks/adaptador_swebench.ts
 M backend/src/benchmarks/benchmarks.spec.ts
 M backend/src/benchmarks/dominio.ts
 M backend/src/benchmarks/swebench.spec.ts
?? .opencode/opencode.json
?? docs/planning/plan-refresco-infra-2026-12-20.md
?? docs/planning/reporte-lint-2026-12-20.md
?? docs/planning/tarjeta-lint-higiene-2026-12-20.md
```

**Por qué falla D4 en literal:** los tres `??` que no son el informe ya estaban en el worktree antes de tocar nada (constan en el `git status --short` inicial) y son del orquestador; el cuarto es este informe, entregable exigido por el mandato. Las únicas **modificaciones** (` M`) son los 5 archivos de la tarjeta: por intención el check se cumple. No puedo dejarlo en literal sin mutaciones de git prohibidas o sin omitir el informe.

**Fallo intermitente observado (fuera del alcance de la tarjeta; no lo corregí):**
- **Qué pasó.** En la primera corrida de `scripts/ci_local.sh` sobre el árbol final (su log cerró a las 05:23:47) falló 1 test: `src/http/auth.spec.ts` › «límite de intentos fallidos por IP (HF5-T3) › clave válida no consume del bucket de IP › tras peticiones válidas, los intentos fallidos conservan su presupuesto» → `expect(f1.status).toBe(401)`, `Expected: 401`, `Received: 404` (`auth.spec.ts:163`).
- **Qué se ejecutó después.** `npx jest src/http/auth.spec.ts` ×12 → 12/12 `Tests: 15 passed, 15 total`. `scripts/ci_local.sh` ×2 más sobre el árbol final → las dos `CI LOCAL: VERDE`. Balance de la suite tras el arreglo: 5 ejecuciones (4 `ci_local.sh` + 1 `npm test`), 4 verdes y 1 roja.
- **Por qué lo considero ajeno al diff.** El diff no toca `src/http/` ni ningún módulo que importe. En el mismo proceso y segundos antes, el test hermano «RPM=2: el 3er intento SIN clave…» pasó con 401/401/429. `AuthRateLimitGuard` sólo emite 401 (`falloAuth`) y 429 (`limiteDeTasa`), y no hay filtros, interceptores ni middleware globales en `backend/src`: la app bajo prueba no puede responder 404 a esa petición.
- **Hipótesis no probada.** supertest 7.2.2 hace `app.listen(0)` por petición y conecta a `http://127.0.0.1:<puerto>` (`lib/test.js:63,69`). Un 404 que la app no genera encaja con una respuesta de otro servidor local en ese puerto efímero, con más procesos corriendo a la vez en la máquina (otro ejecutor, herramientas de agente). No identifiqué el proceso que respondió ni medí la tasa en `main` sin el arreglo.
- **Impacto.** D1 no es determinista y T1/T2 dependen de D1: puede volver a aparecer en cualquier corrida de CI.

**Verificación adicional (fuera del DoD):**
- `bash scripts/ci_local.sh` (línea base, antes de cualquier cambio) → exit 1 en 3/6; `✖ 39 problems (31 errors, 8 warnings)` · `30 errors and 0 warnings potentially fixable with the --fix option.` Coincide con la medición del orquestador (30 + 1).
- `cd backend && npx eslint <5 archivos>` → antes: exit 1, `✖ 31 problems (31 errors, 0 warnings)`; después de `--fix`: exit 0, salida vacía.
- `cd backend && npx eslint --fix <5 archivos>` → exit 0, sin salida.
- `git diff --stat` → `5 files changed, 90 insertions(+), 40 deletions(-)`. `git diff --stat -- package.json backend/package.json backend/package-lock.json` → vacío.
- `git status --porcelain --ignored` → ignorados `backend/dist/`, `backend/node_modules/`, `var/`; no aparecen en `git status --porcelain`.

**Incidente de herramienta:** el primer intento de edición fue rechazado por un gate del harness (`ankla-gate`, «sello lazy» de AN-KLA) con indicación de reintentar; el segundo intento aplicó la edición. No invoqué AN-KLA ni leí ni escribí memoria; `AN-KLA.md` de la raíz está versionado desde `ccb67d0` y no hay artefactos nuevos por esa causa.

**Adversarial (si hito):** decisión NA — la revisión corresponde al revisor del plan (DeepSeek o Qwen); este ejecutor no puede lanzar subagentes.

**Tabla de estado:**
| Aspecto | Estado | Detalle |
|---|---|---|
| Secretos (§7) | OK | diff limitado a 5 archivos TS (espacios, comas, `;`, `async`); sin claves ni tokens; `ESCRUBERY_TEST_DATABASE_URL` nunca impresa; `backend/.env` no leído |
| Procedencia (§7) | OK | no aplica: sin datos nuevos; `datos/` intacto |
| Contrato DoD | PARCIAL (espera-admin) | 4/5 checks ejecutables; D4 falla sólo en lectura literal (3 untracked preexistentes del orquestador + este informe); D1/D3 con reserva por 1 fallo intermitente en 5 ejecuciones |
| Adversarial | NA | revisor distinto según el plan |
| Git commit | PARCIAL (espera-admin) | sin commit; aplica el orquestador |
| Tamaño §3 | OK | `check_sizes: OK — todos los archivos dentro del límite duro.` (con este informe de 82 líneas en el árbol; `python3 scripts/check_sizes.py` re-corrido sobre el árbol final: exit 0) |
| Archivos cambiados | 5 + 1 | modificados: `adaptador_lmarena.ts`, `adaptador_swebench.ts`, `benchmarks.spec.ts`, `dominio.ts`, `swebench.spec.ts`; nuevo: este informe |
| Continuidad | NA | tarea cerrada en una ronda; sin checkpoint |

**Próximos pasos:** 1) Mediador: decidir sobre D4 — aceptar por intención o errar el enunciado del check; 2) abrir tarjeta aparte por el fallo intermitente de `auth.spec.ts` (identificar qué responde 404 en el puerto efímero de supertest) y, mientras tanto, repetir `scripts/ci_local.sh` si T1/T2 ven una caída en 4/6 con `Received: 404`; 3) revisor: confirmar D5 con el `word-diff` citado; 4) orquestador: commit sugerido `fix(benchmarks): formato según prettier y ajuste de require-await en benchmarks.spec`, con staging por ruta explícita de los 5 archivos (y este informe), lote `ESC-LOTE-20261220-01`; 5) entrada de cierre de T0 en `bitacora_ciclos.md`: pendiente para quien tenga ese alcance (no editada aquí: la salida de la tarjeta no la incluye y sumaría otro archivo fuera de `backend/src/benchmarks/` a D4); 6) los 8 avisos `no-unsafe-argument` siguen fuera de alcance (candidatos a tarjeta aparte).

**Plan:** T0 del plan refresco-infra 2026-12-20 (D1). **Próximo hito:** T1 `tarjeta-docker-refresh-2026-12-20.md` (depende de T0). **Bloqueos:** ninguno que impida cerrar T0; abiertos a decisión D4 y el fallo intermitente.

**Decisión/acción solicitada al Mediador:** aceptar D4 por intención (o errar su enunciado), aplicar el commit del lote `ESC-LOTE-20261220-01` y decretar la tarjeta del fallo intermitente de `auth.spec.ts`.
