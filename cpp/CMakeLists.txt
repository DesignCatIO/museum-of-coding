cmake_minimum_required(VERSION 3.20)
project(Bench LANGUAGES CXX)

add_library(engine engine.cpp)
target_compile_features(engine PUBLIC cxx_std_20)
target_compile_options(engine PRIVATE -Wall -Wextra -Wpedantic)

include(CTest)
if(BUILD_TESTING)
    add_executable(engine-tests engine_tests.cpp)
    target_link_libraries(engine-tests PRIVATE engine)
    add_test(NAME engine COMMAND engine-tests)
endif()
