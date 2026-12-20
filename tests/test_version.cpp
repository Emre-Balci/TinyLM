#include <cstring>

#include "test_framework.hpp"
#include "tlm/core.hpp"

#define TLM_TEST_STRINGIFY_(value) #value
#define TLM_TEST_STRINGIFY(value) TLM_TEST_STRINGIFY_(value)

TEST_CASE(version_macros_agree) {
    // Compile-time facts: a CHECK on a constant is MSVC C4127.
    static_assert(TLM_VERSION_MAJOR >= 0, "the major version is not negative");
    static_assert(TLM_VERSION_MINOR >= 0, "the minor version is not negative");
    static_assert(TLM_VERSION_PATCH >= 0, "the patch version is not negative");

    const char* const expected = TLM_TEST_STRINGIFY(TLM_VERSION_MAJOR) "." TLM_TEST_STRINGIFY(TLM_VERSION_MINOR) "."
        TLM_TEST_STRINGIFY(TLM_VERSION_PATCH);
    CHECK(std::strcmp(TLM_VERSION_STRING, expected) == 0);
}

TEST_CASE(library_reports_the_version_it_was_built_with) {
    CHECK(std::strcmp(tlm::version(), TLM_VERSION_STRING) == 0);
}
