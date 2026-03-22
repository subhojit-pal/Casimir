cmake_minimum_required(VERSION 3.20)
project(Casimir VERSION 0.1.0 LANGUAGES Fortran)

include(CTest)

set(CMAKE_INSTALL_PREFIX "${CMAKE_SOURCE_DIR}" CACHE PATH "Install path prefix" FORCE)

set(CMAKE_Fortran_STANDARD 2018)
set(CMAKE_Fortran_STANDARD_REQUIRED ON)
set(CMAKE_Fortran_MODULE_DIRECTORY ${CMAKE_BINARY_DIR}/modules)

option(CASIMIR_ENABLE_OPENMP "Enable OpenMP support" OFF)
option(CASIMIR_ENABLE_BLAS "Enable BLAS support" OFF)
option(CASIMIR_ENABLE_LAPACK "Enable LAPACK support" OFF)
option(CASIMIR_ENABLE_FFTW "Enable FFTW support" OFF)
option(CASIMIR_ENABLE_MPI "Enable MPI support" OFF)

set(CASIMIR_USE_OPENMP_BOOL ".false.")
set(CASIMIR_USE_BLAS_BOOL ".false.")
set(CASIMIR_USE_LAPACK_BOOL ".false.")
set(CASIMIR_USE_FFTW_BOOL ".false.")
set(CASIMIR_USE_MPI_BOOL ".false.")

set(CASIMIR_OPENMP_STATUS "OFF")
set(CASIMIR_BLAS_STATUS "OFF")
set(CASIMIR_LAPACK_STATUS "OFF")
set(CASIMIR_FFTW_STATUS "OFF")
set(CASIMIR_MPI_STATUS "OFF")

if(CMAKE_Fortran_COMPILER_ID MATCHES "GNU")
  add_compile_options(-O2 -Wall -Wextra -pedantic)
endif()

set(CASIMIR_TWISTED_SAMPLE_INPUT ${CMAKE_SOURCE_DIR}/examples/sample_input.inp)
set(CASIMIR_DRUDE_SAMPLE_INPUT ${CMAKE_SOURCE_DIR}/examples/drude_plasma_input.inp)
set(CASIMIR_TWISTED_SMOKE_OUTPUT ${CMAKE_BINARY_DIR}/smoke_twisted.out)
set(CASIMIR_DRUDE_SMOKE_OUTPUT ${CMAKE_BINARY_DIR}/smoke_drude_plasma.out)

add_custom_target(casimir_preflight
  COMMAND ${CMAKE_COMMAND}
    -Dcasimir_source_dir=${CMAKE_SOURCE_DIR}
    -Dcasimir_binary_dir=${CMAKE_BINARY_DIR}
    -Dcasimir_fortran_compiler=${CMAKE_Fortran_COMPILER}
    -Dcasimir_fortran_compiler_id=${CMAKE_Fortran_COMPILER_ID}
    -Dcasimir_generator=${CMAKE_GENERATOR}
    -Dcasimir_enable_openmp=${CASIMIR_ENABLE_OPENMP}
    -Dcasimir_enable_blas=${CASIMIR_ENABLE_BLAS}
    -Dcasimir_enable_lapack=${CASIMIR_ENABLE_LAPACK}
    -Dcasimir_enable_fftw=${CASIMIR_ENABLE_FFTW}
    -Dcasimir_enable_mpi=${CASIMIR_ENABLE_MPI}
    -P ${CMAKE_SOURCE_DIR}/cmake/Preflight.cmake
  USES_TERMINAL
  VERBATIM
)

if(CASIMIR_ENABLE_OPENMP)
  find_package(OpenMP REQUIRED COMPONENTS Fortran)
  set(CASIMIR_USE_OPENMP_BOOL ".true.")
  set(CASIMIR_OPENMP_STATUS "ON")
endif()

if(CASIMIR_ENABLE_BLAS)
  find_package(BLAS REQUIRED)
  set(CASIMIR_USE_BLAS_BOOL ".true.")
  set(CASIMIR_BLAS_STATUS "ON")
endif()

if(CASIMIR_ENABLE_LAPACK)
  find_package(LAPACK REQUIRED)
  set(CASIMIR_USE_LAPACK_BOOL ".true.")
  set(CASIMIR_LAPACK_STATUS "ON")
endif()

if(CASIMIR_ENABLE_MPI)
  find_package(MPI REQUIRED COMPONENTS Fortran)
  set(CASIMIR_USE_MPI_BOOL ".true.")
  set(CASIMIR_MPI_STATUS "ON")
endif()

if(CASIMIR_ENABLE_FFTW)
  find_package(PkgConfig QUIET)
  if(PkgConfig_FOUND)
    pkg_check_modules(FFTW3 QUIET IMPORTED_TARGET fftw3)
  endif()

  if(TARGET PkgConfig::FFTW3)
    set(CASIMIR_FFTW_TARGET PkgConfig::FFTW3)
  else()
    find_path(FFTW3_INCLUDE_DIR NAMES fftw3.f03 fftw3.h)
    find_library(FFTW3_LIBRARY NAMES fftw3)
    if(NOT FFTW3_LIBRARY)
      message(FATAL_ERROR "CASIMIR_ENABLE_FFTW=ON but FFTW3 was not found. Install FFTW3 or set FFTW3_LIBRARY/FFTW3_INCLUDE_DIR.")
    endif()
    add_library(casimir_fftw3 UNKNOWN IMPORTED)
    set_target_properties(casimir_fftw3 PROPERTIES IMPORTED_LOCATION "${FFTW3_LIBRARY}")
    if(FFTW3_INCLUDE_DIR)
      set_target_properties(casimir_fftw3 PROPERTIES INTERFACE_INCLUDE_DIRECTORIES "${FFTW3_INCLUDE_DIR}")
    endif()
    set(CASIMIR_FFTW_TARGET casimir_fftw3)
  endif()

  set(CASIMIR_USE_FFTW_BOOL ".true.")
  set(CASIMIR_FFTW_STATUS "ON")
endif()

message(STATUS "Casimir optional backends: OpenMP=${CASIMIR_OPENMP_STATUS} BLAS=${CASIMIR_BLAS_STATUS} LAPACK=${CASIMIR_LAPACK_STATUS} FFTW=${CASIMIR_FFTW_STATUS} MPI=${CASIMIR_MPI_STATUS}")

file(MAKE_DIRECTORY ${CMAKE_BINARY_DIR}/generated)
configure_file(
  ${CMAKE_SOURCE_DIR}/src/base/build_features.f90.in
  ${CMAKE_BINARY_DIR}/generated/build_features.f90
  @ONLY
)

add_executable(casimir
  src/core/constants.f90
  src/base/observables.f90
  ${CMAKE_BINARY_DIR}/generated/build_features.f90
  src/io/input_schema.f90
  src/io/config_input.f90
  src/io/dielectric_table.f90
  src/io/casimir_energy_writer.f90
  src/physics/common/support.f90
  src/base/messages_casimir.f90
  src/core/linear_algebra.f90
  src/physics/twisted_plates/model.f90
  src/physics/drude_plasma/controversy.f90
  src/physics/registry.f90
  app/main.f90
)

add_dependencies(casimir casimir_preflight)

target_include_directories(casimir PRIVATE ${CMAKE_Fortran_MODULE_DIRECTORY} ${CMAKE_BINARY_DIR}/generated)
set_target_properties(casimir PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY ${CMAKE_SOURCE_DIR}
)

if(CASIMIR_ENABLE_OPENMP)
  target_link_libraries(casimir PRIVATE OpenMP::OpenMP_Fortran)
endif()

if(CASIMIR_ENABLE_BLAS)
  target_link_libraries(casimir PRIVATE BLAS::BLAS)
endif()

if(CASIMIR_ENABLE_LAPACK)
  target_link_libraries(casimir PRIVATE LAPACK::LAPACK)
endif()

if(CASIMIR_ENABLE_MPI)
  target_link_libraries(casimir PRIVATE MPI::MPI_Fortran)
endif()

if(CASIMIR_ENABLE_FFTW)
  target_link_libraries(casimir PRIVATE ${CASIMIR_FFTW_TARGET})
endif()

if(BUILD_TESTING)
  add_test(
    NAME casimir_twisted_smoke
    COMMAND ${CMAKE_COMMAND}
      -Dcasimir_executable=$<TARGET_FILE:casimir>
      -Dinput_file=${CASIMIR_TWISTED_SAMPLE_INPUT}
      -Doutput_file=${CASIMIR_TWISTED_SMOKE_OUTPUT}
      -P ${CMAKE_SOURCE_DIR}/cmake/RunSmokeTest.cmake
  )
  add_test(
    NAME casimir_drude_plasma_smoke
    COMMAND ${CMAKE_COMMAND}
      -Dcasimir_executable=$<TARGET_FILE:casimir>
      -Dinput_file=${CASIMIR_DRUDE_SAMPLE_INPUT}
      -Doutput_file=${CASIMIR_DRUDE_SMOKE_OUTPUT}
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
