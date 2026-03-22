module casimir_io_dielectric_table
  use casimir_core_constants, only : dp
  implicit none
  private

  type, public :: dielectric_dataset
    integer :: nfreq = 0
    integer :: skipped_nonpositive = 0
    real(dp), allocatable :: xi(:)
    real(dp), allocatable :: eps_fluid(:)
    real(dp), allocatable :: eps1_par(:)
    real(dp), allocatable :: eps1_perp(:)
    real(dp), allocatable :: eps2_par(:)
    real(dp), allocatable :: eps2_perp(:)
  end type dielectric_dataset

  public :: read_dielectric_dataset

contains

  subroutine read_dielectric_dataset(path, data)
    character(len=*), intent(in) :: path
    type(dielectric_dataset), intent(out) :: data

    integer :: unit
    integer :: ios
    integer :: count
    character(len=1024) :: line
    real(dp) :: values(6)

    count = 0
    open(newunit=unit, file=path, status="old", action="read", iostat=ios)
    if (ios /= 0) error stop "Unable to open dielectric table."

    do
      read(unit, '(A)', iostat=ios) line
      if (ios /= 0) exit
      if (is_data_line(line)) then
        read(line, *, iostat=ios) values
        if (ios /= 0) error stop "Malformed dielectric table row."
        if (values(1) > 0.0_dp) then
          count = count + 1
        else
          data%skipped_nonpositive = data%skipped_nonpositive + 1
        end if
      end if
    end do
    close(unit)

    if (count < 1) error stop "Dielectric table has no usable rows."

    allocate(data%xi(count), data%eps_fluid(count), data%eps1_par(count), &
      data%eps1_perp(count), data%eps2_par(count), data%eps2_perp(count))

    open(newunit=unit, file=path, status="old", action="read", iostat=ios)
    if (ios /= 0) error stop "Unable to reopen dielectric table."

    count = 0
    do
      read(unit, '(A)', iostat=ios) line
      if (ios /= 0) exit
      if (.not. is_data_line(line)) cycle
      read(line, *, iostat=ios) values
      if (ios /= 0) error stop "Malformed dielectric table row."
      if (values(1) <= 0.0_dp) cycle
      count = count + 1
      data%xi(count) = values(1)
      data%eps_fluid(count) = values(2)
      data%eps1_par(count) = values(3)
      data%eps1_perp(count) = values(4)
      data%eps2_par(count) = values(5)
      data%eps2_perp(count) = values(6)
    end do
    close(unit)

    data%nfreq = count
  end subroutine read_dielectric_dataset

  logical function is_data_line(line)
    character(len=*), intent(in) :: line
    character(len=:), allocatable :: trimmed

    trimmed = adjustl(line)
    is_data_line = len_trim(trimmed) > 0 .and. trimmed(1:1) /= "#"
  end function is_data_line

end module casimir_io_dielectric_table