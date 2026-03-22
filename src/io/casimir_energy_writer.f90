module casimir_io_casimir_energy_writer
  use, intrinsic :: iso_fortran_env, only : error_unit
  use casimir_io_config, only : simulation_config
  use casimir_base_observables, only : casimir_observables
  implicit none
  private

  public :: write_casimir_energy_outputs

contains

  subroutine write_casimir_energy_outputs(cfg, res)
    type(simulation_config), intent(in) :: cfg
    type(casimir_observables), intent(in) :: res
    character(len=:), allocatable :: output_dir
    character(len=:), allocatable :: free_energy_path

    if (.not. res%free_energy_terms%has_data()) return

    output_dir = cfg%energy_directory_path()
    free_energy_path = cfg%casimir_energy_file_path()

    call ensure_directory(output_dir)
    call write_free_energy_table(free_energy_path, res)
  end subroutine write_casimir_energy_outputs

  subroutine write_free_energy_table(path, res)
    character(len=*), intent(in) :: path
    type(casimir_observables), intent(in) :: res
    integer :: unit
    integer :: ios
    integer :: i

    open(newunit=unit, file=path, status='replace', action='write', iostat=ios)
    if (ios /= 0) then
      write(error_unit, '(a)') 'Unable to open free-energy output file: ' // trim(path)
      error stop 1
    end if

    write(unit, '(a)') '# Casimir free-energy spectrum'
    write(unit, '(a)') '# column 1: ' // trim(res%free_energy_terms%frequency_label)
    write(unit, '(a)') '# column 2: ' // trim(res%free_energy_terms%energy_label)

    do i = 1, res%free_energy_terms%npoints
      write(unit, '(2(1x,es22.14))') res%free_energy_terms%frequency(i), res%free_energy_terms%energy(i)
    end do

    close(unit)
  end subroutine write_free_energy_table

  subroutine ensure_directory(path)
    character(len=*), intent(in) :: path
    character(len=:), allocatable :: command
    character(len=512) :: cmdmsg
    integer :: cmdstat
    integer :: exitstat

    if (len_trim(path) == 0) return

    command = 'mkdir -p ' // shell_quote(trim(path))
    call execute_command_line(command, exitstat=exitstat, cmdstat=cmdstat, cmdmsg=cmdmsg)
    if (cmdstat /= 0 .or. exitstat /= 0) then
      write(error_unit, '(a)') 'Unable to create output directory: ' // trim(path)
      if (len_trim(cmdmsg) > 0) write(error_unit, '(a)') trim(cmdmsg)
      error stop 1
    end if
  end subroutine ensure_directory

  function shell_quote(text) result(quoted)
    character(len=*), intent(in) :: text
    character(len=:), allocatable :: quoted
    integer :: i

    quoted = "'"
    do i = 1, len_trim(text)
      if (text(i:i) == "'") then
        quoted = quoted // "'" // '"' // "'" // '"' // "'"
      else
        quoted = quoted // text(i:i)
      end if
    end do
    quoted = quoted // "'"
  end function shell_quote

end module casimir_io_casimir_energy_writer
