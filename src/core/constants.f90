module casimir_core_constants
  use, intrinsic :: iso_fortran_env, only : real64
  implicit none
  private

  integer, parameter, public :: dp = real64
  real(dp), parameter, public :: pi = acos(-1.0_dp)
  real(dp), parameter, public :: c0 = 2.99792458e8_dp
  real(dp), parameter, public :: hbar = 1.054571817e-34_dp
  real(dp), parameter, public :: kb = 1.380649e-23_dp
  complex(dp), parameter, public :: iunit = (0.0_dp, 1.0_dp)
end module casimir_core_constants