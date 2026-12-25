# Página OMEN con NPU: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Página "OMEN" en Monitor del sistema con cada componente por separado, incluida la NPU.

**Architecture:** Un complemento de ksystemstats en C++ lee `gpu_metrics` de la gráfica AMD y publica `npu/npu0/usage`. Una página `.page` usa ese sensor y los nativos. `scripts/monitor.sh` compila, instala y quita ambos.

**Tech Stack:** C++/Qt 6, libksysguard 6.8, CMake con extra-cmake-modules, bash (`scripts/lib.sh`).

**Spec:** docs/superpowers/specs/2026-12-25-monitor-omen-design.md

## Global Constraints
- Plasma 6.8. No tocar ni borrar las páginas actuales. Sin paneles ni aplicaciones aparte.
- Fuente: `gpu_metrics` v3.0, 264 bytes; 8 × u16 little-endian `average_ipu_activity` en el byte 46, en %.
- Si la versión o el tamaño no coinciden, el sensor no se publica.
- No leer nada que despierte la NPU.
- El complemento no depende de XRT (XRT solo sirvió para verificar; no se instala ni cambia nada de él).

## Review Focus
- Valor 0xFFFF (no disponible): se ignora esa columna; no aparece 65535 %.
- La tarjeta AMD cambia de `card1` a `card0`: se busca por fabricante 0x1002, no por número.
- Tras actualizar Plasma el complemento no carga: `monitor.sh` se puede repetir y recompila.
- `--quitar` sin haber instalado: termina sin error.
- Otro equipo sin `gpu_metrics` v3.0: el script avisa y no instala.

---

### Task 1: Lector de actividad y sensor
**Files:** Create `monitor/npu/{npumetrics.h,npuplugin.cpp,metadata.json,CMakeLists.txt,test_npumetrics.cpp}`
**Interfaces:** Produces `std::optional<int> npuActivity(const unsigned char *data, std::size_t size)` (máximo de las columnas válidas) y el sensor `npu/npu0/usage` (unidad %, 0–100).

- [ ] Instalar herramientas: `sudo pacman -S --needed cmake extra-cmake-modules` (lo ejecuta el usuario).
- [ ] Escribir las pruebas con búferes de 264 bytes (cabecera `u16 264, u8 3, u8 0`): columnas a 95 → 95; {0,54,80,0…} → 80; una a 0xFFFF y otra a 10 → 10; las ocho 0xFFFF → `nullopt`; formato 2 → `nullopt`; tamaño 120 → `nullopt`.
- [ ] `g++ -std=c++20 monitor/npu/test_npumetrics.cpp -o /tmp/t && /tmp/t` (usar `$CLAUDE_JOB_DIR/tmp`): falla por no existir `npumetrics.h`.
- [ ] Implementar `npuActivity` y repetir: pasa.
- [ ] Implementar `NpuPlugin : KSysGuard::SensorPlugin` (`providerName()` = "npu", `update()` lee el `gpu_metrics` de la tarjeta con `vendor` 0x1002; sin lectura válida no crea el contenedor), registrado con `K_PLUGIN_CLASS_WITH_JSON`, instalado en `${KDE_INSTALL_PLUGINDIR}/ksystemstats`.
- [ ] `cmake -S monitor/npu -B <temporal> -DCMAKE_INSTALL_PREFIX=/usr && cmake --build <temporal>`: compila sin errores.
- [ ] Commit.

### Task 2: Página e instalación
**Files:** Create `monitor/omen.page`, `scripts/monitor.sh`
**Interfaces:** Consumes `npu/npu0/usage`. Produces `./install.sh monitor` y `./scripts/monitor.sh --quitar`.

- [ ] `omen.page` con `Title=OMEN` y la estructura de filas y columnas de `~/.local/share/plasma-systemmonitor/overview.page`. Secciones: CPU (`cpu/all/{usage,averageTemperature,averageFrequency}`), NPU (`npu/npu0/usage`), RTX 5070 y Radeon 880M (`gpu/gpu0/…`, `gpu/gpu1/…`: `usage,temperature,power,coreFrequency,usedVram,totalVram`), Ventiladores (`lmsensors/hp-isa-0000/fan1`, `fan2`), RAM, disco y red.
- [ ] `monitor.sh`: compila en `mktemp -d`, instala con sudo, copia la página a `~/.local/share/plasma-systemmonitor/`, reinicia `plasma-ksystemstats.service`; `--quitar` borra solo el `.so` y `omen.page`. Usa `paso`, `pedir_sudo`, `paquetes` de `lib.sh`.
- [ ] `bash -n scripts/monitor.sh`, luego `./install.sh monitor`: "Todo correcto".
- [ ] `busctl --user call org.kde.ksystemstats1 /org/kde/ksystemstats1 org.kde.ksystemstats1 allSensors` incluye `npu/npu0/usage`.
- [ ] Con carga en la NPU (FastFlowLM temporal) el sensor sube; en reposo marca 0 y `runtime_status` sigue `suspended`.
- [ ] El usuario abre la página OMEN y confirma que se ve bien.
- [ ] `--quitar` elimina ambos y repetirlo no falla; reinstalar.
- [ ] Commit.
