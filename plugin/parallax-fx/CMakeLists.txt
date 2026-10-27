cmake_minimum_required(VERSION 3.27)
project(parallax-fx DESCRIPTION "genie minimise and shake-to-find for the parallax desktop" VERSION 0.1)

set(CMAKE_CXX_STANDARD 26)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
file(GLOB_RECURSE SRC "src/*.cpp")
add_library(parallax-fx SHARED ${SRC})

find_package(PkgConfig REQUIRED)
pkg_check_modules(deps REQUIRED IMPORTED_TARGET hyprland libdrm libinput libudev pixman-1 wayland-server xkbcommon)
target_compile_options(parallax-fx PRIVATE -Wall -Wextra -Wno-unused-parameter -Wno-missing-field-initializers)
target_link_libraries(parallax-fx PRIVATE rt PkgConfig::deps)
install(TARGETS parallax-fx)
