module casimir_io_config
  use, intrinsic :: iso_fortran_env, only : error_unit
  use casimir_core_constants, only : dp, pi
  use casimir_io_input_schema, only : default_physics_model, default_magnetic_response, &
    default_dissipation_model, canonicalize_physics_model, validate_physics_model, &
    canonicalize_magnetic_response, validate_magnetic_response, &
    canonicalize_dissipation_model, validate_dissipation_model, physics_uses_dielectric_table
  implicit none
  private

  type, public :: simulation_config
    character(len=64) :: physics_model = default_physics_model
    character(len=64) :: magnetic_response = default_magnetic_response
    character(len=64) :: dissipation_model = default_dissipation_model
    character(len=:), allocatable :: dielectric_table
    character(len=:), allocatable :: output_directory
    real(dp) :: temperature_k = 300.0_dp
    real(dp) :: separation_m = 10.0e-9_dp
    real(dp) :: plate1_twist_deg = 0.0_dp
    real(dp) :: plate2_twist_deg = 30.0_dp
    real(dp) :: mu_fluid = 1.0_dp
    real(dp) :: mu_plate1 = 1.0_dp
    real(dp) :: mu_plate2 = 1.0_dp
    real(dp) :: background_epsilon = 1.0_dp
    real(dp) :: plate1_plasma_freq_rad_s = 1.37e16_dp
    real(dp) :: plate2_plasma_freq_rad_s = 1.37e16_dp
    real(dp) :: plate1_relaxation_rad_s = 5.32e13_dp
    real(dp) :: plate2_relaxation_rad_s = 5.32e13_dp
    integer :: matsubara_terms = 256
    real(dp) :: k_max_factor = 25.0_dp
    integer :: k_steps = 400
    real(dp) :: delta_a_m = 1.0e-11_dp
    real(dp) :: delta_phi_deg = 0.1_dp
  contains
    procedure :: plate1_twist_rad
    procedure :: plate2_twist_rad
    procedure :: delta_phi_rad
    procedure :: magnetism_enabled
    procedure :: effective_mu_fluid
    procedure :: effective_mu_plate1
    procedure :: effective_mu_plate2
    procedure :: requires_dielectric_table
    procedure :: energy_directory_path
    procedure :: casimir_energy_file_path
  end type simulation_config

  public :: read_config

contains

  function plate1_twist_rad(self) result(phi)
    class(simulation_config), intent(in) :: self
    real(dp) :: phi

    phi = self%plate1_twist_deg * pi / 180.0_dp
  end function plate1_twist_rad

  function plate2_twist_rad(self) result(phi)
    class(simulation_config), intent(in) :: self
    real(dp) :: phi

    phi = self%plate2_twist_deg * pi / 180.0_dp
  end function plate2_twist_rad

  function delta_phi_rad(self) result(delta_phi)
    class(simulation_config), intent(in) :: self
    real(dp) :: delta_phi

    delta_phi = self%delta_phi_deg * pi / 180.0_dp
  end function delta_phi_rad

  logical function magnetism_enabled(self)
    class(simulation_config), intent(in) :: self

    magnetism_enabled = trim(self%magnetic_response) == 'enabled'
  end function magnetism_enabled

  function effective_mu_fluid(self) result(mu_value)
    class(simulation_config), intent(in) :: self
    real(dp) :: mu_value

    mu_value = 1.0_dp
    if (self%magnetism_enabled()) mu_value = self%mu_fluid
  end function effective_mu_fluid

  function effective_mu_plate1(self) result(mu_value)
    class(simulation_config), intent(in) :: self
    real(dp) :: mu_value

    mu_value = 1.0_dp
    if (self%magnetism_enabled()) mu_value = self%mu_plate1
  end function effective_mu_plate1

  function effective_mu_plate2(self) result(mu_value)
    class(simulation_config), intent(in) :: self
    real(dp) :: mu_value

    mu_value = 1.0_dp
    if (self%magnetism_enabled()) mu_value = self%mu_plate2
  end function effective_mu_plate2

  logical function requires_dielectric_table(self)
    class(simulation_config), intent(in) :: self

    requires_dielectric_table = physics_uses_dielectric_table(self%physics_model)
  end function requires_dielectric_table


  function energy_directory_path(self) result(path)
    class(simulation_config), intent(in) :: self
    character(len=:), allocatable :: path

    if (allocated(self%output_directory)) then
      path = trim(self%output_directory)
    else
      path = 'Energy'
    end if

    if (len_trim(path) == 0) path = 'Energy'
  end function energy_directory_path

  function casimir_energy_file_path(self) result(path)
    class(simulation_config), intent(in) :: self
    character(len=:), allocatable :: path

    path = join_path(self%energy_directory_path(), 'casimir_free_energy.dat')
  end function casimir_energy_file_path

  subroutine read_config(path, cfg)
    character(len=*), intent(in) :: path
    type(simulation_config), intent(out) :: cfg

    integer :: unit
    integer :: ios
    character(len=1024) :: raw_line
    character(len=:), allocatable :: line
    logical :: in_block
    character(len=:), allocatable :: block_name

    open(newunit=unit, file=path, status='old', action='read', iostat=ios)
    if (ios /= 0) error stop 'Unable to open configuration file.'

    in_block = .false.
    block_name = ''

    do
      read(unit, '(A)', iostat=ios) raw_line
      if (ios /= 0) exit

      line = sanitize_line(raw_line)
      if (len_trim(line) == 0) cycle

      if (starts_with(lowercase(line), '%block')) then
        if (in_block) error stop 'Nested %Block entries are not supported.'
        block_name = adjustl(trim(line(7:)))
        in_block = .true.
        cycle
      end if

      if (starts_with(lowercase(line), '%endblock')) then
        in_block = .false.
        block_name = ''
        cycle
      end if

      if (in_block) then
        call parse_block_line(block_name, line, cfg)
      else
        call parse_assignment(line, cfg)
      end if
    end do

    close(unit)

    cfg%physics_model = canonicalize_physics_model(cfg%physics_model)
    call validate_physics_model(cfg%physics_model)
    cfg%magnetic_response = canonicalize_magnetic_response(cfg%magnetic_response)
    call validate_magnetic_response(cfg%magnetic_response)
    cfg%dissipation_model = canonicalize_dissipation_model(cfg%dissipation_model)
    call validate_dissipation_model(cfg%dissipation_model)

    if (cfg%requires_dielectric_table()) then
      if (.not. allocated(cfg%dielectric_table)) error stop 'DielectricTable must be set for the selected physics model.'
      cfg%dielectric_table = resolve_relative_path(path, cfg%dielectric_table)
    else if (allocated(cfg%dielectric_table)) then
      cfg%dielectric_table = resolve_relative_path(path, cfg%dielectric_table)
    end if

    if (.not. allocated(cfg%output_directory)) then
      cfg%output_directory = 'Energy'
    else if (len_trim(cfg%output_directory) == 0) then
      cfg%output_directory = 'Energy'
    else
      cfg%output_directory = trim(cfg%output_directory)
    end if

    cfg%k_steps = max(20, cfg%k_steps + mod(cfg%k_steps, 2))
    cfg%matsubara_terms = max(1, cfg%matsubara_terms)
    call validate_numeric_controls(cfg)
  end subroutine read_config

  subroutine parse_assignment(line, cfg)
    character(len=*), intent(in) :: line
    type(simulation_config), intent(inout) :: cfg

    integer :: pos
    character(len=:), allocatable :: key
    character(len=:), allocatable :: value

    pos = index(line, '=')
    if (pos <= 0) error stop 'Expected key = value entry in input file.'

    key = normalize_key(adjustl(trim(line(:pos - 1))))
    value = strip_quotes(adjustl(trim(line(pos + 1:))))
    call assign_value(key, value, cfg)
  end subroutine parse_assignment

  subroutine parse_block_line(block_name, line, cfg)
    character(len=*), intent(in) :: block_name
    character(len=*), intent(in) :: line
    type(simulation_config), intent(inout) :: cfg

    character(len=:), allocatable :: block_key
    character(len=:), allocatable :: key
    character(len=:), allocatable :: value
    integer :: split_pos

    block_key = normalize_key(block_name)

    select case (block_key)
    case ('simulation')
      call parse_assignment(line, cfg)
    case ('casimirparameters', 'casimirinput', 'casimirsettings', 'physics')
      split_pos = scan(line, ' ' // achar(9))
      if (split_pos <= 0) error stop 'Expected "key value" entry inside block.'
      key = normalize_key(adjustl(trim(line(:split_pos - 1))))
      value = strip_quotes(adjustl(trim(line(split_pos + 1:))))
      call assign_value(key, value, cfg)
    case default
      call fatal_input_error('Unsupported %Block in Octopus-style input file: ', block_name)
    end select
  end subroutine parse_block_line

  subroutine assign_value(key, value, cfg)
    character(len=*), intent(in) :: key
    character(len=*), intent(in) :: value
    type(simulation_config), intent(inout) :: cfg
    real(dp) :: shared_real

    select case (key)
    case ('physicsmodel', 'model')
      cfg%physics_model = canonicalize_physics_model(value)
    case ('magneticresponse', 'magneticmode', 'magnetism', 'usemagnetism')
      cfg%magnetic_response = canonicalize_magnetic_response(value)
    case ('dissipationmodel', 'controversymodel', 'drudeplasmamodel', 'zerofrequencymodel')
      cfg%dissipation_model = canonicalize_dissipation_model(value)
    case ('dielectrictable')
      cfg%dielectric_table = trim(value)
    case ('energydirectory', 'outputdirectory', 'outdir', 'outputpath')
      cfg%output_directory = trim(value)
    case ('temperaturek')
      call parse_real(value, cfg%temperature_k)
    case ('separationm')
      call parse_real(value, cfg%separation_m)
    case ('plate1twistdeg')
      call parse_real(value, cfg%plate1_twist_deg)
    case ('plate2twistdeg')
      call parse_real(value, cfg%plate2_twist_deg)
    case ('mufluid')
      call parse_real(value, cfg%mu_fluid)
    case ('muplate1')
      call parse_real(value, cfg%mu_plate1)
    case ('muplate2')
      call parse_real(value, cfg%mu_plate2)
    case ('backgroundepsilon', 'fluidepsilon', 'epsilonfluid', 'staticfluidpermittivity')
      call parse_real(value, cfg%background_epsilon)
    case ('plate1plasmafreqrads')
      call parse_real(value, cfg%plate1_plasma_freq_rad_s)
    case ('plate2plasmafreqrads')
      call parse_real(value, cfg%plate2_plasma_freq_rad_s)
    case ('plasmafreqrads', 'plasmafrequencyrads')
      call parse_real(value, shared_real)
      cfg%plate1_plasma_freq_rad_s = shared_real
      cfg%plate2_plasma_freq_rad_s = shared_real
    case ('plate1relaxationrads', 'plate1dampingrads')
      call parse_real(value, cfg%plate1_relaxation_rad_s)
    case ('plate2relaxationrads', 'plate2dampingrads')
      call parse_real(value, cfg%plate2_relaxation_rad_s)
    case ('relaxationrads', 'dampingrads', 'relaxationraterads')
      call parse_real(value, shared_real)
      cfg%plate1_relaxation_rad_s = shared_real
      cfg%plate2_relaxation_rad_s = shared_real
    case ('matsubaraterms', 'matsubaracutoff', 'matsubaranterms', 'nterms')
      call parse_integer(value, cfg%matsubara_terms)
    case ('kmaxfactor')
      call parse_real(value, cfg%k_max_factor)
    case ('ksteps')
      call parse_integer(value, cfg%k_steps)
    case ('deltaam')
      call parse_real(value, cfg%delta_a_m)
    case ('deltaphideg')
      call parse_real(value, cfg%delta_phi_deg)
    case default
      call fatal_input_error('Unknown keyword in Octopus-style input file: ', key)
    end select
  end subroutine assign_value

  subroutine validate_numeric_controls(cfg)
    type(simulation_config), intent(in) :: cfg

    if (cfg%temperature_k <= 0.0_dp) error stop 'TemperatureK must be positive.'
    if (cfg%separation_m <= 0.0_dp) error stop 'SeparationM must be positive.'
    if (cfg%k_max_factor <= 0.0_dp) error stop 'KMaxFactor must be positive.'
    if (cfg%delta_a_m <= 0.0_dp) error stop 'DeltaAM must be positive.'
    if (cfg%background_epsilon <= 0.0_dp) error stop 'BackgroundEpsilon must be positive.'
    if (cfg%plate1_plasma_freq_rad_s <= 0.0_dp) error stop 'Plate1PlasmaFreqRadS must be positive.'
    if (cfg%plate2_plasma_freq_rad_s <= 0.0_dp) error stop 'Plate2PlasmaFreqRadS must be positive.'
    if (cfg%plate1_relaxation_rad_s < 0.0_dp) error stop 'Plate1RelaxationRadS must be nonnegative.'
    if (cfg%plate2_relaxation_rad_s < 0.0_dp) error stop 'Plate2RelaxationRadS must be nonnegative.'
  end subroutine validate_numeric_controls

  subroutine parse_real(text, value)
    character(len=*), intent(in) :: text
    real(dp), intent(out) :: value

    integer :: ios

    read(text, *, iostat=ios) value
    if (ios /= 0) error stop 'Unable to parse real value in input file.'
  end subroutine parse_real

  subroutine parse_integer(text, value)
    character(len=*), intent(in) :: text
    integer, intent(out) :: value

    integer :: ios

    read(text, *, iostat=ios) value
    if (ios /= 0) error stop 'Unable to parse integer value in input file.'
  end subroutine parse_integer

  subroutine fatal_input_error(message, detail)
    character(len=*), intent(in) :: message
    character(len=*), intent(in) :: detail

    write(error_unit, '(a)') trim(message) // trim(detail)
    error stop 1
  end subroutine fatal_input_error

  function sanitize_line(line_in) result(line_out)
    character(len=*), intent(in) :: line_in
    character(len=:), allocatable :: line_out

    integer :: pos_hash
    integer :: pos_bang
    integer :: cut

    line_out = trim(adjustl(line_in))
    pos_hash = index(line_out, '#')
    pos_bang = index(line_out, '!')

    cut = 0
    if (pos_hash > 0) cut = pos_hash
    if (pos_bang > 0) then
      if (cut == 0) then
        cut = pos_bang
      else
        cut = min(cut, pos_bang)
      end if
    end if

    if (cut > 0) line_out = trim(adjustl(line_out(:cut - 1)))
  end function sanitize_line

  function strip_quotes(text) result(unquoted)
    character(len=*), intent(in) :: text
    character(len=:), allocatable :: unquoted
    integer :: n

    unquoted = trim(text)
    n = len_trim(unquoted)
    if (n >= 2) then
      if ((unquoted(1:1) == '"' .and. unquoted(n:n) == '"') .or. &
          (unquoted(1:1) == "'" .and. unquoted(n:n) == "'")) then
        unquoted = unquoted(2:n - 1)
      end if
    end if
  end function strip_quotes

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

  function normalize_key(text) result(key)
    character(len=*), intent(in) :: text
    character(len=:), allocatable :: key
    integer :: i
    character(len=:), allocatable :: raw

    raw = lowercase(trim(text))
    key = ''
    do i = 1, len_trim(raw)
      select case (raw(i:i))
      case (' ', achar(9), '_', '-', ':')
        cycle
      case default
        key = key // raw(i:i)
      end select
    end do
  end function normalize_key

  logical function starts_with(text, prefix)
    character(len=*), intent(in) :: text
    character(len=*), intent(in) :: prefix

    if (len_trim(text) < len_trim(prefix)) then
      starts_with = .false.
    else
      starts_with = text(:len_trim(prefix)) == prefix(:len_trim(prefix))
    end if
  end function starts_with

  function join_path(base_dir, leaf_name) result(full_path)
    character(len=*), intent(in) :: base_dir
    character(len=*), intent(in) :: leaf_name
    character(len=:), allocatable :: full_path
    integer :: n

    if (len_trim(base_dir) == 0) then
      full_path = trim(leaf_name)
      return
    end if

    n = len_trim(base_dir)
    if (base_dir(n:n) == '/') then
      full_path = trim(base_dir) // trim(leaf_name)
    else
      full_path = trim(base_dir) // '/' // trim(leaf_name)
    end if
  end function join_path

  function resolve_relative_path(config_path, target_path) result(resolved_path)
    character(len=*), intent(in) :: config_path
    character(len=*), intent(in) :: target_path
    character(len=:), allocatable :: resolved_path
    character(len=:), allocatable :: base_dir
    integer :: slash_pos

    if (len_trim(target_path) == 0) then
      resolved_path = trim(target_path)
      return
    end if

    if (is_absolute_path(target_path)) then
      resolved_path = trim(target_path)
      return
    end if

    slash_pos = index(trim(config_path), '/', back=.true.)
    if (slash_pos <= 0) then
      resolved_path = trim(target_path)
    else
      base_dir = config_path(:slash_pos)
      resolved_path = trim(base_dir) // trim(target_path)
    end if
  end function resolve_relative_path

  logical function is_absolute_path(path_text)
    character(len=*), intent(in) :: path_text

    is_absolute_path = len_trim(path_text) > 0 .and. path_text(1:1) == '/'
  end function is_absolute_path

end module casimir_io_config
