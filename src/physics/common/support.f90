module casimir_physics_common_support
  use casimir_core_constants             !, only : dp, kb, hbar, pi
  implicit none
  private

  public :: even_step_count, matsubara_frequency, central_difference

contains

  pure integer function even_step_count(requested_steps, minimum_steps) result(steps)
    integer, intent(in) :: requested_steps
    integer, intent(in), optional :: minimum_steps
    integer :: local_minimum

    local_minimum = 20
    if (present(minimum_steps)) local_minimum = minimum_steps

    steps = max(local_minimum, requested_steps)
    if (mod(steps, 2) /= 0) steps = steps + 1
  end function even_step_count

  pure function matsubara_frequency(index, temperature_k) result(xi_n)
    integer, intent(in) :: index
    real(dp), intent(in) :: temperature_k
    real(dp) :: xi_n

    xi_n = 2.0_dp * pi * kb * temperature_k * real(index, dp) / hbar
  end function matsubara_frequency

  pure function central_difference(forward_value, backward_value, span) result(derivative)
    real(dp), intent(in) :: forward_value
    real(dp), intent(in) :: backward_value
    real(dp), intent(in) :: span
    real(dp) :: derivative

    derivative = (forward_value - backward_value) / max(span, tiny(1.0_dp))
  end function central_difference

end module casimir_physics_common_support
