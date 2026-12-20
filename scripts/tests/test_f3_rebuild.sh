#!/usr/bin/env bash
# Arnés de scripts/lib/f3_rebuild.sh y del bloque F3 de
# scripts/vigilancia_diaria.sh (tarjeta docker-refresh, 2026-12-20) —
# verificación con stub de docker: nada toca el Docker real ni la BD. Patrón
# de la casa: no-tautología (el stub registra argv exacto y falla si la
# biblioteca no hace lo que dice). Ejecutar: bash scripts/tests/test_f3_rebuild.sh
set -u
RAIZ=$(cd "$(dirname "$0")/../.." && pwd)
LIB="$RAIZ/scripts/lib/f3_rebuild.sh"
VIGI="$RAIZ/scripts/vigilancia_diaria.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FALLOS=0
ok() { echo "  OK: $1"; }
mal() { echo "  FALLO: $1"; FALLOS=$((FALLOS + 1)); }

# Vectores conocidos de SHA-256 (no recalculados por la propia biblioteca).
SHA_ABC=$(printf 'abc' | shasum -a 256 | awk '{print $1}')   # ba7816bf...
SHA_VACIO=$(printf '' | shasum -a 256 | awk '{print $1}')    # e3b0c442...
[ "$SHA_ABC" = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" ] \
  || { echo "FALLO: shasum no da el vector SHA-256 de 'abc': $SHA_ABC"; exit 1; }

# stub de docker: registra argv (unido con " | ") y responde según STUB_*
export STUB_LOG="$TMP/argv.log"
mkdir -p "$TMP/bin"
cat > "$TMP/bin/docker" <<'STUB'
#!/usr/bin/env bash
cmd="$1"
{
  printf '%s' "$1"; shift
  for a in "$@"; do printf ' | %s' "$a"; done
  printf '\n'
} >> "$STUB_LOG"
case "$cmd" in
  info) exit 0 ;;
  image) # image inspect --format FMT IMAGEN
    [ "${STUB_INSPECT_FAIL:-0}" = "1" ] && exit 1
    [ "${STUB_SIN_ETIQUETA:-0}" = "1" ] && { echo ""; exit 0; }
    echo "${STUB_ETIQUETA:-}"; exit 0 ;;
  run) # run --rm IMAGEN --version
    if [ "${STUB_VERSION:-}" = "BROKEN" ]; then
      echo 'SyntaxError: stub roto' >&2; exit 1
    fi
    echo "${STUB_VERSION:-}"; exit 0 ;;
  build)
    [ "${STUB_BUILD_FAIL:-0}" = "1" ] && { echo "stub: build falla" >&2; exit 1; }
    echo "sha256:stub"; exit 0 ;;
  *) echo "stub: subcomando no previsto: $1" >&2; exit 99 ;;
esac
STUB
chmod +x "$TMP/bin/docker"
DOCKER_BIN="$TMP/bin/docker"          # sin exportar: la ejecución directa usa ESCRUBERY_DOCKER_BIN
# shellcheck source=../lib/f3_rebuild.sh
source "$LIB"

# Raíz falsa con recetas de contenido conocido (hash = vector SHA-256).
FAKE="$TMP/raiz"
mkdir -p "$FAKE/docker/sandbox"
printf 'abc' > "$FAKE/docker/sandbox/Dockerfile.codex"
: > "$FAKE/docker/sandbox/Dockerfile.cline"
printf 'abc' > "$FAKE/docker/sandbox/Dockerfile.cli-prueba"

echo "== 1. f3_decidir: función pura (sin PATH, sin docker), tabla de casos"
# pureza: corre con entorno vacío y PATH inexistente → ningún comando externo
BASH_BIN=$(command -v bash)
# entorno vacío + PATH inexistente: cualquier comando externo fallaría (y
# dejaría rastro en stderr, que se exige vacío).
decidir_puro() {
  env -i PATH=/nonexistent RAIZ=/raiz-falsa "$BASH_BIN" -c "source '$LIB'; f3_decidir $1" 2>"$TMP/err"
  [ ! -s "$TMP/err" ] || { cat "$TMP/err"; return 1; }
}
H="$SHA_ABC"
# Columnas: <esperado> imagen_existe etiqueta hash_actual v_sandbox publicada_es_mayor
# (x = etiqueta distinta del hash; "" = vacío). Las dos últimas filas (ronda 2, dictamen
# adversarial) fijan la prioridad también con el sandbox ilegible: `receta` gana a
# `ilegible`, y `ausente` gana a todo incluso con un imagen_existe que no es `si`
# (fail-closed: cualquier otro valor cuenta como ausente).
while read -r esperado args; do
  [ -z "$esperado" ] && continue
  rc_puro=0
  got=$(decidir_puro "$args") || rc_puro=$?
  n=$(printf '%s\n' "$got" | grep -c .)
  [ "$rc_puro" -eq 0 ] && [ "$got" = "$esperado" ] && [ "$n" -eq 1 ] && ok "f3_decidir $args -> $esperado" \
    || mal "f3_decidir $args -> esperaba '$esperado' (1 palabra, sin comandos externos), obtuve '$got'"
done <<'CASOS'
ausente no "" H "" no
ausente no x H 1.0 si
receta si "" H 1.0 no
receta si x H 1.0 no
ilegible si H H "" no
ilegible si H H "" si
version si H H 1.0 si
ninguna si H H 1.0 no
receta si x H "" no
ausente x x H "" si
CASOS

echo "== 2. f3_dockerfile_de: mapa CLI -> Dockerfile"
[ "$(f3_dockerfile_de codex-cli)" = "$RAIZ/docker/sandbox/Dockerfile.codex" ] \
  && ok "codex-cli -> Dockerfile.codex" || mal "codex-cli no usa Dockerfile.codex"
[ "$(f3_dockerfile_de claude-code)" = "$RAIZ/docker/sandbox/Dockerfile.claude-code" ] \
  && ok "claude-code -> Dockerfile.claude-code" || mal "mapeo por defecto roto"
for cli in claude-code codex-cli opencode qwen-code kimi-code cline grok-build grok-cli-community; do
  [ -f "$(f3_dockerfile_de "$cli")" ] || mal "receta ausente para $cli"
done
ok "las 8 recetas existen"

echo "== 3. f3_receta_sha: sha256 del contenido del Dockerfile"
RAIZ="$FAKE"
[ "$(f3_receta_sha codex-cli)" = "$SHA_ABC" ] && ok "Dockerfile.codex ('abc') -> vector SHA-256" \
  || mal "hash de Dockerfile.codex incorrecto: $(f3_receta_sha codex-cli)"
[ "$(f3_receta_sha cline)" = "$SHA_VACIO" ] && ok "receta vacía -> vector del vacío" \
  || mal "hash de receta vacía incorrecto"
[ -z "$(f3_receta_sha kimi-code)" ] && ok "receta ausente -> vacío" || mal "receta ausente debería dar vacío"
RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"

echo "== 4. f3_etiqueta: lee la etiqueta; vacío si falla o no existe"
: > "$STUB_LOG"
[ "$(STUB_ETIQUETA=abc123 f3_etiqueta img-x)" = "abc123" ] && ok "devuelve la etiqueta" || mal "no devuelve la etiqueta"
[ "$(tail -1 "$STUB_LOG")" = 'image | inspect | --format | {{index .Config.Labels "io.escrubery.receta-sha256"}} | img-x' ] \
  && ok "argv: image inspect --format {{index .Config.Labels ...}} img-x" \
  || mal "argv de etiqueta inesperado: $(tail -1 "$STUB_LOG")"
[ -z "$(STUB_INSPECT_FAIL=1 f3_etiqueta img-x)" ] && ok "imagen ausente -> vacío" || mal "no devuelve vacío si docker falla"
[ -z "$(STUB_SIN_ETIQUETA=1 f3_etiqueta img-x)" ] && ok "imagen sin etiqueta -> vacío" || mal "no devuelve vacío sin etiqueta"

echo "== 5. construir: argv exacto (--pull, VERSION, etiqueta, -t, contexto, -f)"
RAIZ="$FAKE"
: > "$STUB_LOG"
construir codex-cli escrubery-sandbox-codex-cli 9.9.9 >/dev/null; rc=$?
ESPERADO="build | -q | --pull | --build-arg | VERSION=9.9.9 | --label | io.escrubery.receta-sha256=$SHA_ABC | -t | escrubery-sandbox-codex-cli | $FAKE/docker/sandbox | -f | $FAKE/docker/sandbox/Dockerfile.codex"
[ $rc -eq 0 ] && [ "$(cat "$STUB_LOG")" = "$ESPERADO" ] && ok "argv exacto del build" \
  || mal "build: rc=$rc argv=$(cat "$STUB_LOG")"
FALLOS_ANTES=$FALLOS
FALLOS=7
STUB_BUILD_FAIL=1 construir codex-cli escrubery-sandbox-codex-cli 9.9.9 >"$TMP/out" 2>&1; rc=$?
out=$(cat "$TMP/out")
[ $rc -ne 0 ] && [ "$FALLOS" -eq 7 ] && grep -q "^FALLO construyendo escrubery-sandbox-codex-cli" <<<"$out" \
  && ok "build que falla: rc=$rc, nota FALLO, FALLOS intacto (lo incrementa el llamador)" \
  || mal "fallo mal reportado: rc=$rc FALLOS=$FALLOS out=$out"
FALLOS=$FALLOS_ANTES
: > "$STUB_LOG"
construir kimi-code escrubery-sandbox-kimi-code latest >"$TMP/out" 2>&1; rc=$?
out=$(cat "$TMP/out")
[ $rc -ne 0 ] && [ ! -s "$STUB_LOG" ] && grep -q "receta ausente" <<<"$out" \
  && ok "receta ausente: rc=$rc sin llamar a docker" || mal "receta ausente no se detecta: rc=$rc"
RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"

echo "== 6. ejecución directa: bash scripts/lib/f3_rebuild.sh construir <cli> [VERSION]"
: > "$STUB_LOG"
out=$(env -u DOCKER_BIN ESCRUBERY_DOCKER_BIN="$DOCKER_BIN" bash "$LIB" construir codex-cli 1.2.3 2>&1); rc=$?
HASH_REAL=$(shasum -a 256 "$RAIZ/docker/sandbox/Dockerfile.codex" | awk '{print $1}')
ESPERADO="build | -q | --pull | --build-arg | VERSION=1.2.3 | --label | io.escrubery.receta-sha256=$HASH_REAL | -t | escrubery-sandbox-codex-cli | $RAIZ/docker/sandbox | -f | $RAIZ/docker/sandbox/Dockerfile.codex"
[ $rc -eq 0 ] && [ "$(head -1 "$STUB_LOG")" = "$ESPERADO" ] && grep -q "^OK: escrubery-sandbox-codex-cli reconstruida" <<<"$out" \
  && ok "construir codex-cli 1.2.3 -> rc=0, misma función, raíz real" \
  || mal "ejecución directa: rc=$rc argv=$(head -1 "$STUB_LOG") out=$out"
: > "$STUB_LOG"
env -u DOCKER_BIN ESCRUBERY_DOCKER_BIN="$DOCKER_BIN" bash "$LIB" construir codex-cli >/dev/null 2>&1; rc=$?
[ $rc -eq 0 ] && grep -q -- '| --build-arg | VERSION=latest |' "$STUB_LOG" \
  && ok "VERSION por defecto: latest" || mal "VERSION por defecto incorrecta (rc=$rc)"
env -u DOCKER_BIN ESCRUBERY_DOCKER_BIN="$DOCKER_BIN" STUB_BUILD_FAIL=1 bash "$LIB" construir codex-cli >/dev/null 2>&1
[ $? -ne 0 ] && ok "fallo del build -> exit distinto de 0" || mal "ejecución directa debería fallar"
env -u DOCKER_BIN ESCRUBERY_DOCKER_BIN="$DOCKER_BIN" bash "$LIB" >/dev/null 2>&1; [ $? -eq 2 ] && ok "sin argumentos -> exit 2" || mal "uso incorrecto no da exit 2"
env -u DOCKER_BIN ESCRUBERY_DOCKER_BIN="$DOCKER_BIN" bash "$LIB" otra-cosa >/dev/null 2>&1; [ $? -eq 2 ] && ok "subcomando desconocido -> exit 2" || mal "subcomando desconocido no da exit 2"

echo "== 7. bloque F3 de vigilancia_diaria.sh (texto real) con stubs: los 4 casos reconstruyen"
BLOQUE=$(awk '/^F3_ESTADO="ok"$/{p=1} p{print} p&&/^fi$/{exit}' "$VIGI")
# Guarda de extracción (ronda 2, dictamen adversarial): el awk corta en el primer
# `fi` en columna 0 suponiendo que cierra el `if` del bloque. Si el bloque se
# reindenta o cambia de forma, el texto dejaría de ser el bloque (o se prolongaría
# hacia el resto del script) y el eval no puede seguir: se exige que termine en
# `fi` y que tenga exactamente un `fi` en columna 0.
N_FI=$(grep -c '^fi$' <<<"$BLOQUE")
ULTIMA_LINEA=$(printf '%s\n' "$BLOQUE" | tail -1)
if [ -z "$BLOQUE" ] || ! grep -q 'f3_decidir' <<<"$BLOQUE"; then
  mal "no se pudo extraer el bloque F3 (¿ya no decide con f3_decidir?)"
elif [ "$ULTIMA_LINEA" != "fi" ] || [ "$N_FI" -ne 1 ]; then
  mal "bloque F3 mal extraído: debe terminar en 'fi' y tener exactamente un 'fi' en columna 0; obtuve última línea '$ULTIMA_LINEA' y $N_FI 'fi' en columna 0 — no se ejecuta el bloque"
else
  # Corre el bloque extraído con stubs de consultar_version, version_es_mayor y
  # run_node (el script real no se ejecuta: hace commit y push). Raíz falsa
  # para que cli-prueba tenga receta ('abc' -> $SHA_ABC). S_* = escenario.
  correr_bloque() {
    (
      set -u -o pipefail
      export STUB_INSPECT_FAIL="${S_INSPECT_FAIL:-0}" STUB_SIN_ETIQUETA="${S_SIN_ETIQUETA:-0}" \
             STUB_ETIQUETA="${S_ETIQUETA:-}" STUB_VERSION="${S_VERSION:-}" STUB_BUILD_FAIL="${S_BUILD_FAIL:-0}"
      RAIZ="$FAKE"
      DIARIOS=("${S_CLI:-cli-prueba}"); F3_SEMANALES=(); HACER_SEMANAL=0; FALLOS=0
      consultar_version() { echo "${S_V_BD:-}"; }
      version_es_mayor() { echo "version_es_mayor $1 $2" >> "$STUB_LOG"; [ "${S_MAYOR:-no}" = "si" ]; }
      run_node() { echo "run_node $*" >> "$STUB_LOG"; }
      eval "$BLOQUE"
      echo "RESULTADO FALLOS=$FALLOS F3_ESTADO=$F3_ESTADO"
    )
  }
  # $1 nombre; $2 palabra esperada; $3 VERSION del build ('-' = sin build);
  # $4 FALLOS esperado; $5 introspección (si|no); $6 comparación de versión (si|no)
  espera_bloque() {
    local got rc nbuild ver nrun f ncmp
    got=$(correr_bloque 2>/dev/null); rc=$?
    nbuild=$(grep -c '^build |' "$STUB_LOG")
    ver=$(sed -n 's/.*| --build-arg | VERSION=\([^|]*\) |.*/\1/p' "$STUB_LOG" | head -1)
    nrun=$(grep -c "^run_node src/f3/sandbox_introspeccion.ts ${S_CLI:-cli-prueba}\$" "$STUB_LOG")
    ncmp=$(grep -c '^version_es_mayor ' "$STUB_LOG")
    f=$(sed -n 's/^RESULTADO FALLOS=\([0-9]*\).*/\1/p' <<<"$got")
    local nbuild_esperado=1; [ "$3" = "-" ] && { nbuild_esperado=0; ver="-"; }
    # 'ninguna' no imprime línea de rebuild; los demás sí, con su palabra.
    if [ $rc -eq 0 ] && { [ "$2" = ninguna ] && ! grep -q 'rebuild \[' <<<"$got" || grep -q "rebuild \[$2\]" <<<"$got"; } \
       && [ "$nbuild" -eq "$nbuild_esperado" ] && [ "$ver" = "$3" ] \
       && [ "$f" = "$4" ] && [ "$nrun" -eq $([ "$5" = si ] && echo 1 || echo 0) ] \
       && [ "$ncmp" -eq $([ "$6" = si ] && echo 1 || echo 0) ]; then
      ok "$1 -> [$2], build @${3}, FALLOS=$4, introspección=$5, compara versión=$6"
    else
      mal "$1: esperaba [$2] build@${3} FALLOS=$4 introspección=$5 comparación=$6; obtuve rc=$rc builds=$nbuild VERSION=$ver FALLOS=$f introspección=$nrun comparaciones=$ncmp"
    fi
  }
  # Receta vigente = etiqueta igual al hash de Dockerfile.cli-prueba.
  VIG=$SHA_ABC
  S_Vacias() { S_INSPECT_FAIL=0; S_SIN_ETIQUETA=0; S_ETIQUETA=; S_VERSION=1.0.0; S_V_BD=1.0.0; S_MAYOR=no; S_BUILD_FAIL=0; }
  S_Vacias; S_INSPECT_FAIL=1; S_V_BD=;  : > "$STUB_LOG"; espera_bloque "imagen ausente, sin versión en BD"      ausente  latest 0 si no
  S_Vacias; S_INSPECT_FAIL=1;           : > "$STUB_LOG"; espera_bloque "imagen ausente, con versión en BD"     ausente  1.0.0 0 si no
  S_Vacias; S_SIN_ETIQUETA=1;           : > "$STUB_LOG"; espera_bloque "imagen sin etiqueta (receta)"          receta   1.0.0 0 si si
  S_Vacias; S_ETIQUETA=receta-vieja;    : > "$STUB_LOG"; espera_bloque "etiqueta distinta del hash (receta)"   receta   1.0.0 0 si si
  S_Vacias; S_ETIQUETA=$VIG; S_VERSION=BROKEN; S_MAYOR=si; : > "$STUB_LOG"; espera_bloque "sandbox ilegible"   ilegible 1.0.0 0 si no
  S_Vacias; S_ETIQUETA=$VIG; S_VERSION=BROKEN; S_V_BD=;     : > "$STUB_LOG"; espera_bloque "ilegible sin BD"    ilegible latest 0 si no
  S_Vacias; S_ETIQUETA=$VIG; S_V_BD=2.0.0; S_MAYOR=si;      : > "$STUB_LOG"; espera_bloque "versión publicada mayor" version 2.0.0 0 si si
  S_Vacias; S_ETIQUETA=$VIG;           : > "$STUB_LOG"; espera_bloque "todo al día"                           ninguna  -      0 si si
  grep -q '^version_es_mayor 1.0.0 1.0.0$' "$STUB_LOG" && ok "compara con version_es_mayor <publicada> <sandbox>" \
    || mal "todo al día: no comparó version_es_mayor 1.0.0 1.0.0"
  S_Vacias; S_SIN_ETIQUETA=1; S_BUILD_FAIL=1; : > "$STUB_LOG"; espera_bloque "build falla (receta)"             receta   1.0.0 1 no si
  # Ronda 2 (dictamen adversarial): `receta` sin versión publicada en BD construye
  # @latest (sin comparación de versión); y un CLI sin Dockerfile dentro del bloque
  # falla sin llamar a docker build y sin introspección (FALLOS=1, se omite ese CLI).
  S_Vacias; S_ETIQUETA=receta-vieja; S_V_BD=;     : > "$STUB_LOG"; espera_bloque "receta (etiqueta distinta) sin versión en BD" receta latest 0 si no
  S_Vacias; S_SIN_ETIQUETA=1; S_CLI=cli-sin-receta; : > "$STUB_LOG"; espera_bloque "Dockerfile inexistente"        receta   -      1 no si
  unset S_CLI
fi

echo "== 8. cableado: vigilancia_diaria.sh carga la biblioteca y no redefine construir()"
grep -q '^source "\$RAIZ/scripts/lib/f3_rebuild.sh"' "$VIGI" && ok "source de f3_rebuild.sh" || mal "vigilancia_diaria.sh no carga scripts/lib/f3_rebuild.sh"
! grep -q '^construir()' "$VIGI" && ok "sin construir() duplicado en el script" || mal "vigilancia_diaria.sh aún define construir()"
bash -n "$VIGI" && ok "bash -n scripts/vigilancia_diaria.sh" || mal "bash -n scripts/vigilancia_diaria.sh"
bash -n "$LIB" && ok "bash -n scripts/lib/f3_rebuild.sh" || mal "bash -n scripts/lib/f3_rebuild.sh"

echo "== fin: $FALLOS fallos"
[ "$FALLOS" -eq 0 ]
