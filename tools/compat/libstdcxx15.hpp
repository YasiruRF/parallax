// Shims for C++23 library features that libstdc++ 15 lacks but Hyprland 0.56 uses.
// Force-included with -include; remove once the toolchain is gcc 16.
#pragma once
#if defined(__cplusplus) && __cplusplus >= 202002L
#include <algorithm>
#include <ranges>
#if !defined(__cpp_lib_ranges_starts_ends_with)
namespace std::ranges {
    struct __parallax_starts_with_fn {
        template <input_range R1, input_range R2>
        constexpr bool operator()(R1&& a, R2&& b) const {
            auto i = ranges::begin(a); auto ie = ranges::end(a);
            auto j = ranges::begin(b); auto je = ranges::end(b);
            for (; j != je; ++i, ++j)
                if (i == ie || !(*i == *j)) return false;
            return true;
        }
    };
    inline constexpr __parallax_starts_with_fn starts_with{};
}
#endif
#endif
