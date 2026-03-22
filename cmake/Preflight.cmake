message(STATUS "[buildbot] Stage 1/3 | preflight")

if(NOT DEFINED casimir_source_dir OR casimir_source_dir STREQUAL "")
  message(FATAL_ERROR "[buildbot] Missing casimir_source_dir")
endif()

if(NOT DEFINED casimir_binary_dir OR casimir_binary_dir STREQUAL "")
  message(FATAL_ERROR "[buildbot] Missing casimir_binary_dir")
endif()

if(NOT DEFINED casimir_fortran_compiler OR casimir_fortran_compiler STREQUAL "")
  message(FATAL_ERROR "[buildbot] No Fortran compiler configured")
endif()

set(required_paths
  "${casimir_source_dir}/app/main.f90"
  "${casimir_source_dir}/src/base/observables.f90"
  "${casimir_source_dir}/src/base/messages_casimir.f90"
  "${casimir_source_dir}/src/base/build_features.f90.in"
  "${casimir_source_dir}/src/core/constants.f90"
  "${casimir_source_dir}/src/core/linear_algebra.f90"
  "${casimir_source_dir}/src/io/input_schema.f90"
  "${casimir_source_dir}/src/io/config_input.f90"
  "${casimir_source_dir}/src/io/dielectric_table.f90"
  "${casimir_source_dir}/src/io/casimir_energy_writer.f90"
  "${casimir_source_dir}/src/physics/common/support.f90"
  "${casimir_source_dir}/src/physics/registry.f90"
  "${casimir_source_dir}/src/physics/twisted_plates/model.f90"
  "${casimir_source_dir}/src/physics/drude_plasma/controversy.f90"
  "${casimir_source_dir}/examples/sample_input.inp"
  "${casimir_source_dir}/examples/drude_plasma_input.inp"
  "${casimir_source_dir}/examples/sample_dielectrics.dat"
)

foreach(required_path IN LISTS required_paths)
  if(NOT EXISTS "${required_path}")
    message(FATAL_ERROR "[buildbot] Missing required file: ${required_path}")
  endif()
endforeach()

file(MAKE_DIRECTORY "${casimir_binary_dir}")

message(STATUS "[buildbot] Source tree: ${casimir_source_dir}")
message(STATUS "[buildbot] Build tree : ${casimir_binary_dir}")
message(STATUS "[buildbot] Compiler   : ${casimir_fortran_compiler}")
if(DEFINED casimir_fortran_compiler_id AND NOT casimir_fortran_compiler_id STREQUAL "")
  message(STATUS "[buildbot] Compiler ID: ${casimir_fortran_compiler_id}")
endif()
if(DEFINED casimir_generator AND NOT casimir_generator STREQUAL "")
  message(STATUS "[buildbot] Generator  : ${casimir_generator}")
endif()
message(STATUS "[buildbot] Sample deck: ${casimir_source_dir}/examples/sample_input.inp")
message(STATUS "[buildbot] Physics    : twisted_plates + drude_plasma")
message(STATUS "[buildbot] Features   : OpenMP=${casimir_enable_openmp} BLAS=${casimir_enable_blas} LAPACK=${casimir_enable_lapack} FFTW=${casimir_enable_fftw} MPI=${casimir_enable_mpi}")
message(STATUS "[buildbot] Status     : PASS")
