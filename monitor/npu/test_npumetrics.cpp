#include "npumetrics.h"
#include <array>
#include <cstdio>

using Buf = std::array<unsigned char, 264>;

static Buf metrics(std::array<unsigned, 8> cols, unsigned char format = 3)
{
    Buf b{};
    b[0] = 264 & 0xff;
    b[1] = 264 >> 8;
    b[2] = format;
    for (int i = 0; i < 8; ++i) {
        b[46 + 2 * i] = cols[i] & 0xff;
        b[47 + 2 * i] = cols[i] >> 8;
    }
    return b;
}

static int fails = 0;
static void check(const char *name, std::optional<int> got, std::optional<int> want)
{
    if (got != want) {
        ++fails;
        std::printf("FALLA %s: %d, esperaba %d\n", name, got.value_or(-1), want.value_or(-1));
    }
}
static std::optional<int> read(const Buf &b, std::size_t n = 264) { return npuActivity(b.data(), n); }

int main()
{
    constexpr unsigned NA = 0xffff;
    check("todas a 95", read(metrics({95, 95, 95, 95, 95, 95, 95, 95})), 95);
    check("la mas alta", read(metrics({0, 54, 80, 0, 0, 0, 0, 0})), 80);
    check("ignora 0xFFFF", read(metrics({NA, 10, 0, 0, 0, 0, 0, 0})), 10);
    check("todas 0xFFFF", read(metrics({NA, NA, NA, NA, NA, NA, NA, NA})), std::nullopt);
    check("formato 2", read(metrics({1, 1, 1, 1, 1, 1, 1, 1}, 2)), std::nullopt);
    check("tamano 120", read(metrics({1, 1, 1, 1, 1, 1, 1, 1}), 120), std::nullopt);
    std::printf("%d fallos de 6\n", fails);
    return fails ? 1 : 0;
}
