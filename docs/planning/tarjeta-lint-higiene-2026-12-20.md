# Tarjeta: lint-higiene — devolver `ci_local.sh` a verde (T0)

**Fecha:** 2026-12-20 · **Clase:** Bounded (sólo archivos de producción existentes en `backend/src/benchmarks/`; sin dependencias nuevas; sin interfaz ni contrato nuevos)
**Estado:** EJECUTADO (05:28, `escrubery-eje-glm54-lint`) y VERIFICADO. Adversarial r1: **`proceed`** (`escrubery-rev-deepseek-lint`, DeepSeek, 05:35) — 0 BLOCKER/HIGH, 1 MED (enunciado del check D4, enmendado abajo tras la ronda), 2 LOW fuera de alcance (fallo intermitente de `http/auth.spec.ts` y su hipótesis sin probar).
**Enmienda al check D4 (orquestador, 05:45, según fix prescrito por el revisor):** el enunciado decía «`git status --porcelain` sólo lista archivos bajo `backend/src/benchmarks/`» y no preveía los artefactos de orquestación ni el informe. Queda como está escrito abajo. Nota de la ronda: durante la revisión el orquestador llegó a editar esta tarjeta y lo revirtió en el minuto; el revisor comprobó que el contenido y su hash eran los mismos que había leído.
**Plan:** `plan-refresco-infra-2026-12-20.md` (cubre D1).
**Origen:** medición del orquestador sobre `main` 4348132: `scripts/ci_local.sh` falla en el paso 3/6 con 31 errores; `npm ci` y `build` pasan.

## Alcance

1. Formato: 30 errores `prettier/prettier` en 5 archivos de `backend/src/benchmarks/` — `adaptador_lmarena.ts` (2), `adaptador_swebench.ts` (11), `dominio.ts` (7), `benchmarks.spec.ts` (3), `swebench.spec.ts` (7). Se corrigen con `eslint --fix` sólo sobre esos archivos.
2. `@typescript-eslint/require-await` en `backend/src/benchmarks/benchmarks.spec.ts:332` (función `async` sin `await`): corrección mínima que conserve el comportamiento que la suite verifica. Si sólo se conserva con una exclusión puntual de la regla, se admite con su motivo en el renglón y se declara en el reporte.
3. Fuera de alcance: los 8 avisos `no-unsafe-argument` de `backend/src/http/auth.spec.ts` y `backend/src/http/benchmarks_http.spec.ts` (preexistentes; el gate no los cuenta).

## Contrato

**Presupuesto de contexto:** cabe holgado.
**Entradas:** esta tarjeta; `AGENTS.md` del worktree.
**Salidas:** diff de formato en 5 archivos; un ajuste en `benchmarks.spec.ts`; reporte.

### Definition of Done (checks ejecutables)
- [ ] D1: `bash scripts/ci_local.sh` sale 0 e imprime `CI LOCAL: VERDE`.
- [ ] `cd backend && npx eslint "{src,apps,libs,test}/**/*.ts"` sale 0 con 0 errores (los 8 avisos siguen y son los mismos).
- [ ] `cd backend && npm test` imprime `Tests: 363 passed, 363 total`.
- [x] `git status --porcelain`: los archivos **modificados** (` M`) son sólo los 5 de `backend/src/benchmarks/`. Sin trackear, y esperados: esta tarjeta, el plan, el informe y el adversarial de `docs/planning/`; y `.opencode/opencode.json`, del orquestador, **fuera** del commit.
- [ ] El único cambio que no es de formato es el de `benchmarks.spec.ts` (lo confirma el revisor con el diff).

### Procedencia (§7)
- [ ] No aplica: el ticket no toca datos.

## Límites declarados

- El orquestador midió 30 + 1 sobre las dependencias exactas del lockfile (`npm ci`). Si el ejecutor ve un conteo distinto, lo reporta sin ampliar el alcance.

## Resultado (2026-12-20)

- Diff: 5 archivos, +90/−40. El revisor reconstruyó cada archivo con prettier desde `HEAD`: 4 byte-idénticos; en `benchmarks.spec.ts` la única diferencia es la retirada de `async` (l. 337) en un callback síncrono. Sin cambios semánticos en producción.
- Gates en ejecución del revisor: `ci_local.sh` exit 0 con `CI LOCAL: VERDE`; eslint 0 errores (8 avisos preexistentes); 363/363 en 6 corridas; el test tocado sigue ejecutándose.
- Reserva abierta (LOW, otra tarjeta): 1 de 5 corridas del ejecutor falló en `backend/src/http/auth.spec.ts` (`Expected: 401`, `Received: 404`); ajeno al diff, no reproducido en 22 corridas más.
- Orquestación: ejecutor `escrubery-eje-glm54-lint` (GLM 5.4, `opencode run`); 9 min.

## Git propuesto (aplica el Mediador)

- **Permitido al ejecutor:** editar su worktree; ejecutar eslint, tests y `ci_local.sh`. Sin `commit`, `push`, `stash` ni `install`.
- Rama: `agent/lint` · Commit sugerido: `fix(benchmarks): formato según prettier y ajuste de require-await en benchmarks.spec`
- **Lote:** folio `ESC-LOTE-20261220-01`. Commit hecho en la rama por el orquestador el 2026-12-20, por ruta explícita, tras `proceed` (autorización de Git del Operador por conducto del supervisor, 05:06). **PROPUESTO** al Mediador: push de la rama y merge a `main` por avance rápido.
