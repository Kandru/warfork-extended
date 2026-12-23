cmake_minimum_required(VERSION 3.24)
project(we_as_tests LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# Pin the compiler used by the test host. The repository's AS_API headers stay
# the single source of truth for the Warfork API surface.
set(AS_SDK_DIR "" CACHE PATH "Path to an already extracted AngelScript SDK")
if(AS_SDK_DIR)
  set(AS_ROOT "${AS_SDK_DIR}")
else()
  include(FetchContent)
  FetchContent_Declare(
    angelscript
    URL https://github.com/anjo76/angelscript/archive/refs/tags/v2.38.0.tar.gz
    URL_HASH SHA256=2fe485a8d2259fcf3fa76fc7eaa64b1e07628f428a1810b792684310924b61c2
    DOWNLOAD_EXTRACT_TIMESTAMP TRUE
  )
  FetchContent_MakeAvailable(angelscript)
  set(AS_ROOT "${angelscript_SOURCE_DIR}")
endif()

file(GLOB AS_LIBRARY_SOURCES CONFIGURE_DEPENDS
  "${AS_ROOT}/sdk/angelscript/source/*.cpp"
)
add_library(angelscript STATIC ${AS_LIBRARY_SOURCES})
target_include_directories(angelscript PUBLIC
  "${AS_ROOT}/sdk/angelscript/include"
)
target_compile_definitions(angelscript PRIVATE
  ANGELSCRIPT_EXPORT
)
if(NOT WIN32)
  target_link_libraries(angelscript PUBLIC pthread)
endif()

add_executable(we-as-runner
  host/we_as_runner.cpp
  host/script_string.cpp
  "${AS_ROOT}/sdk/add_on/scriptbuilder/scriptbuilder.cpp"
  "${AS_ROOT}/sdk/add_on/scriptarray/scriptarray.cpp"
)
target_include_directories(we-as-runner PRIVATE
  host
  "${AS_ROOT}/sdk/add_on/scriptbuilder"
  "${AS_ROOT}/sdk/add_on/scriptarray"
)
target_link_libraries(we-as-runner PRIVATE angelscript)
if(MSVC)
  target_compile_options(we-as-runner PRIVATE /W4)
else()
  target_compile_options(we-as-runner PRIVATE
    -Wall -Wextra -Wpedantic -Wno-cast-function-type
  )
endif()
