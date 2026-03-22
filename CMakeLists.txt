cmake_minimum_required(VERSION 3.20)
project(Casimir VERSION 0.1.0 LANGUAGES Fortran)

include(CTest)

set(CMAKE_INSTALL_PREFIX "${CMAKE_SOURCE_DIR}" CACHE PATH "Install path prefix" FORCE)

set(CMAKE_Fortran_STANDARD 2018)
set(CMAKE_Fortran_STANDARD_REQUIRED ON)
set(CMAKE_Fortran_MODULE_DIRECTORY ${CMAKE_BINARY_DIR}/modules)

if(CMAKE_Fortran_COMPILER_ID MATCHES "GNU")
  add_compile_options(-O2 -Wall -Wextra -pedantic)
endif()

set(CASIMIR_SAMPLE_INPUT ${CMAKE_SOURCE_DIR}/examples/sample_input.inp)
set(CASIMIR_SMOKE_OUTPUT ${CMAKE_BINARY_DIR}/smoke.out)

add_custom_target(casimir_preflight
  COMMAND ${CMAKE_COMMAND}
    -Dcasimir_source_dir=${CMAKE_SOURCE_DIR}
    -Dcasimir_binary_dir=${CMAKE_BINARY_DIR}
    -Dcasimir_fortran_compiler=${CMAKE_Fortran_COMPILER}
    -Dcasimir_fortran_compiler_id=${CMAKE_Fortran_COMPILER_ID}
    -Dcasimir_generator=${CMAKE_GENERATOR}
    -P ${CMAKE_SOURCE_DIR}/cmake/Preflight.cmake
  USES_TERMINAL
  VERBATIM
)

add_executable(casimir
  src/core/constants.f90
  src/core/linear_algebra.f90
  src/base/observables.f90
  src/io/input_schema.f90
  src/io/config_input.f90
  src/io/dielectric_table.f90
  src/physics/twisted_plates/model.f90
  src/physics/registry.f90
  src/base/runtime_output.f90
  app/main.f90
)

add_dependencies(casimir casimir_preflight)

target_include_directories(casimir PRIVATE ${CMAKE_Fortran_MODULE_DIRECTORY})
set_target_properties(casimir PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY ${CMAKE_SOURCE_DIR}
)

if(BUILD_TESTING)
  add_test(
    NAME casimir_smoke
    COMMAND ${CMAKE_COMMAND}
      -Dcasimir_executable=$<TARGET_FILE:casimir>
      -Dinput_file=${CASIMIR_SAMPLE_INPUT}
      -Doutput_file=${CASIMIR_SMOKE_OUTPUT}
      -P ${CMAKE_SOURCE_DIR}/cmake/RunSmokeTest.cmake
  )
endif()

add_custom_target(buildbot
  COMMAND ${CMAKE_COMMAND} -E cmake_echo_color --blue "[buildbot] Stage 2/3 | build"
  COMMAND ${CMAKE_COMMAND} -E cmake_echo_color --blue "[buildbot] Running CTest smoke pipeline"
  COMMAND ${CMAKE_CTEST_COMMAND} --output-on-failure
  COMMAND ${CMAKE_COMMAND} -E cmake_echo_color --green "[buildbot] Pipeline status: PASS"
  DEPENDS casimir
  USES_TERMINAL
  VERBATIM
)

install(TARGETS casimir RUNTIME DESTINATION bin)

add_custom_command(TARGET casimir POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E cmake_echo_color --blue
    "Casimir is built in the folder: ${CMAKE_SOURCE_DIR}"
  COMMAND ${CMAKE_COMMAND} -E cmake_echo_color --green
    "Executable: ${CMAKE_SOURCE_DIR}/casimir"
  VERBATIM
)
