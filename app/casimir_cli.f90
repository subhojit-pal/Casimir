program casimir_cli
  use constants, only : dp, pi
  use io_config, only : simulation_config, read_config
  use dielectric_table, only : dielectric_dataset, read_dielectric_dataset
  use casimir_model, only : casimir_result, evaluate_case
  implicit none

  type(simulation_config) :: cfg
  type(dielectric_dataset) :: data
  type(casimir_result) :: res
  character(len=1024) :: config_path
  call get_command_argument(1, config_path)
  if (len_trim(config_path) == 0) then
    write(*, '(a)') "Usage: ./casimir_solver path/to/input.nml"
    stop 1
  end if

  call read_config(trim(config_path), cfg)
  call read_dielectric_dataset(cfg%dielectric_table, data)
  res = evaluate_case(cfg, data)

  write(*, '(a)') "Casimir-Lifshitz result for anisotropic plates"
  write(*, '(a,1x,es14.6)') "Free energy density [J/m^2]:", res%free_energy_j_m2
  write(*, '(a,1x,es14.6)') "Force density / pressure [N/m^2]:", res%force_n_m2
  write(*, '(a,1x,es14.6)') "Torque density [J/m^2/rad]:", res%torque_j_m2_rad
  write(*, '(a,1x,f10.4)') "Plate 2 twist angle [deg]:", cfg%plate2_twist_deg
  write(*, '(a,1x,f10.4)') "Plate 2 twist angle [rad]:", cfg%plate2_twist_rad()
  write(*, '(a,1x,i0)') "Imaginary-frequency samples:", data%nfreq
  write(*, '(a,1x,es14.6)') "Torque density [J/m^2/deg]:", res%torque_j_m2_rad * pi / 180.0_dp
  if (data%skipped_nonpositive > 0) then
    write(*, '(a,1x,i0,a)') "Skipped zero/nonpositive-frequency rows:", data%skipped_nonpositive, &
      " (n=0 limit not regularized in this version)"
  end if
end program casimir_cli
