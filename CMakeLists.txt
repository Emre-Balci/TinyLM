cmake_minimum_required(VERSION 3.21)

project(tinylm
    VERSION 0.1.0
    DESCRIPTION "Small, task-specific transformers built from zero in C++17: training, inference, small hardware"
    LANGUAGES CXX)

option(TLM_BUILD_TESTS "Build the unit tests" ${PROJECT_IS_TOP_LEVEL})
option(TLM_WARNINGS_AS_ERRORS "Treat warnings as errors in TinyLM's own code" ${PROJECT_IS_TOP_LEVEL})
option(TLM_ENABLE_CLANG_TIDY "Run clang-tidy on TinyLM's own targets (external/ is not checked)" OFF)
set(TLM_COMMON_DIR "${CMAKE_CURRENT_SOURCE_DIR}/external/common" CACHE PATH
    "Checkout of the common library (the external/common submodule, or a checkout of your own)")

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE RelWithDebInfo CACHE STRING "Build type" FORCE)
endif()

if(MSVC)
    # CMake's default flags turn on exceptions and RTTI (/EHsc /GR); common::options turns both off.
    # Removing the defaults spares cl's warning D9025 about overriding them.
    string(REGEX REPLACE "(^| )/(EHsc|GR)( |$)" " " CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS}")
endif()

# ---- common: the foundation (git submodule) --------------------------------------------------------
if(NOT EXISTS "${TLM_COMMON_DIR}/CMakeLists.txt")
    message(FATAL_ERROR "common is missing at ${TLM_COMMON_DIR}: run `git submodule update --init`, "
                        "or set TLM_COMMON_DIR to a checkout of it")
endif()
# common::options carries the compiler policy (warnings, -Werror, no exceptions or RTTI, no FMA contraction) of
# TinyLM's targets too; COMMON_SANITIZER (see CMakePresets.json) instruments both projects. These are normal
# variables: they configure common without being written to the cache. TinyLM needs no HTTPS client, and
# EXCLUDE_FROM_ALL builds only the parts of common that TinyLM's targets link.
set(COMMON_WARNINGS_AS_ERRORS ${TLM_WARNINGS_AS_ERRORS})
set(COMMON_BUILD_TESTS OFF)
set(COMMON_BUILD_EXAMPLES OFF)
set(COMMON_INSTALL OFF)
set(COMMON_BUILD_NET OFF)
add_subdirectory(${TLM_COMMON_DIR} ${CMAKE_BINARY_DIR}/common EXCLUDE_FROM_ALL)

# After common, so that clang-tidy checks TinyLM's targets only.
if(TLM_ENABLE_CLANG_TIDY)
    find_program(TLM_CLANG_TIDY_EXE NAMES clang-tidy clang-tidy-18 REQUIRED)
    set(CMAKE_CXX_CLANG_TIDY ${TLM_CLANG_TIDY_EXE})
endif()

# ---- tlm-core (tlm::core) -------------------------------------------------------------------------
# The library: everything that trains and runs a model. Headers are grouped by purpose in include/tlm/<group>/,
# sources mirror them in src/<group>/, tests in tests/<group>/; a group starts with its milestone
# (docs/ROADMAP.md, AGENTS.md "Layout"). The version header is generated from the project() version.
configure_file(cmake/version.hpp.in ${CMAKE_CURRENT_BINARY_DIR}/include/tlm/version.hpp @ONLY)
add_library(tlm-core
    src/version.cpp)
add_library(tlm::core ALIAS tlm-core)

target_include_directories(tlm-core
    PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include ${CMAKE_CURRENT_BINARY_DIR}/include
    PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src)
# common-base only (Status, Result, Span, the containers, MappedFile), never common or common-net: tlm-core goes
# wherever common-base goes (Linux on x86-64 and ARM, Windows, Android, macOS, iOS).
target_link_libraries(tlm-core
    PUBLIC common::base
    PRIVATE common::options)

# ---- tests -----------------------------------------------------------------------------------------
if(TLM_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()
