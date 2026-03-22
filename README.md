# Casimir Solver for Twisted Anisotropic Plates

This project implements a Modern Fortran command-line solver for the supplementary formulas in `/Users/supal/Downloads/ACS_anisotropic_plates-3.pdf`.

The current version computes:

- Casimir-Lifshitz free energy density `F(a, phi)` in `J/m^2`
- Force density / pressure `-dF/da` in `N/m^2`
- Torque density `-dF/dphi` in `J/m^2/rad`

## Model assumptions

- The dielectric response is supplied on the imaginary-frequency axis.
- The dielectric table is interpreted as Matsubara samples ordered from `n = 0`.
- Scalar permeabilities are supported, with defaults `mu = 1`.
- Results are per unit area.
- Exactly zero-frequency rows are currently skipped unless you add a dedicated `n = 0` regularization for your material model.

## Input files

The program reads a namelist file like [sample_input.nml](/Users/supal/Documents/New project/examples/sample_input.nml):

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

## Build

```bash
make
```

## Run

```bash
./casimir_solver examples/sample_input.nml
```

## Notes

- The bundled dielectric table is a synthetic example for exercising the code path, not a validated materials dataset.
- For production work, replace it with material data derived from experiment or a dispersion model on the imaginary axis.
- If your workflow depends on the exact `n = 0` Matsubara contribution, treat this code as a starting point and add the proper zero-mode limit for your chosen materials.
