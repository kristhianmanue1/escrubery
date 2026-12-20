# Adversarial — lint-higiene (T0) — intento 1 — 2026-12-20

- Run: `escrubery-rev-deepseek-lint` · intento 1 · rama `agent/lint` · base `main` 4348132 · revisor ejecutado a las 2026-12-20 05:35
- Modelo del revisor: `deepseek-v4.1-flash-1017` (dashscope-ws) · autor del diff: `zai-coding-plan/glm-5.4`
- Modalidad: revisor independiente de otra familia que el autor (plan refresco-infra 2026-12-20, §Orquestación); sin subagentes, sin `herdr`/`hc`, sin AN-KLA; sólo lectura del checkout.
- Objeto: diff **sin commitear** de 5 archivos (`git diff --stat`: `5 files changed, 90 insertions(+), 40 deletions(-)`) — `adaptador_lmarena.ts` (2 cambios), `adaptador_swebench.ts` (11), `benchmarks.spec.ts` (3 de formato + 1 de `async`), `dominio.ts` (7), `swebench.spec.ts` (7), todos en `backend/src/benchmarks/`.
- Contrato: `docs/planning/tarjeta-lint-higiene-2026-12-20.md` (sha256 `eeb9b574…5d16cea`, 38 líneas) y D1 de `docs/planning/plan-refresco-infra-2026-12-20.md` (sha256 `43f238a7…7acbf3`). Informe del autor: `docs/planning/reporte-lint-2026-12-20.md`, tratado como lista de afirmaciones a verificar.

## Verificaciones (ejecutadas por el revisor, no por el autor)

| Verificación | Resultado |
|---|---|
| `git status --porcelain` | 5 ` M` bajo `backend/src/benchmarks/` + 4 `??` (`docs/planning/{plan,tarjeta,reporte}-…2026-12-20.md` y `.opencode/opencode.json`); `git diff --cached` vacío ✓ (con reserva D4, ver hallazgo 1) |
| `git diff --stat` / rutas del diff | exactamente los 5 archivos de la tarjeta; nada bajo `datos/`, `.opencode/`, `scripts/hooks/` ✓ |
| `cd backend && npx eslint "{src,apps,libs,test}/**/*.ts"` | exit 0; `✖ 8 problems (0 errors, 8 warnings)`; los 8 `no-unsafe-argument` en `src/http/auth.spec.ts` (63/71/113) y `src/http/benchmarks_http.spec.ts` (78/88/93/106/115), ambos archivos **no modificados** ✓ |
| `cd backend && npm test` | exit 0; `Test Suites: 23 passed, 23 total` · `Tests: 363 passed, 363 total` — **6 corridas, 6 verdes** ✓ |
| `bash scripts/ci_local.sh` (desde la raíz) | exit 0; recorre 1/6–6/6; `✖ 8 problems (0 errors, 8 warnings)` · `363 passed` · `check_sizes: OK` · `divergencia-opencode: OK` · `CI LOCAL: VERDE (24 s)` ✓ |
| Reconstrucción prettier (prueba propia, no del autor) | extraje cada archivo de `git show HEAD:<ruta>` a un directorio temporal y ejecuté `npx prettier --config .prettierrc --write`: el resultado es **byte-idéntico** al árbol de trabajo en `adaptador_lmarena.ts`, `adaptador_swebench.ts`, `dominio.ts` y `swebench.spec.ts` (`diff` vacío); en `benchmarks.spec.ts` la **única** diferencia es `-async` (l. 337) ✓ |
| Línea base de errores (prueba propia) | `git show HEAD:<ruta> \| npx eslint --stdin --stdin-filename src/benchmarks/<ruta>` → **31 errores**: 2+11+3+7+7 `prettier/prettier` (30, exactamente el reparto de la tarjeta) + 1 `require-await` en `benchmarks.spec.ts` ✓ |
| El test tocado sigue ejecutándose y verifica lo mismo | `npx jest src/benchmarks/benchmarks.spec.ts -t "adversarial r1/incidente real"` → `Tests: 15 skipped, 1 passed, 16 total` (no quedó saltado) ✓ |
| ¿`async` era necesario? | cuerpo del `it` (l. 337–375): 0 `await`, 0 `done`, 0 temporizadores, 0 mocks; sólo llama a `normalizarFila`, que es **síncrona** (`export function normalizarFila(...): FilaLmarena`, `dominio.ts:59`) y lee `DEFINICIONES_LMARENA`; jest admite callback síncrono ✓ |
| ¿Cambia comportamiento de producción? | los 3 archivos de producción del diff son byte-idénticos a prettier(HEAD); no hay archivo de producción con cambio semántico ✓ |
| `npm run build` (paso 2/6 de `ci_local.sh`) | exit 0 dentro de la corrida verde (sin error de tipos tras quitar `async`) ✓ |
| `git diff --check` / secretos y rutas personales | limpio; el diff no contiene `sk-…`, tokens, `BEGIN … PRIVATE KEY`, asignaciones de api key ni `/Users/…` ✓ |
| Chequeo de rutas del fallo intermitente | `POST /v0/listar` declarado incondicionalmente (`v0.controller.ts:63,67`), `@UseGuards(AuthRateLimitGuard)` (l. 64), guard que sólo emite 401/429, sin `APP_GUARD`, sin filtros/interceptores globales ni `setGlobalPrefix` ✓ |
| Reproducción del fallo intermitente | `npx jest src/http/auth.spec.ts` ×15 → **15/15 verdes**; sumado a 7 corridas de suite completa (6 `npm test` + 1 `ci_local.sh`) → **0 rojas** en esta máquina ✓ |
| `eslint` desde la raíz (lectura literal del mandato) | **no ejecutable**: la raíz no tiene `eslint.config.mjs` ni `node_modules`; el chequeo del DoD y el paso 3/6 corren en `backend/`, que es donde vive la configuración. Se ejecutó ahí, dos veces (suelto y dentro de `ci_local.sh`) |

## Hallazgos

**Aplicables al diff de código: ninguno** (BLOCKER/HIGH: 0).

1. **[MED] D4 falla en lectura literal y el enunciado del check es insatisfacible tal como está escrito** — evidencia: `git status --porcelain` devuelve 5 ` M` bajo `backend/src/benchmarks/` **más** 4 `??`: los tres documentos del plan/tarjeta/informe que el propio contrato exige como salida (`Salidas: … reporte`) y `.opencode/opencode.json`, que es del orquestador (mtime `2026-12-20 05:18:14`, anterior al informe del autor de `05:28:43`; contiene sólo `$schema` y `model`, sin claves ni tokens). Ningún ` M` cae fuera de `backend/src/benchmarks/`, y `git diff --cached` está vacío. — fix prescrito: que el Mediador enmiende D4 a «modificados (` M`) sólo bajo `backend/src/benchmarks/`; untracked esperados: los tres documentos de `docs/planning/` de este plan y `.opencode/opencode.json` (del orquestador, **fuera** del commit)» y que el commit del lote `ESC-LOTE-20261220-01` se haga por ruta explícita de los 5 archivos (+ el informe), nunca por `git add -A`. No requiere cambio de código ni nuevo intento del ejecutor.

2. **[LOW] El fallo intermitente de `backend/src/http/auth.spec.ts` (`Expected: 401`, `Received: 404`, l. 163) es ajeno a este diff** — evidencia: (a) el archivo que falla no está en el diff, ni cambia ninguno de sus imports (`AppModule`, `auth.guard`, `agent_card`, `v0.controller`); (b) los tres archivos de producción tocados son byte-idénticos a prettier(HEAD) y el cuarto (`benchmarks.spec.ts`) sólo pierde `async` en un callback síncrono — no hay mecanismo por el que un reflow de prettier altere routing o auth; (c) la app bajo prueba no puede emitir 404 en esa petición: ruta incondicional, guard que sólo emite 401/429, sin filtros ni interceptores globales; (d) no se reprodujo: 15/15 del spec aislado y 7/7 suites completas verdes aquí. — fix prescrito: no toca T0; abrir tarjeta aparte para identificar qué responde 404 en el puerto efímero (o descartar la hipótesis de supertest). Mientras tanto, el riesgo sigue abierto para T1/T2 porque dependen de D1.

3. **[LOW] La hipótesis del autor sobre el 404 (supertest `app.listen(0)` + otro servidor local) no está probada y no la uso como evidencia** — evidencia: el propio informe la declara «hipótesis no probada»; verifiqué el comportamiento citado en `node_modules/supertest/lib/test.js` (`serverAddress`: si `app.address()` es nulo hace `app.listen(0)` y arma `http://127.0.0.1:<puerto>`), pero un `bind` en un puerto libre es atómico, así que la colisión con otro proceso no explica por sí sola un 404. — fix prescrito: al abrir la tarjeta del hallazgo 2, registrar la traza completa (body del 404, `remotePort`, procesos escuchando) antes de aceptar la explicación.

**Notas de revisión (no son hallazgos):**
- El `;` añadido en `adaptador_swebench.ts` (antiguo l. 45) y las comas finales son de prettier: la reconstrucción byte a byte lo demuestra, no hay retoque manual de formato.
- El diff no añade `eslint-disable` ni exclusión puntual de `require-await`: la corrección es la retirada de `async`, como admite la tarjeta.
- `docs/planning/tarjeta-lint-higiene-2026-12-20.md` tiene mtime `05:32:13`, posterior al informe del autor; verifiqué que su contenido sigue siendo el mismo que leí al iniciar la revisión (38 líneas, mismo sha256, mismo DoD), así que la revisión aplica al contrato vigente.
- Los 8 avisos `no-unsafe-argument` siguen siendo preexistentes y están correctamente excluidos por la tarjeta; la línea base de 31 errores coincide con la medición del orquestador (30 + 1).

## Decisión

**proceed** — El diff es exactamente el que la tarjeta pide y nada más: prettier sobre 5 archivos (verificado por reconstrucción byte a byte desde `HEAD`, no por confianza en el informe) y una única retirada de `async` en un callback que no usa `await`, sobre un test que sigue ejecutándose y verificando las mismas aserciones. Los tres checks ejecutables del DoD salen verdes en ejecución propia (`ci_local.sh` exit 0 con `CI LOCAL: VERDE`, eslint 0 errores / 8 avisos preexistentes, 363/363), no hay cambios semánticos en producción ni secretos, y el fallo intermitente ajeno queda fuera de alcance y sin reproducción. El único punto abierto, D4, es un defecto de enunciado del contrato que el ejecutor no puede satisfacer y que el Mediador debe enmendar (hallazgo 1) antes de commitear por rutas explícitas.
