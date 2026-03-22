module casimir_physics_twisted_plates
  use casimir_core_constants, only : dp, c0, kb, pi, iunit
  use casimir_base_observables, only : casimir_observables, set_free_energy_trace
  use casimir_io_dielectric_table, only : dielectric_dataset
  use casimir_io_config, only : simulation_config
  use casimir_core_linear_algebra, only : solve_4x4, det2
  use casimir_physics_common_support, only : even_step_count, central_difference
  use casimir_base_messages_casimir
  implicit none
  private

  public :: evaluate_twisted_plates

contains

  function evaluate_twisted_plates(cfg, data) result(res)
    type(simulation_config), intent(in) :: cfg
    type(dielectric_dataset), intent(in) :: data
    type(casimir_observables) :: res

    real(dp) :: phi1
    real(dp) :: phi2
    real(dp) :: da
    real(dp) :: dphi
    real(dp) :: a_forward
    real(dp) :: a_backward
    real(dp), allocatable :: contributions(:)

    phi1 = cfg%plate1_twist_rad()
    phi2 = cfg%plate2_twist_rad()
    da = cfg%delta_a_m
    dphi = cfg%delta_phi_rad()
    a_forward = cfg%separation_m + da
    a_backward = max(0.2_dp * cfg%separation_m, cfg%separation_m - da)

    allocate(contributions(data%nfreq))
    call accumulate_free_energy_density(cfg%separation_m, phi1, phi2, cfg, data, res%free_energy_j_m2, contributions)
    call set_free_energy_trace(res%free_energy_terms, data%xi, contributions)

    res%force_n_m2 = -central_difference( &
      free_energy_density(a_forward, phi1, phi2, cfg, data), &
      free_energy_density(a_backward, phi1, phi2, cfg, data), &
      a_forward - a_backward)
    res%torque_j_m2_rad = -central_difference( &
      free_energy_density(cfg%separation_m, phi1, phi2 + dphi, cfg, data), &
      free_energy_density(cfg%separation_m, phi1, phi2 - dphi, cfg, data), &
      2.0_dp * dphi)
  end function evaluate_twisted_plates

  function free_energy_density(a, phi1, phi2, cfg, data) result(free_energy)
    real(dp), intent(in) :: a
    real(dp), intent(in) :: phi1
    real(dp), intent(in) :: phi2
    type(simulation_config), intent(in) :: cfg
    type(dielectric_dataset), intent(in) :: data
    real(dp) :: free_energy

    call accumulate_free_energy_density(a, phi1, phi2, cfg, data, free_energy)
  end function free_energy_density

  subroutine accumulate_free_energy_density(a, phi1, phi2, cfg, data, free_energy, contributions)
    real(dp), intent(in) :: a
    real(dp), intent(in) :: phi1
    real(dp), intent(in) :: phi2
    type(simulation_config), intent(in) :: cfg
    type(dielectric_dataset), intent(in) :: data
    real(dp), intent(out) :: free_energy
    real(dp), intent(out), optional :: contributions(:)
    integer :: n
    real(dp) :: term

    if (present(contributions)) then
      if (size(contributions) /= data%nfreq) error stop 'Twisted-plate free-energy trace has inconsistent size.'
    end if

    free_energy = 0.0_dp
    do n = 1, data%nfreq
      term = kb * cfg%temperature_k * k_integral(n, a, phi1, phi2, cfg, data) / (2.0_dp * pi)
      free_energy = free_energy + term
      if (present(contributions)) contributions(n) = term
    end do
  end subroutine accumulate_free_energy_density

  function k_integral(idx, a, phi1, phi2, cfg, data) result(value)
    integer, intent(in) :: idx
    real(dp), intent(in) :: a
    real(dp), intent(in) :: phi1
    real(dp), intent(in) :: phi2
    type(simulation_config), intent(in) :: cfg
    type(dielectric_dataset), intent(in) :: data
    real(dp) :: value

    integer :: j
    integer :: nsteps
    real(dp) :: h
    real(dp) :: kmax
    real(dp) :: k
    real(dp) :: coeff

    nsteps = even_step_count(cfg%k_steps)
    kmax = cfg%k_max_factor / max(a, tiny(1.0_dp))
    h = kmax / real(nsteps, dp)

    value = integrand(0.0_dp, idx, a, phi1, phi2, cfg, data) + &
      integrand(kmax, idx, a, phi1, phi2, cfg, data)

    do j = 1, nsteps - 1
      k = h * real(j, dp)
      coeff = 2.0_dp
      if (mod(j, 2) == 1) coeff = 4.0_dp
      value = value + coeff * integrand(k, idx, a, phi1, phi2, cfg, data)
    end do

    value = value * h / 3.0_dp
  end function k_integral

  function integrand(kpar, idx, a, phi1, phi2, cfg, data) result(val)
    real(dp), intent(in) :: kpar
    integer, intent(in) :: idx
    real(dp), intent(in) :: a
    real(dp), intent(in) :: phi1
    real(dp), intent(in) :: phi2
    type(simulation_config), intent(in) :: cfg
    type(dielectric_dataset), intent(in) :: data
    real(dp) :: val

    complex(dp) :: r1(2, 2)
    complex(dp) :: r2(2, 2)
    complex(dp) :: dmat(2, 2)
    complex(dp) :: logterm
    real(dp) :: xi
    real(dp) :: epsf
    real(dp) :: kappa_f
    real(dp) :: attenuation
    real(dp) :: mu_f
    real(dp) :: mu_1
    real(dp) :: mu_2

    if (kpar <= tiny(1.0_dp)) then
      val = 0.0_dp
      return
    end if

    xi = data%xi(idx)
    epsf = data%eps_fluid(idx)
    mu_f = cfg%effective_mu_fluid()
    mu_1 = cfg%effective_mu_plate1()
    mu_2 = cfg%effective_mu_plate2()
    kappa_f = sqrt((xi * xi / (c0 * c0)) * epsf * mu_f + kpar * kpar)

    r1 = reflection_matrix(kpar, xi, epsf, data%eps1_par(idx), data%eps1_perp(idx), &
      mu_f, mu_1, phi1)
    r2 = reflection_matrix(kpar, xi, epsf, data%eps2_par(idx), data%eps2_perp(idx), &
      mu_f, mu_2, phi2)

    attenuation = exp(-2.0_dp * a * kappa_f)
    dmat = identity2() - matmul(r1, attenuation * r2)
    logterm = log(det2(dmat))
    val = kpar * real(logterm, dp)
  end function integrand

  function reflection_matrix(kpar, xi, epsf, eps_par, eps_perp, mu_f, mu_plate, phi) result(rmat)
    real(dp), intent(in) :: kpar
    real(dp), intent(in) :: xi
    real(dp), intent(in) :: epsf
    real(dp), intent(in) :: eps_par
    real(dp), intent(in) :: eps_perp
    real(dp), intent(in) :: mu_f
    real(dp), intent(in) :: mu_plate
    real(dp), intent(in) :: phi
    complex(dp) :: rmat(2, 2)

    complex(dp) :: omega
    complex(dp) :: q
    complex(dp) :: selected(2)
    complex(dp) :: alpha(2)
    complex(dp) :: beta(2)
    complex(dp) :: gamma(2)
    real(dp) :: exx
    real(dp) :: eyy
    real(dp) :: exy

    omega = iunit * xi
    q = decay_root(epsf * mu_f * omega * omega / (c0 * c0) - kpar * kpar)
    call tensor_components(eps_par, eps_perp, phi, exx, eyy, exy)

    if (abs(exy) <= 1.0e-12_dp * max(1.0_dp, abs(eps_par), abs(eps_perp))) then
      rmat = diagonal_reflection(kpar, omega, q, epsf, exx, eyy, eps_perp, mu_f, mu_plate)
      return
    end if

    call longitudinal_modes(kpar, omega, eps_par, eps_perp, mu_plate, phi, selected)
    call mode_amplitudes(kpar, omega, eps_par, eps_perp, mu_plate, phi, selected, alpha, beta, gamma)

    rmat(:, 1) = solve_reflection(q, omega, epsf, mu_f, alpha, beta, gamma, te_incident=.true.)
    rmat(:, 2) = solve_reflection(q, omega, epsf, mu_f, alpha, beta, gamma, te_incident=.false.)
  end function reflection_matrix

  subroutine longitudinal_modes(kpar, omega, eps_par, eps_perp, mu_plate, phi, kz)
    real(dp), intent(in) :: kpar
    complex(dp), intent(in) :: omega
    real(dp), intent(in) :: eps_par
    real(dp), intent(in) :: eps_perp
    real(dp), intent(in) :: mu_plate
    real(dp), intent(in) :: phi
    complex(dp), intent(out) :: kz(2)

    real(dp) :: exx
    real(dp) :: eyy
    real(dp) :: exy
    complex(dp) :: l14
    complex(dp) :: l23
    complex(dp) :: l31
    complex(dp) :: l32
    complex(dp) :: l41
    complex(dp) :: l42
    complex(dp) :: aterm
    complex(dp) :: bterm
    complex(dp) :: cterm
    complex(dp) :: lambda_plus
    complex(dp) :: lambda_minus

    call tensor_components(eps_par, eps_perp, phi, exx, eyy, exy)

    l14 = (c0 * c0 * kpar * kpar) / (omega * omega * eps_perp) - mu_plate
    l23 = mu_plate
    l31 = exy
    l32 = eyy - (c0 * c0 * kpar * kpar) / (omega * omega * mu_plate)
    l41 = -exx
    l42 = -exy

    aterm = l23 * l32
    bterm = l14 * l41
    cterm = l14 * l42 * l23 * l31

    lambda_plus = principal_lambda(0.5_dp * (aterm + bterm + sqrt((aterm - bterm) ** 2 + 4.0_dp * cterm)))
    lambda_minus = principal_lambda(0.5_dp * (aterm + bterm - sqrt((aterm - bterm) ** 2 + 4.0_dp * cterm)))

    kz(1) = (omega / c0) * lambda_plus
    kz(2) = (omega / c0) * lambda_minus
  end subroutine longitudinal_modes

  subroutine mode_amplitudes(kpar, omega, eps_par, eps_perp, mu_plate, phi, kz, alpha, beta, gamma)
    real(dp), intent(in) :: kpar
    complex(dp), intent(in) :: omega
    real(dp), intent(in) :: eps_par
    real(dp), intent(in) :: eps_perp
    real(dp), intent(in) :: mu_plate
    real(dp), intent(in) :: phi
    complex(dp), intent(in) :: kz(2)
    complex(dp), intent(out) :: alpha(2)
    complex(dp), intent(out) :: beta(2)
    complex(dp), intent(out) :: gamma(2)

    real(dp) :: exx
    real(dp) :: eyy
    real(dp) :: exy
    complex(dp) :: l14
    complex(dp) :: l23
    complex(dp) :: l31
    complex(dp) :: l32
    complex(dp) :: l41
    complex(dp) :: l42
    integer :: m

    call tensor_components(eps_par, eps_perp, phi, exx, eyy, exy)

    l14 = (c0 * c0 * kpar * kpar) / (omega * omega * eps_perp) - mu_plate
    l23 = mu_plate
    l31 = exy
    l32 = eyy - (c0 * c0 * kpar * kpar) / (omega * omega * mu_plate)
    l41 = -exx
    l42 = -exy

    do m = 1, 2
      alpha(m) = (((c0 * kz(m) / omega) ** 2) - l14 * l41) / (l14 * l42)
      beta(m) = -(omega / (c0 * kz(m))) * (l31 + l32 * alpha(m))
      gamma(m) = -(omega / (c0 * kz(m))) * (l41 + l42 * alpha(m))
    end do
  end subroutine mode_amplitudes

  function solve_reflection(q, omega, epsf, mu_f, alpha, beta, gamma, te_incident) result(rcol)
    complex(dp), intent(in) :: q
    complex(dp), intent(in) :: omega
    real(dp), intent(in) :: epsf
    real(dp), intent(in) :: mu_f
    complex(dp), intent(in) :: alpha(2)
    complex(dp), intent(in) :: beta(2)
    complex(dp), intent(in) :: gamma(2)
    logical, intent(in) :: te_incident
    complex(dp) :: rcol(2)

    complex(dp) :: m(4, 4)
    complex(dp) :: rhs(4)
    complex(dp) :: x(4)
    integer :: info

    m = (0.0_dp, 0.0_dp)
    m(1, 1) = -1.0_dp
    m(1, 2) = 0.0_dp
    m(1, 3) = alpha(1)
    m(1, 4) = alpha(2)

    m(2, 1) = c0 * q / (omega * mu_f)
    m(2, 2) = 0.0_dp
    m(2, 3) = -beta(1)
    m(2, 4) = -beta(2)

    m(3, 1) = 0.0_dp
    m(3, 2) = c0 * q / (omega * epsf)
    m(3, 3) = 1.0_dp
    m(3, 4) = 1.0_dp

    m(4, 1) = 0.0_dp
    m(4, 2) = -1.0_dp
    m(4, 3) = gamma(1)
    m(4, 4) = gamma(2)

    rhs = (0.0_dp, 0.0_dp)
    if (te_incident) then
      rhs(1) = -1.0_dp
      rhs(2) = -c0 * q / (omega * mu_f)
    else
      rhs(3) = -c0 * q / (omega * epsf)
      rhs(4) = -1.0_dp
    end if

    call solve_4x4(m, rhs, x, info)
    if (info /= 0) error stop 'Reflection system became singular.'
    rcol(1) = x(1)
    rcol(2) = x(2)
  end function solve_reflection

  subroutine tensor_components(eps_par, eps_perp, phi, exx, eyy, exy)
    real(dp), intent(in) :: eps_par
    real(dp), intent(in) :: eps_perp
    real(dp), intent(in) :: phi
    real(dp), intent(out) :: exx
    real(dp), intent(out) :: eyy
    real(dp), intent(out) :: exy

    exx = eps_par * cos(phi) ** 2 + eps_perp * sin(phi) ** 2
    eyy = eps_par * sin(phi) ** 2 + eps_perp * cos(phi) ** 2
    exy = (eps_par - eps_perp) * sin(phi) * cos(phi)
  end subroutine tensor_components

  pure function identity2() result(mat)
    complex(dp) :: mat(2, 2)

    mat = (0.0_dp, 0.0_dp)
    mat(1, 1) = 1.0_dp
    mat(2, 2) = 1.0_dp
  end function identity2

  pure function decay_root(value) result(root)
    complex(dp), intent(in) :: value
    complex(dp) :: root

    root = sqrt(value)
    if (aimag(root) < 0.0_dp) root = -root
    if (abs(aimag(root)) <= 1.0e-14_dp .and. real(root, dp) < 0.0_dp) root = -root
  end function decay_root

  pure function principal_lambda(value) result(root)
    complex(dp), intent(in) :: value
    complex(dp) :: root

    root = sqrt(value)
    if (real(root, dp) < 0.0_dp) root = -root
    if (abs(real(root, dp)) <= 1.0e-14_dp .and. aimag(root) < 0.0_dp) root = -root
  end function principal_lambda

  function diagonal_reflection(kpar, omega, q_fluid, epsf, exx, eyy, eps_perp, mu_f, mu_plate) result(rmat)
    real(dp), intent(in) :: kpar
    complex(dp), intent(in) :: omega
    complex(dp), intent(in) :: q_fluid
    real(dp), intent(in) :: epsf
    real(dp), intent(in) :: exx
    real(dp), intent(in) :: eyy
    real(dp), intent(in) :: eps_perp
    real(dp), intent(in) :: mu_f
    real(dp), intent(in) :: mu_plate
    complex(dp) :: rmat(2, 2)

    complex(dp) :: kz_te
    complex(dp) :: kz_tm

    kz_te = decay_root(mu_plate * eyy * omega * omega / (c0 * c0) - kpar * kpar)
    kz_tm = decay_root(mu_plate * exx * omega * omega / (c0 * c0) - (exx / eps_perp) * kpar * kpar)

    rmat = (0.0_dp, 0.0_dp)
    rmat(1, 1) = (q_fluid / mu_f - kz_te / mu_plate) / (q_fluid / mu_f + kz_te / mu_plate)
    rmat(2, 2) = (exx * q_fluid / epsf - kz_tm) / (exx * q_fluid / epsf + kz_tm)
  end function diagonal_reflection

end module casimir_physics_twisted_plates
