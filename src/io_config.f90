module io_config
  use constants, only : dp, pi
  implicit none
  private

  type, public :: simulation_config
    character(len=:), allocatable :: dielectric_table
    real(dp) :: temperature_k = 300.0_dp
    real(dp) :: separation_m = 10.0e-9_dp
    real(dp) :: plate1_twist_deg = 0.0_dp
    real(dp) :: plate2_twist_deg = 30.0_dp
    real(dp) :: mu_fluid = 1.0_dp
    real(dp) :: mu_plate1 = 1.0_dp
    real(dp) :: mu_plate2 = 1.0_dp
    real(dp) :: k_max_factor = 25.0_dp
    integer :: k_steps = 400
    real(dp) :: delta_a_m = 1.0e-11_dp
    real(dp) :: delta_phi_deg = 0.1_dp
  contains
    procedure :: plate1_twist_rad
    procedure :: plate2_twist_rad
    procedure :: delta_phi_rad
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

  subroutine read_config(path, cfg)
    character(len=*), intent(in) :: path
    type(simulation_config), intent(out) :: cfg

    character(len=1024) :: dielectric_table
    real(dp) :: temperature_k
    real(dp) :: separation_m
    real(dp) :: plate1_twist_deg
    real(dp) :: plate2_twist_deg
    real(dp) :: mu_fluid
    real(dp) :: mu_plate1
    real(dp) :: mu_plate2
    real(dp) :: k_max_factor
    integer :: k_steps
    real(dp) :: delta_a_m
    real(dp) :: delta_phi_deg
    integer :: unit
    integer :: ios

    namelist /simulation/ dielectric_table, temperature_k, separation_m, &
      plate1_twist_deg, plate2_twist_deg, mu_fluid, mu_plate1, mu_plate2, &
      k_max_factor, k_steps, delta_a_m, delta_phi_deg

    dielectric_table = ""
    temperature_k = cfg%temperature_k
    separation_m = cfg%separation_m
    plate1_twist_deg = cfg%plate1_twist_deg
    plate2_twist_deg = cfg%plate2_twist_deg
    mu_fluid = cfg%mu_fluid
    mu_plate1 = cfg%mu_plate1
    mu_plate2 = cfg%mu_plate2
    k_max_factor = cfg%k_max_factor
    k_steps = cfg%k_steps
    delta_a_m = cfg%delta_a_m
    delta_phi_deg = cfg%delta_phi_deg

    open(newunit=unit, file=path, status="old", action="read", iostat=ios)
    if (ios /= 0) error stop "Unable to open configuration file."

    read(unit, nml=simulation, iostat=ios)
    close(unit)
    if (ios /= 0) error stop "Unable to parse configuration namelist."
    if (len_trim(dielectric_table) == 0) error stop "dielectric_table must be set."

    cfg%dielectric_table = trim(dielectric_table)
    cfg%temperature_k = temperature_k
    cfg%separation_m = separation_m
    cfg%plate1_twist_deg = plate1_twist_deg
    cfg%plate2_twist_deg = plate2_twist_deg
    cfg%mu_fluid = mu_fluid
    cfg%mu_plate1 = mu_plate1
    cfg%mu_plate2 = mu_plate2
    cfg%k_max_factor = k_max_factor
    cfg%k_steps = max(20, k_steps + mod(k_steps, 2))
    cfg%delta_a_m = delta_a_m
    cfg%delta_phi_deg = delta_phi_deg
  end subroutine read_config

end module io_config
