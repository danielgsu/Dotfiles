// Actividad de la NPU en gpu_metrics v3.0 de la gráfica AMD (struct gpu_metrics_v3_0 del kernel)
#pragma once
#include <algorithm>
#include <cstddef>
#include <optional>

// Porcentaje de la columna más ocupada, o nada si los datos no son los esperados
inline std::optional<int> npuActivity(const unsigned char *data, std::size_t size)
{
    constexpr std::size_t SIZE = 264, ACTIVITY = 46, COLUMNS = 8;
    const auto u16 = [data](std::size_t at) { return data[at] | data[at + 1] << 8; };

    if (size != SIZE || u16(0) != SIZE || data[2] != 3 || data[3] != 0) {
        return std::nullopt;
    }

    std::optional<int> highest;
    for (std::size_t i = 0; i < COLUMNS; ++i) {
        const int value = u16(ACTIVITY + 2 * i);
        if (value != 0xffff) {
            highest = std::max(highest.value_or(0), std::min(value, 100));
        }
    }
    return highest;
}
