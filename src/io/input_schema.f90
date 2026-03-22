module casimir_io_input_schema
  use, intrinsic :: iso_fortran_env, only : error_unit
  implicit none
  private

  character(len=*), parameter, public :: default_physics_model = 'twisted_plates'
  character(len=*), parameter, public :: default_magnetic_response = 'enabled'
  character(len=*), parameter, public :: default_dissipation_model = 'drude'

  public :: canonicalize_physics_model, validate_physics_model, supported_physics_models
  public :: canonicalize_magnetic_response, validate_magnetic_response, supported_magnetic_responses
  public :: canonicalize_dissipation_model, validate_dissipation_model, supported_dissipation_models
  public :: physics_uses_dielectric_table

contains

  function canonicalize_physics_model(raw_value) result(model)
    character(len=*), intent(in) :: raw_value
    character(len=64) :: model
    character(len=:), allocatable :: key

    key = normalize_token(raw_value)

    select case (key)
    case ('', 'default', 'casimir', 'general', 'twistedplate', 'twistedplates', &
          'anisotropicplate', 'anisotropicplates', 'twisteduniaxialplate', 'twisteduniaxialplates')
      model = default_physics_model
    case ('drudeplasma', 'drudeplasmacontroversy', 'metalplates', 'isotropicmetal', 'lifshitzmetal')
      model = 'drude_plasma'
    case default
      model = trim(adjustl(raw_value))
    end select
  end function canonicalize_physics_model

  subroutine validate_physics_model(model)
    character(len=*), intent(in) :: model

    select case (trim(model))
    case ('twisted_plates', 'drude_plasma')
      continue
    case default
      call fatal_schema_error('Unsupported PhysicsModel. Available models: ', supported_physics_models())
    end select
  end subroutine validate_physics_model

  function supported_physics_models() result(model_list)
    character(len=:), allocatable :: model_list

    model_list = 'twisted_plates, drude_plasma'
  end function supported_physics_models

  function canonicalize_magnetic_response(raw_value) result(mode)
    character(len=*), intent(in) :: raw_value
    character(len=64) :: mode
    character(len=:), allocatable :: key

    key = normalize_token(raw_value)

    select case (key)
    case ('', 'default', 'on', 'yes', 'true', 'enabled', 'magnetic', 'withmagnetism')
      mode = default_magnetic_response
    case ('off', 'no', 'false', 'disabled', 'nonmagnetic', 'nomagnetism', 'withoutmagnetism')
      mode = 'disabled'
    case default
      mode = trim(adjustl(raw_value))
    end select
  end function canonicalize_magnetic_response

  subroutine validate_magnetic_response(mode)
    character(len=*), intent(in) :: mode

    select case (trim(mode))
    case ('enabled', 'disabled')
      continue
    case default
      call fatal_schema_error('Unsupported MagneticResponse. Available values: ', supported_magnetic_responses())
    end select
  end subroutine validate_magnetic_response

  function supported_magnetic_responses() result(mode_list)
    character(len=:), allocatable :: mode_list

    mode_list = 'enabled, disabled'
  end function supported_magnetic_responses

  function canonicalize_dissipation_model(raw_value) result(model)
    character(len=*), intent(in) :: raw_value
    character(len=64) :: model
    character(len=:), allocatable :: key

    key = normalize_token(raw_value)

    select case (key)
    case ('', 'default', 'drude', 'drudemodel', 'drudeprescription')
      model = default_dissipation_model
    case ('plasma', 'plasmamodel', 'plasmaprescription')
      model = 'plasma'
    case default
      model = trim(adjustl(raw_value))
    end select
  end function canonicalize_dissipation_model

  subroutine validate_dissipation_model(model)
    character(len=*), intent(in) :: model

    select case (trim(model))
    case ('drude', 'plasma')
      continue
    case default
      call fatal_schema_error('Unsupported DissipationModel. Available values: ', supported_dissipation_models())
    end select
  end subroutine validate_dissipation_model

  function supported_dissipation_models() result(model_list)
    character(len=:), allocatable :: model_list

    model_list = 'drude, plasma'
  end function supported_dissipation_models

  logical function physics_uses_dielectric_table(model)
    character(len=*), intent(in) :: model

    select case (trim(canonicalize_physics_model(model)))
    case ('twisted_plates')
      physics_uses_dielectric_table = .true.
    case default
      physics_uses_dielectric_table = .false.
    end select
  end function physics_uses_dielectric_table

  subroutine fatal_schema_error(message, detail)
    character(len=*), intent(in) :: message
    character(len=*), intent(in) :: detail

    write(error_unit, '(a)') trim(message) // trim(detail)
    error stop 1
  end subroutine fatal_schema_error

  function normalize_token(text) result(normalized)
    character(len=*), intent(in) :: text
    character(len=:), allocatable :: normalized
    character(len=:), allocatable :: raw
    integer :: i

    raw = lowercase(trim(text))
    normalized = ''
    do i = 1, len_trim(raw)
      select case (raw(i:i))
      case (' ', achar(9), '_', '-', ':', '/', '"', "'")
        cycle
      case default
        normalized = normalized // raw(i:i)
      end select
    end do
  end function normalize_token

  function lowercase(text) result(lower)
    character(len=*), intent(in) :: text
    character(len=len(text)) :: lower
    integer :: i
    integer :: code

    do i = 1, len(text)
      code = iachar(text(i:i))
      if (code >= iachar('A') .and. code <= iachar('Z')) then
        lower(i:i) = achar(code + 32)
      else
        lower(i:i) = text(i:i)
      end if
    end do
  end function lowercase

end module casimir_io_input_schema
