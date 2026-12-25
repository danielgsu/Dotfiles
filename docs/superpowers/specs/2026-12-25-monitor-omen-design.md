# Página "OMEN" en Monitor del sistema, con NPU

## Intención
La vista actual junta las dos gráficas y no muestra la NPU. Se quiere ver cada
componente por separado en Monitor del sistema de KDE.

## Objetivos
- Página nueva "OMEN": CPU, NPU, RTX 5070, Radeon 880M, ventiladores y RAM/disco/red.
- Cada gráfica con uso, temperatura, vatios, frecuencia y memoria de vídeo.
- Sensor de actividad de la NPU visible en Monitor del sistema.
- `./install.sh monitor` lo instala en este equipo y se puede quitar.

## No objetivos
- No tocar ni borrar las páginas actuales.
- Nada de paneles o aplicaciones aparte.
- Potencia o temperatura de la NPU.

## Restricciones
- Plasma 6.8; KDE no tiene sensores de NPU.
- Fuente: `gpu_metrics` v3.0 de la gráfica AMD (`average_ipu_activity`, 8 columnas).
  Si la versión o el tamaño no coinciden, el sensor no se publica.
- El complemento puede necesitar recompilarse al actualizar Plasma.

## Enfoques
1. **Página + complemento de ksystemstats en C++ (elegido):** todo en Monitor del
   sistema; hay que compilar y mantener.
2. Solo la página: sin mantenimiento, pero sin NPU.
3. Panel propio: diseño libre, más trabajo y otra aplicación.

## Comprobación previa
Instalar `xrt` y `xrt-plugin-amdxdna`, cargar la NPU y confirmar que la actividad
sube. Si no sube, parar y avisar antes de programar el complemento.

## A criterio de quien lo construya
Disposición exacta, tipo de gráfico, y cómo resumir las 8 columnas (propuesta: la
más alta). Evitar que la página mantenga despierta la NPU.
