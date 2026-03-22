module casimir_base_observables
  use casimir_core_constants, only : dp
  implicit none
  private

  type, public :: free_energy_trace
    integer :: npoints = 0
    character(len=64) :: frequency_label = 'casimir_frequency_rad_s'
    character(len=64) :: energy_label = 'casimir_free_energy_density_j_m2'
    real(dp), allocatable :: frequency(:)
    real(dp), allocatable :: energy(:)
  contains
    procedure :: has_data
  end type free_energy_trace

  type, public :: casimir_observables
    real(dp) :: free_energy_j_m2 = 0.0_dp
    real(dp) :: force_n_m2 = 0.0_dp
    real(dp) :: torque_j_m2_rad = 0.0_dp
    type(free_energy_trace) :: free_energy_terms
  end type casimir_observables

  public :: set_free_energy_trace

contains

  logical function has_data(self)
    class(free_energy_trace), intent(in) :: self

    has_data = self%npoints > 0 .and. allocated(self%frequency) .and. allocated(self%energy)
  end function has_data

  subroutine set_free_energy_trace(trace, frequency, energy, frequency_label, energy_label)
    class(free_energy_trace), intent(inout) :: trace
    real(dp), intent(in) :: frequency(:)
    real(dp), intent(in) :: energy(:)
    character(len=*), intent(in), optional :: frequency_label
    character(len=*), intent(in), optional :: energy_label
    integer :: npoints

    npoints = size(frequency)
    if (size(energy) /= npoints) error stop 'Free-energy trace arrays must have the same size.'

    if (allocated(trace%frequency)) deallocate(trace%frequency)
    if (allocated(trace%energy)) deallocate(trace%energy)

    trace%npoints = npoints
    if (present(frequency_label)) trace%frequency_label = trim(frequency_label)
    if (present(energy_label)) trace%energy_label = trim(energy_label)

    if (npoints <= 0) return

    allocate(trace%frequency(npoints), trace%energy(npoints))
    trace%frequency = frequency
    trace%energy = energy
  end subroutine set_free_energy_trace

end module casimir_base_observables
