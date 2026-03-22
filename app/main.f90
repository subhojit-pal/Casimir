program casimir_main
  use casimir_base_observables, only : casimir_observables
  use casimir_base_messages_casimir, only : print_casimir_banner, print_casimir_missing_input_error, print_casimir_results
  use casimir_io_config, only : simulation_config, read_config
  use casimir_io_dielectric_table, only : dielectric_dataset, read_dielectric_dataset
  use casimir_io_casimir_energy_writer, only : write_casimir_energy_outputs
  use casimir_physics_registry, only : evaluate_physics
  implicit none

  type(simulation_config) :: cfg
  type(dielectric_dataset) :: data
  type(casimir_observables) :: res
  character(len=1024) :: config_path
  character(len=1024) :: executable_path
  logical :: exists

  call get_command_argument(0, executable_path)
  if (len_trim(executable_path) == 0) executable_path = 'casimir'

  call get_command_argument(1, config_path)
  if (len_trim(config_path) == 0) config_path = 'inp'

  call print_casimir_banner(trim(executable_path), trim(config_path))

  inquire(file=trim(config_path), exist=exists)
  if (.not. exists) then
    call print_casimir_missing_input_error(trim(executable_path), trim(config_path))
    stop 1
  end if

  call read_config(trim(config_path), cfg)

  if (cfg%requires_dielectric_table()) then
    call read_dielectric_dataset(cfg%dielectric_table, data)
    res = evaluate_physics(cfg, data)
    call write_casimir_energy_outputs(cfg, res)
    call print_casimir_results(trim(config_path), cfg, res, data)
  else
    res = evaluate_physics(cfg)
    call write_casimir_energy_outputs(cfg, res)
    call print_casimir_results(trim(config_path), cfg, res)
  end if
end program casimir_main
