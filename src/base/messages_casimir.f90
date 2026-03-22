module casimir_base_messages_casimir
  use, intrinsic :: iso_fortran_env, only : compiler_options, compiler_version
  use casimir_core_constants, only : dp, pi
  use casimir_base_observables, only : casimir_observables
  use casimir_base_build_features, only : casimir_feature_summary
  use casimir_io_config, only : simulation_config
  use casimir_io_dielectric_table, only : dielectric_dataset
  implicit none
  private

  logical, parameter :: use_color = .true.

  public :: print_casimir_banner, print_casimir_missing_input_error, print_casimir_results

contains

  subroutine print_casimir_banner(exe_path, input_path)
    character(len=*), intent(in) :: exe_path
    character(len=*), intent(in) :: input_path

    write(*, '(a)') ''
    call print_rule('=', 'blue')
    call print_line('  +--------------------------------------------------------------------+', 'blue')
    call print_line('  |                                                                    |', 'blue')
    call print_line('  |   CCCCC    AAAAA   SSSSS   IIIII   M   M   IIIII   RRRR           |', 'blue')
    call print_line('  |  CC       A   A   SS         I    MM MM     I     R   R           |', 'blue')
    call print_line('  |  CC       AAAAA    SSS       I    M M M     I     RRRR            |', 'blue')
    call print_line('  |  CC       A   A      SS      I    M   M     I     R  R            |', 'blue')
    call print_line('  |   CCCCC   A   A   SSSSS    IIIII  M   M   IIIII   R   R           |', 'blue')
    call print_line('  |                                                                    |', 'blue')
    call print_line('  +--------------------------------------------------------------------+', 'blue')
    call print_line('      General platform for Casimir interactions', 'blue')
    call print_line('      and fluctuation-driven physics models', 'blue')
    call print_rule('-', 'blue')
    call print_field('Executable', exe_path, '')
    call print_field('Input file', input_path, '')
    call print_field('Compiler', trim(compiler_version()), '')
    call print_field('Options', trim(compiler_options()), '')
    call print_field('README', 'README.md or https://github.com/subhojit-pal/Casimir#readme', '')
    call print_field('License', 'MIT License - see LICENSE', '')
    call print_field('License URL', 'https://github.com/subhojit-pal/Casimir/blob/main/LICENSE', '')
    call print_field('Backends', casimir_feature_summary, '')
    call print_rule('=', 'blue')
    write(*, '(a)') ''
  end subroutine print_casimir_banner

  subroutine print_casimir_missing_input_error(exe_path, input_path)
    character(len=*), intent(in) :: exe_path
    character(len=*), intent(in) :: input_path

    call print_field('ERROR', 'Input file not found: ' // trim(input_path), '')
    call print_field('Usage', trim(exe_path) // ' [path/to/input.inp]', '')
    call print_rule('=', '')
  end subroutine print_casimir_missing_input_error

  subroutine print_casimir_results(input_path, cfg, res, data)
    character(len=*), intent(in) :: input_path
    type(simulation_config), intent(in) :: cfg
    type(casimir_observables), intent(in) :: res
    type(dielectric_dataset), intent(in), optional :: data

    call print_rule('-', '')
    call print_line('  Numerical results', '')
    call print_rule('-', '')
    call print_field('Physics model', trim(cfg%physics_model), '')
    call print_field('Input file', input_path, '')
    call print_field('Energy dir', cfg%energy_directory_path(), '')
    call print_field('Energy file', cfg%casimir_energy_file_path(), '')
    call print_field('Magnetism', trim(cfg%magnetic_response), '')
    call print_fixed_field('Temperature', cfg%temperature_k, 'K', '')
    call print_scientific_field('Separation', cfg%separation_m, 'm', '')

    if (cfg%magnetism_enabled()) then
      call print_fixed_field('Mu fluid', cfg%effective_mu_fluid(), '', '')
      call print_fixed_field('Mu plate1', cfg%effective_mu_plate1(), '', '')
      call print_fixed_field('Mu plate2', cfg%effective_mu_plate2(), '', '')
    else
      call print_field('Mu mode', 'disabled: all media use mu = 1', '')
    end if

    select case (trim(cfg%physics_model))
    case ('twisted_plates')
      if (allocated(cfg%dielectric_table)) call print_field('Dielectric', trim(cfg%dielectric_table), '')
      call print_fixed_field('Plate1 deg', cfg%plate1_twist_deg, 'deg', '')
      call print_fixed_field('Plate2 deg', cfg%plate2_twist_deg, 'deg', '')
      call print_fixed_field('Plate1 rad', cfg%plate1_twist_rad(), 'rad', '')
      call print_fixed_field('Plate2 rad', cfg%plate2_twist_rad(), 'rad', '')
      call print_fixed_field('Delta phi', cfg%plate2_twist_deg - cfg%plate1_twist_deg, 'deg', '')
      if (present(data)) then
        if (data%nfreq > 0) call print_integer_field('Freq samples', data%nfreq, '')
        if (data%skipped_nonpositive > 0) then
          call print_integer_field('Skipped rows', data%skipped_nonpositive, '')
          call print_field('Note', 'The n = 0 Matsubara contribution is not regularized in this version.', '')
        end if
      end if
    case ('drude_plasma')
      call print_field('Dissipation', trim(cfg%dissipation_model), '')
      call print_fixed_field('Fluid eps', cfg%background_epsilon, '', '')
      call print_scientific_field('Plate1 wp', cfg%plate1_plasma_freq_rad_s, 'rad/s', '')
      call print_scientific_field('Plate2 wp', cfg%plate2_plasma_freq_rad_s, 'rad/s', '')
      call print_scientific_field('Plate1 gamma', cfg%plate1_relaxation_rad_s, 'rad/s', '')
      call print_scientific_field('Plate2 gamma', cfg%plate2_relaxation_rad_s, 'rad/s', '')
      call print_integer_field('Matsubara N', cfg%matsubara_terms, '')
      call print_field('Note', 'The zero-frequency TE term follows the selected Drude or plasma prescription.', '')
    end select

    call print_scientific_field('Free energy', res%free_energy_j_m2, 'J/m^2', '')
    call print_scientific_field('Pressure', res%force_n_m2, 'N/m^2', '')
    call print_scientific_field('Torque', res%torque_j_m2_rad, 'J/m^2/rad', '')
    call print_scientific_field('Torque', res%torque_j_m2_rad * pi / 180.0_dp, 'J/m^2/deg', '')
    call print_rule('=', '')
  end subroutine print_casimir_results

  subroutine print_scientific_field(label, value, unit_text, tone)
    character(len=*), intent(in) :: label
    real(dp), intent(in) :: value
    character(len=*), intent(in) :: unit_text
    character(len=*), intent(in) :: tone
    character(len=64) :: number_text

    write(number_text, '(es14.6)') value
    call print_field(label, trim(adjustl(number_text)) // ' ' // trim(unit_text), tone)
  end subroutine print_scientific_field

  subroutine print_fixed_field(label, value, unit_text, tone)
    character(len=*), intent(in) :: label
    real(dp), intent(in) :: value
    character(len=*), intent(in) :: unit_text
    character(len=*), intent(in) :: tone
    character(len=64) :: number_text

    write(number_text, '(f12.4)') value
    call print_field(label, trim(adjustl(number_text)) // ' ' // trim(unit_text), tone)
  end subroutine print_fixed_field

  subroutine print_integer_field(label, value, tone)
    character(len=*), intent(in) :: label
    integer, intent(in) :: value
    character(len=*), intent(in) :: tone
    character(len=32) :: number_text

    write(number_text, '(i0)') value
    call print_field(label, trim(number_text), tone)
  end subroutine print_integer_field

  subroutine print_field(label, value, tone)
    character(len=*), intent(in) :: label
    character(len=*), intent(in) :: value
    character(len=*), intent(in) :: tone
    integer, parameter :: chunk_width = 58
    character(len=:), allocatable :: text
    integer :: start
    integer :: finish
    integer :: cut
    integer :: n
    logical :: first_line

    text = trim(adjustl(value))
    n = len_trim(text)

    if (n == 0) then
      write(*, '(2x,a14," : ")') trim(colorize(label, tone))
      return
    end if

    start = 1
    first_line = .true.
    do while (start <= n)
      finish = min(start + chunk_width - 1, n)
      if (finish < n) then
        cut = finish
        do while (cut > start .and. text(cut:cut) /= ' ')
          cut = cut - 1
        end do
        if (cut > start) finish = cut - 1
      end if

      if (first_line) then
        write(*, '(2x,a14," : ",a)') trim(colorize(label, tone)), trim(adjustl(text(start:finish)))
        first_line = .false.
      else
        write(*, '(2x,a14," : ",a)') '', trim(adjustl(text(start:finish)))
      end if

      start = finish + 1
      do while (start <= n .and. text(start:start) == ' ')
        start = start + 1
      end do
    end do
  end subroutine print_field

  subroutine print_rule(mark, tone)
    character(len=1), intent(in) :: mark
    character(len=*), intent(in) :: tone

    call print_line(repeat(mark, 78), tone)
  end subroutine print_rule

  subroutine print_line(text, tone)
    character(len=*), intent(in) :: text
    character(len=*), intent(in) :: tone

    write(*, '(a)') colorize(text, tone)
  end subroutine print_line

  function colorize(text, tone) result(colored)
    character(len=*), intent(in) :: text
    character(len=*), intent(in) :: tone
    character(len=:), allocatable :: colored
    character(len=:), allocatable :: code

    if (.not. use_color) then
      colored = text
      return
    end if

    code = color_code(tone)
    if (len_trim(code) == 0) then
      colored = text
    else
      colored = achar(27) // '[' // code // 'm' // text // achar(27) // '[0m'
    end if
  end function colorize

  function color_code(tone) result(code)
    character(len=*), intent(in) :: tone
    character(len=:), allocatable :: code
    character(len=:), allocatable :: key

    key = lowercase(trim(tone))
    select case (key)
    case ('blue')
      code = '1;34'
    case default
      code = ''
    end select
  end function color_code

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

end module casimir_base_messages_casimir
