module casimir_physics_registry
  use, intrinsic :: iso_fortran_env, only : error_unit
  use casimir_base_observables, only : casimir_observables
  use casimir_io_config, only : simulation_config
  use casimir_io_dielectric_table, only : dielectric_dataset
  use casimir_io_input_schema, only : supported_physics_models
  use casimir_physics_drude_plasma, only : evaluate_drude_plasma
  use casimir_physics_twisted_plates, only : evaluate_twisted_plates
  implicit none
  private

  public :: evaluate_physics

contains

  function evaluate_physics(cfg, data) result(res)
    type(simulation_config), intent(in) :: cfg
    type(dielectric_dataset), intent(in), optional :: data
    type(casimir_observables) :: res

    select case (trim(cfg%physics_model))
    case ('twisted_plates')
      if (.not. present(data)) then
        write(error_unit, '(a)') 'Physics model twisted_plates requires a dielectric dataset.'
        error stop 1
      end if
      res = evaluate_twisted_plates(cfg, data)
    case ('drude_plasma')
      res = evaluate_drude_plasma(cfg)
    case default
      write(error_unit, '(a)') 'Physics model is not registered. Available models: ' // supported_physics_models()
      error stop 1
    end select
  end function evaluate_physics

end module casimir_physics_registry
