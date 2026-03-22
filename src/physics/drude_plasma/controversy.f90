module casimir_physics_drude_plasma
  use casimir_core_constants, only : dp, c0, kb, pi
  use casimir_base_observables, only : casimir_observables, set_free_energy_trace
  use casimir_io_config, only : simulation_config
  use casimir_physics_common_support, only : even_step_count, matsubara_frequency, central_difference
  implicit none
  private

  public :: evaluate_drude_plasma

contains

  function evaluate_drude_plasma(cfg) result(res)
    type(simulation_config), intent(in) :: cfg
    type(casimir_observables) :: res
    real(dp) :: a_forward
    real(dp) :: a_backward
    real(dp) :: span
    real(dp), allocatable :: frequencies(:)
    real(dp), allocatable :: contributions(:)

    a_forward = cfg%separation_m + cfg%delta_a_m
    a_backward = max(0.2_dp * cfg%separation_m, cfg%separation_m - cfg%delta_a_m)
    span = a_forward - a_backward

    call build_frequency_grid(cfg, frequencies)
    allocate(contributions(size(frequencies)))
    call accumulate_free_energy_density(cfg%separation_m, cfg, res%free_energy_j_m2, contributions)
    call set_free_energy_trace(res%free_energy_terms, frequencies, contributions)

    res%force_n_m2 = -central_difference(free_energy_density(a_forward, cfg), &
      free_energy_density(a_backward, cfg), span)
    res%torque_j_m2_rad = 0.0_dp
  end function evaluate_drude_plasma

  function free_energy_density(separation_m, cfg) result(free_energy)
    real(dp), intent(in) :: separation_m
    type(simulation_config), intent(in) :: cfg
    real(dp) :: free_energy

    call accumulate_free_energy_density(separation_m, cfg, free_energy)
  end function free_energy_density

  subroutine accumulate_free_energy_density(separation_m, cfg, free_energy, contributions)
    real(dp), intent(in) :: separation_m
    type(simulation_config), intent(in) :: cfg
    real(dp), intent(out) :: free_energy
    real(dp), intent(out), optional :: contributions(:)
    integer :: n
    integer :: position
    real(dp) :: xi_n
    real(dp) :: weight
    real(dp) :: term

    if (present(contributions)) then
      if (size(contributions) /= cfg%matsubara_terms + 1) then
        error stop 'Drude/plasma free-energy trace has inconsistent size.'
      end if
    end if

    free_energy = 0.0_dp
    do n = 0, cfg%matsubara_terms
      xi_n = matsubara_frequency(n, cfg%temperature_k)
      weight = 1.0_dp
      if (n == 0) weight = 0.5_dp
      term = kb * cfg%temperature_k * weight * transverse_integral(n, xi_n, separation_m, cfg) / (2.0_dp * pi)
      free_energy = free_energy + term
      if (present(contributions)) then
        position = n + 1
        contributions(position) = term
      end if
    end do
  end subroutine accumulate_free_energy_density

  subroutine build_frequency_grid(cfg, frequencies)
    type(simulation_config), intent(in) :: cfg
    real(dp), allocatable, intent(out) :: frequencies(:)
    integer :: n

    allocate(frequencies(cfg%matsubara_terms + 1))
    do n = 0, cfg%matsubara_terms
      frequencies(n + 1) = matsubara_frequency(n, cfg%temperature_k)
    end do
  end subroutine build_frequency_grid

  function transverse_integral(index, xi_n, separation_m, cfg) result(value)
    integer, intent(in) :: index
    real(dp), intent(in) :: xi_n
    real(dp), intent(in) :: separation_m
    type(simulation_config), intent(in) :: cfg
    real(dp) :: value
    integer :: j
    integer :: nsteps
    real(dp) :: h
    real(dp) :: kmax
    real(dp) :: kpar
    real(dp) :: coeff

    nsteps = even_step_count(cfg%k_steps)
    kmax = cfg%k_max_factor / max(separation_m, tiny(1.0_dp))
    h = kmax / real(nsteps, dp)

    value = spectral_integrand(0.0_dp, index, xi_n, separation_m, cfg) + &
      spectral_integrand(kmax, index, xi_n, separation_m, cfg)

    do j = 1, nsteps - 1
      kpar = h * real(j, dp)
      coeff = 2.0_dp
      if (mod(j, 2) == 1) coeff = 4.0_dp
      value = value + coeff * spectral_integrand(kpar, index, xi_n, separation_m, cfg)
    end do

    value = value * h / 3.0_dp
  end function transverse_integral

  function spectral_integrand(kpar, index, xi_n, separation_m, cfg) result(val)
    real(dp), intent(in) :: kpar
    integer, intent(in) :: index
    real(dp), intent(in) :: xi_n
    real(dp), intent(in) :: separation_m
    type(simulation_config), intent(in) :: cfg
    real(dp) :: val
    real(dp) :: mu_f
    real(dp) :: mu_1
    real(dp) :: mu_2
    real(dp) :: eps_f
    real(dp) :: kappa_f
    real(dp) :: r_te_1
    real(dp) :: r_tm_1
    real(dp) :: r_te_2
    real(dp) :: r_tm_2
    real(dp) :: attenuation
    real(dp) :: te_term
    real(dp) :: tm_term

    mu_f = cfg%effective_mu_fluid()
    mu_1 = cfg%effective_mu_plate1()
    mu_2 = cfg%effective_mu_plate2()
    eps_f = max(cfg%background_epsilon, tiny(1.0_dp))
    kappa_f = sqrt(kpar * kpar + eps_f * mu_f * xi_n * xi_n / (c0 * c0))

    call reflection_coefficients(index, xi_n, kpar, cfg, eps_f, mu_f, mu_1, mu_2, &
      r_te_1, r_tm_1, r_te_2, r_tm_2)

    attenuation = exp(-2.0_dp * separation_m * kappa_f)
    te_term = max(1.0_dp - r_te_1 * r_te_2 * attenuation, tiny(1.0_dp))
    tm_term = max(1.0_dp - r_tm_1 * r_tm_2 * attenuation, tiny(1.0_dp))

    val = kpar * (log(te_term) + log(tm_term))
  end function spectral_integrand

  subroutine reflection_coefficients(index, xi_n, kpar, cfg, eps_f, mu_f, mu_1, mu_2, &
      r_te_1, r_tm_1, r_te_2, r_tm_2)
    integer, intent(in) :: index
    real(dp), intent(in) :: xi_n
    real(dp), intent(in) :: kpar
    type(simulation_config), intent(in) :: cfg
    real(dp), intent(in) :: eps_f
    real(dp), intent(in) :: mu_f
    real(dp), intent(in) :: mu_1
    real(dp), intent(in) :: mu_2
    real(dp), intent(out) :: r_te_1
    real(dp), intent(out) :: r_tm_1
    real(dp), intent(out) :: r_te_2
    real(dp), intent(out) :: r_tm_2
    real(dp) :: eps_1
    real(dp) :: eps_2
    real(dp) :: kappa_f
    real(dp) :: kappa_1
    real(dp) :: kappa_2

    if (index == 0) then
      call zero_frequency_coefficients(kpar, cfg, mu_f, mu_1, mu_2, r_te_1, r_tm_1, r_te_2, r_tm_2)
      return
    end if

    eps_1 = metal_permittivity(xi_n, cfg%plate1_plasma_freq_rad_s, cfg%plate1_relaxation_rad_s, cfg%dissipation_model)
    eps_2 = metal_permittivity(xi_n, cfg%plate2_plasma_freq_rad_s, cfg%plate2_relaxation_rad_s, cfg%dissipation_model)

    kappa_f = sqrt(kpar * kpar + eps_f * mu_f * xi_n * xi_n / (c0 * c0))
    kappa_1 = sqrt(kpar * kpar + eps_1 * mu_1 * xi_n * xi_n / (c0 * c0))
    kappa_2 = sqrt(kpar * kpar + eps_2 * mu_2 * xi_n * xi_n / (c0 * c0))

    r_te_1 = fresnel_te(mu_f, mu_1, kappa_f, kappa_1)
    r_tm_1 = fresnel_tm(eps_f, eps_1, kappa_f, kappa_1)
    r_te_2 = fresnel_te(mu_f, mu_2, kappa_f, kappa_2)
    r_tm_2 = fresnel_tm(eps_f, eps_2, kappa_f, kappa_2)
  end subroutine reflection_coefficients

  subroutine zero_frequency_coefficients(kpar, cfg, mu_f, mu_1, mu_2, r_te_1, r_tm_1, r_te_2, r_tm_2)
    real(dp), intent(in) :: kpar
    type(simulation_config), intent(in) :: cfg
    real(dp), intent(in) :: mu_f
    real(dp), intent(in) :: mu_1
    real(dp), intent(in) :: mu_2
    real(dp), intent(out) :: r_te_1
    real(dp), intent(out) :: r_tm_1
    real(dp), intent(out) :: r_te_2
    real(dp), intent(out) :: r_tm_2

    r_tm_1 = 1.0_dp
    r_tm_2 = 1.0_dp

    select case (trim(cfg%dissipation_model))
    case ('drude')
      r_te_1 = (mu_1 - mu_f) / max(mu_1 + mu_f, tiny(1.0_dp))
      r_te_2 = (mu_2 - mu_f) / max(mu_2 + mu_f, tiny(1.0_dp))
    case ('plasma')
      r_te_1 = plasma_te_zero_mode(kpar, mu_f, mu_1, cfg%plate1_plasma_freq_rad_s)
      r_te_2 = plasma_te_zero_mode(kpar, mu_f, mu_2, cfg%plate2_plasma_freq_rad_s)
    case default
      r_te_1 = 0.0_dp
      r_te_2 = 0.0_dp
    end select
  end subroutine zero_frequency_coefficients

  pure function plasma_te_zero_mode(kpar, mu_f, mu_plate, plasma_freq) result(reflection)
    real(dp), intent(in) :: kpar
    real(dp), intent(in) :: mu_f
    real(dp), intent(in) :: mu_plate
    real(dp), intent(in) :: plasma_freq
    real(dp) :: reflection
    real(dp) :: kappa_f
    real(dp) :: kappa_plate

    kappa_f = kpar
    kappa_plate = sqrt(kpar * kpar + mu_plate * plasma_freq * plasma_freq / (c0 * c0))
    reflection = fresnel_te(mu_f, mu_plate, kappa_f, kappa_plate)
  end function plasma_te_zero_mode

  pure function metal_permittivity(xi_n, plasma_freq, relaxation_rate, dissipation_model) result(epsilon_value)
    real(dp), intent(in) :: xi_n
    real(dp), intent(in) :: plasma_freq
    real(dp), intent(in) :: relaxation_rate
    character(len=*), intent(in) :: dissipation_model
    real(dp) :: epsilon_value
    real(dp) :: xi_safe

    xi_safe = max(xi_n, sqrt(tiny(1.0_dp)))

    select case (trim(dissipation_model))
    case ('drude')
      epsilon_value = 1.0_dp + plasma_freq * plasma_freq / (xi_safe * (xi_safe + max(relaxation_rate, 0.0_dp)))
    case ('plasma')
      epsilon_value = 1.0_dp + plasma_freq * plasma_freq / (xi_safe * xi_safe)
    case default
      epsilon_value = 1.0_dp
    end select
  end function metal_permittivity

  pure function fresnel_te(mu_left, mu_right, kappa_left, kappa_right) result(reflection)
    real(dp), intent(in) :: mu_left
    real(dp), intent(in) :: mu_right
    real(dp), intent(in) :: kappa_left
    real(dp), intent(in) :: kappa_right
    real(dp) :: reflection

    reflection = (mu_right * kappa_left - mu_left * kappa_right) / &
      max(mu_right * kappa_left + mu_left * kappa_right, tiny(1.0_dp))
  end function fresnel_te

  pure function fresnel_tm(eps_left, eps_right, kappa_left, kappa_right) result(reflection)
    real(dp), intent(in) :: eps_left
    real(dp), intent(in) :: eps_right
    real(dp), intent(in) :: kappa_left
    real(dp), intent(in) :: kappa_right
    real(dp) :: reflection

    reflection = (eps_right * kappa_left - eps_left * kappa_right) / &
      max(eps_right * kappa_left + eps_left * kappa_right, tiny(1.0_dp))
  end function fresnel_tm

end module casimir_physics_drude_plasma
