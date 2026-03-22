if(NOT DEFINED casimir_executable OR casimir_executable STREQUAL "")
  message(FATAL_ERROR "[buildbot] Smoke test is missing casimir_executable")
endif()

if(NOT DEFINED input_file OR input_file STREQUAL "")
  message(FATAL_ERROR "[buildbot] Smoke test is missing input_file")
endif()

if(NOT DEFINED output_file OR output_file STREQUAL "")
  message(FATAL_ERROR "[buildbot] Smoke test is missing output_file")
endif()

if(NOT EXISTS "${casimir_executable}")
  message(FATAL_ERROR "[buildbot] Smoke test cannot find executable: ${casimir_executable}")
endif()

if(NOT EXISTS "${input_file}")
  message(FATAL_ERROR "[buildbot] Smoke test cannot find input deck: ${input_file}")
endif()

message(STATUS "[buildbot] Stage 3/3 | smoke test")
get_filename_component(run_directory "${output_file}" DIRECTORY)
set(free_energy_file "${run_directory}/Energy/casimir_free_energy.dat")

execute_process(
  COMMAND "${casimir_executable}" "${input_file}"
  WORKING_DIRECTORY "${run_directory}"
  RESULT_VARIABLE run_status
  OUTPUT_VARIABLE run_output
  ERROR_VARIABLE run_error
)

set(full_output "${run_output}${run_error}")
file(WRITE "${output_file}" "${full_output}")

if(NOT run_status EQUAL 0)
  message(FATAL_ERROR "[buildbot] Smoke test failed with exit code ${run_status}. See ${output_file}")
endif()

string(REGEX MATCH "[Nn][Aa][Nn]" has_nan "${full_output}")
if(has_nan)
  message(FATAL_ERROR "[buildbot] Smoke test output contains NaN. See ${output_file}")
endif()

foreach(required_token IN ITEMS "Physics model" "Free energy" "Pressure" "Torque")
  string(FIND "${full_output}" "${required_token}" token_pos)
  if(token_pos EQUAL -1)
    message(FATAL_ERROR "[buildbot] Smoke test output is missing '${required_token}'. See ${output_file}")
  endif()
endforeach()

if(NOT EXISTS "${free_energy_file}")
  message(FATAL_ERROR "[buildbot] Smoke test did not create ${free_energy_file}")
endif()

message(STATUS "[buildbot] Smoke log   : ${output_file}")
message(STATUS "[buildbot] Free energy : ${free_energy_file}")
message(STATUS "[buildbot] Status      : PASS")
