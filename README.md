# Casimir Solver for Twisted Anisotropic Plates

Modern Fortran command-line software for computing Casimir-Lifshitz free energy, force, and torque between two twisted uniaxial anisotropic plates separated by an isotropic fluid.

The implementation follows a reflection-matrix formulation for anisotropic plates and evaluates the interaction on the imaginary-frequency axis.

## Features

- Computes free energy density `F(a, phi)` in `J/m^2`
- Computes force density `-dF/da` in `N/m^2`
- Computes torque density `-dF/dphi` in `J/m^2/rad`
- Reads a simple namelist input deck
- Reads tabulated dielectric data on the imaginary-frequency axis

## Project layout

- `src/` core Fortran modules
- `app/` command-line entry point
- `examples/` sample input files
- `test/` reserved for future validation cases

## Build

```bash
make
```

## Run

```bash
./casimir_solver examples/sample_input.nml
```

## Smoke test

```bash
make test
```

## Input format

The solver reads a namelist like [`examples/sample_input.nml`](examples/sample_input.nml):

```fortran
&simulation
  dielectric_table = "examples/sample_dielectrics.dat"
  temperature_k = 300.0
  separation_m = 8.0e-9
  plate1_twist_deg = 0.0
  plate2_twist_deg = 30.0
  mu_fluid = 1.0
  mu_plate1 = 1.0
  mu_plate2 = 1.0
  k_max_factor = 24.0
  k_steps = 240
  delta_a_m = 2.0e-11
  delta_phi_deg = 0.25
/
```

The dielectric table must contain six numeric columns:

```text
xi  eps_fluid  eps1_parallel  eps1_perp  eps2_parallel  eps2_perp
```

Blank lines and lines starting with `#` are ignored.

## Notes and limitations

- The bundled dielectric table is synthetic example data for testing the code path.
- Replace the sample dielectric table with experimentally derived or model-derived data for real calculations.
- The current version skips zero or nonpositive-frequency rows instead of explicitly regularizing the `n = 0` Matsubara contribution.
- Results are reported per unit area.
