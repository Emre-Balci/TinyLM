# Test sources mirror the groups of include/tlm/<group>/. The harness is common's: its test_main.cpp and
# test_framework.hpp (TEST_CASE, CHECK, REQUIRE), from the tests directory of TLM_COMMON_DIR. From M1 on, the tests
# also read the reference files of testdata/ (written by ref/), through a compile definition TLM_TESTDATA_DIR.
add_executable(tlm_tests
    ${TLM_COMMON_DIR}/tests/test_main.cpp
    test_version.cpp)

target_include_directories(tlm_tests PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${TLM_COMMON_DIR}/tests)
target_link_libraries(tlm_tests PRIVATE tlm::core common::options)

add_test(NAME tlm_tests COMMAND tlm_tests)
