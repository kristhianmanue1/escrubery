# Vigilancia diaria (T5 — plan de deuda)

`scripts/vigilancia_diaria.sh` corre los pollers de GitHub (diario:
opencode/claude-code/codex-cli; semanal: grok-build/kimi-code/cline/
grok-cli-community — antigravity-cli queda fuera hasta tener `repo_url`),
el poller pasivo de Vulnerable MCP, `evidentia:alertas` y los pollers de
producto: `vigilar_muse_code.py` (changelog docs + SDK npm; muse-code es
binario cerrado sin releases GitHub) y `vigilar_atria.py` (disparadores de
incorporación del proveedor candidato Atria: páginas legales 404→200,
presencia en LiteLLM, hash del landing — ver
`datos/fichas/curaduria/integracion_atria.json`).

**Exit codes:** `0` OK sin alertas · `10` alerta `fix_seguridad`/`breaking_change`
en 24 h (cualquiera, no solo nuevas — no se silencian las no atendidas) ·
`2` infra caída (BD inalcanzable, GitHub, etc.). Estado en `var/vigilancia/estado.json`
(gitignored); logs fechados en `var/vigilancia/logs/`.

**Alertas de operación (2026-08-21):** además de las alertas de changelog, la
corrida emite `ALERTA [introspeccion_omitida] ...` cuando Docker no está
disponible y la introspección F3 se omite (el inventario vivo queda congelado
hasta que Docker vuelva; los comandos degradan por caducidad solos — omisión
honesta por decreto F3-T2, no cambia el exit code). El campo
`f3_introspeccion` de `estado.json` registra `ok | omitida_docker` por corrida.
**Seam de prueba:** `ESCRUBERY_DOCKER_BIN` permite apuntar el binario de Docker
a un stub que falla, para verificar esa rama sin tumbar el Docker real.

## Instalación (launchd — acción del Mediador)

`~/Library/LaunchAgents/com.escrubery.vigilancia.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.escrubery.vigilancia</string>
  <key>ProgramArguments</key><array>
    <string>/bin/bash</string>
    <string>/Users/krisnova/www/aria/escrubery/scripts/vigilancia_diaria.sh</string>
  </array>
  <key>StartCalendarInterval</key><dict><key>Hour</key><integer>9</integer><key>Minute</key><integer>0</integer></dict>
  <key>StandardOutPath</key><string>/Users/krisnova/www/aria/escrubery/var/vigilancia/launchd.out.log</string>
  <key>StandardErrorPath</key><string>/Users/krisnova/www/aria/escrubery/var/vigilancia/launchd.err.log</string>
</dict></plist>
```

```bash
mkdir -p ~/Library/LaunchAgents
# guardar el plist arriba y luego:
launchctl load ~/Library/LaunchAgents/com.escrubery.vigilancia.plist
launchctl start com.escrubery.vigilancia   # corrida manual inmediata
# para desinstalar: launchctl unload ~/Library/LaunchAgents/com.escrubery.vigilancia.plist
```

La métrica "<24 h" solo se declara operativa tras la primera corrida instalada.
Sin token de GitHub (insumo opcional del Mediador): presupuesto conservador
(~4-9 req/día, muy por debajo de 60 req/h).

**Nota (2026-08-17):** el script exporta `PATH` con las ubicaciones estándar de
Homebrew porque launchd arranca con PATH mínimo (`node: command not found` en la
primera corrida instalada). Si node vive en otra ruta, ajustar la línea del PATH.

## Semántica de versiones (F3)

- `cli_productos.version_actual` = **versión publicada** por el maintainer (última release de GitHub; la escribe el poller).
- `cli_comandos.version_confirmada` = versión del binario del sandbox que corroboró el comando (la escribe la introspección).
- `cli_productos.fecha_ultima_version` = fecha de **observación** del sandbox (no fecha de publicación de la release).
- **Reconstrucción (tarjeta docker-refresh, 2026-12-20):** por CLI, la vigilancia
  decide con `f3_decidir` (`scripts/lib/f3_rebuild.sh`, función pura) y reconstruye
  en cuatro casos, en este orden de prioridad:
  1. `ausente` — la imagen `escrubery-sandbox-<cli>` no existe.
  2. `receta` — la imagen no lleva la etiqueta `io.escrubery.receta-sha256`, o
     difiere del sha256 vigente de su `Dockerfile` (la receta cambió desde el
     último build).
  3. `ilegible` — el binario del sandbox no imprime versión con `--version`
     (sandbox roto).
  4. `version` — la versión publicada en BD es semver-Mayor que la del sandbox
     (`version_es_mayor`, fail-closed: nunca hacia abajo; incidente cline
     2026-08-28).
  En los demás casos (`ninguna`) no se reconstruye. `construir` usa `--pull` y
  etiqueta la imagen con el hash de la receta. La `VERSION` del build es la
  publicada en BD, o `latest` si está vacía (entonces no hay comparación de
  versión y el log lo avisa). Cada caso imprime
  `rebuild [<caso>]: <motivo> -> @<VERSION>`; un build que falla suma a `FALLOS`
  y ese día se omite la introspección de ese CLI. Límite conocido: sin
  `--no-cache`, un caso `ilegible` con receta, base y `VERSION` sin cambios
  reutiliza la capa cacheada de `npm install` (se cura cuando cambia alguna).
- **Recetas sin `ARG VERSION` (su contenido no queda fijado):** `grep -L 'ARG VERSION'
  docker/sandbox/Dockerfile.*` lista tres recetas. `Dockerfile.kimi-code` y
  `Dockerfile.grok-cli-community` instalan por `npm install -g <paquete>` sin versión:
  la última que publique npm en el momento del build. `Dockerfile.grok-build` usa el
  instalador del proveedor (`curl -fsSL https://x.ai/build/install | bash`): descarga lo
  que publique en el momento del build. En las tres el build-arg `VERSION` no se consume:
  su contenido no queda fijado por la receta ni por la etiqueta
  `io.escrubery.receta-sha256` (que sólo identifica al Dockerfile), y la línea
  `rebuild [<caso>]: … -> @<VERSION>` no describe la versión del binario. Si además la
  publicada en BD es mayor que la que instala la fuente, el caso `version` reconstruye en
  cada corrida hasta que la fuente la publique. Hoy sólo `kimi-code` está entre los CLIs
  de la vigilancia (diarios y semanales); las dos de grok no se construyen ni ejecutan
  (tarjeta docker-refresh). Fijar estas recetas va en otro ticket.
- **Reconstrucción manual** con la misma función que usa la vigilancia:
  `bash scripts/lib/f3_rebuild.sh construir <cli> [VERSION]` (`VERSION` por
  defecto `latest`; `codex-cli` usa `Dockerfile.codex`). Sale 0 si construye y
  distinto de 0 si falla. Para ver la receta con la que se construyó una imagen:
  `docker image inspect --format '{{index .Config.Labels "io.escrubery.receta-sha256"}}' escrubery-sandbox-<cli>`
  (comparar con `shasum -a 256 docker/sandbox/Dockerfile.<cli>`).
- **Prueba del mecanismo:** `bash scripts/tests/test_f3_rebuild.sh` (stub de
  docker; no toca el Docker real ni la BD).
- La capa de `npm install` sólo se re-ejecuta cuando cambia la receta, la base
  (`--pull`) o `VERSION`.
