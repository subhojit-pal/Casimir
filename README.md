# Casimir Platform

Modern Fortran command-line software for computing Casimir-Lifshitz observables and growing toward a broader platform for fluctuation-driven physics models.

The code now supports two study paths under `src/physics/`:

- `twisted_plates` for anisotropic twisted plates driven by tabulated dielectric data
- `drude_plasma` for the Drude/plasma controversy in isotropic metal plates with an analytic material model

Magnetic and non-magnetic response can be selected directly from the input file with `MagneticResponse = "enabled"` or `"disabled"`.

## Features

- Computes free energy density `F(a, phi)` in `J/m^2`
- Computes force density `-dF/da` in `N/m^2`
- Computes torque density `-dF/dphi` in `J/m^2/rad`
- Reads an Octopus-style input deck
- Uses a physics registry so new models can be plugged in cleanly
- Loads dielectric tables only for models that require them
- Routes magnetic and non-magnetic response through shared modern-Fortran configuration accessors
- Supports tabulated anisotropic models and analytic Drude/plasma studies
- Supports optional build-time backends for OpenMP, BLAS, LAPACK, FFTW, and MPI
- Writes per-frequency free-energy data to `Energy/casimir_free_energy.dat`

## Project layout

- `app/main.f90` thin top-level driver
- `src/base/` shared observables, build-feature reporting, and Casimir message/output helpers
- `src/core/` shared constants and numerical helpers
- `src/io/` input parsing, schema validation, and dielectric-table loading
- `src/physics/common/` shared physics helpers
- `src/physics/twisted_plates/` anisotropic twisted-plate solver
- `src/physics/drude_plasma/` analytic Drude/plasma controversy solver
- `src/physics/registry.f90` dispatch layer from `PhysicsModel` to a concrete solver
- `examples/` sample input files

## Physics selection from input

The driver is model-aware: `twisted_plates` loads a dielectric table from disk, while `drude_plasma` uses analytic material parameters and does not require tabulated data. Magnetic response is controlled in both cases through `MagneticResponse = "enabled"` or `"disabled"`.

Twisted anisotropic plates:

```text
PhysicsModel = "twisted_plates"
MagneticResponse = "disabled"
DielectricTable = "sample_dielectrics.dat"
EnergyDirectory = "Energy"
```

Drude/plasma controversy:

```text
PhysicsModel = "drude_plasma"
MagneticResponse = "disabled"
DissipationModel = "drude"
EnergyDirectory = "Energy"
PlasmaFrequencyRadS = 1.37e16
RelaxationRateRadS = 5.32e13
MatsubaraTerms = 256
```

The code writes a Casimir energy spectrum table to `EnergyDirectory/casimir_free_energy.dat`. The file contains two data columns: imaginary frequency in `rad/s` and that mode's free-energy contribution in `J/m^2`.

## Build

Default pipeline:

```bash
cd /Users/supal/Desktop/Project/Casimir
make
```

Direct CMake:

```bash
cmake -S . -B build
cmake --build build --target buildbot
```

Optional libraries stay disabled by default. They can be enabled with the build flags already supported by the project, for example:

```bash
make OPENMP=ON BLAS=ON LAPACK=ON FFTW=ON MPI=ON
```

## Run

Default input file in the current directory:

```bash
./casimir
```

Explicit model examples:

```bash
./casimir examples/sample_input.inp
./casimir examples/drude_plasma_input.inp
```

## Buildbot pipeline

The `buildbot` target now runs two smoke tests:

- twisted anisotropic plates
- Drude/plasma controversy

The smoke logs are written into the build directory and the pipeline fails if either model produces `NaN` or misses the main observables in the output.

## Notes and limitations

- The twisted-plate solver still uses the tabulated dielectric table on the imaginary-frequency axis.
- The Drude/plasma module is an analytic isotropic parallel-plate study intended for exploring the controversy around the zero-frequency contribution.
- The current version skips zero or nonpositive-frequency rows in the tabulated twisted-plate data instead of explicitly regularizing the `n = 0` Matsubara contribution.
- Optional BLAS, LAPACK, FFTW, OpenMP, and MPI support is available at build time, but the current kernels are still routed mainly through the project’s internal implementations.

## License

This project is released under the [MIT License](LICENSE).
