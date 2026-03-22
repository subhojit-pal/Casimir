cmake_minimum_required(VERSION 3.20)
project(Casimir VERSION 0.1.0 LANGUAGES Fortran)

set(CMAKE_INSTALL_PREFIX "${CMAKE_SOURCE_DIR}" CACHE PATH "Install path prefix" FORCE)

set(CMAKE_Fortran_STANDARD 2018)
set(CMAKE_Fortran_STANDARD_REQUIRED ON)
set(CMAKE_Fortran_MODULE_DIRECTORY ${CMAKE_BINARY_DIR}/modules)

if(CMAKE_Fortran_COMPILER_ID MATCHES "GNU")
  add_compile_options(-O2 -Wall -Wextra -pedantic)
endif()

add_executable(casimir
  src/constants.f90
  src/io_config.f90
  src/dielectric_table.f90
  src/linear_algebra.f90
  src/casimir_model.f90
  app/casimir_cli.f90
)

target_include_directories(casimir PRIVATE ${CMAKE_Fortran_MODULE_DIRECTORY})
set_target_properties(casimir PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY ${CMAKE_SOURCE_DIR}
)

install(TARGETS casimir RUNTIME DESTINATION bin)

add_custom_command(TARGET casimir POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E cmake_echo_color --blue
    "Casimir is built in the folder: ${CMAKE_SOURCE_DIR}"
  COMMAND ${CMAKE_COMMAND} -E cmake_echo_color --green
    "Executable: ${CMAKE_SOURCE_DIR}/casimir"
  VERBATIM
)
