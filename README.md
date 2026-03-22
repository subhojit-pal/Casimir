# Casimir Platform

Modern Fortran command-line software for computing Casimir-Lifshitz observables and growing toward a broader platform for fluctuation-driven physics models.

The current implementation ships with one physics module for two twisted uniaxial anisotropic plates separated by an isotropic fluid. The code is now organized so additional physics modules can be added under `src/physics/<model_name>/` and selected through the input file instead of changing the main program.

## Features

- Computes free energy density `F(a, phi)` in `J/m^2`
- Computes force density `-dF/da` in `N/m^2`
- Computes torque density `-dF/dphi` in `J/m^2/rad`
- Reads an Octopus-style input deck
- Reads tabulated dielectric data on the imaginary-frequency axis
- Uses a physics registry so new models can be plugged in cleanly

## Project layout

- `app/main.f90` thin top-level driver
- `src/base/` shared observables and runtime output helpers
- `src/core/` shared constants and numerical helpers
- `src/io/` input parsing, schema validation, and dielectric-table loading
- `src/physics/registry.f90` dispatch layer from `PhysicsModel` to a concrete solver
- `src/physics/twisted_plates/` current twisted-plate Casimir model
- `examples/` sample input files
- `test/` reserved for future validation cases

## Build

CMake-style build:

```bash
cmake -S . -B build
cmake --build build
```

Buildbot-style verified pipeline:

```bash
cmake --build build --target buildbot
```

Install to `bin/` inside the project:

```bash
cmake --install build
```

Compatibility wrapper:

```bash
make
make install
```

Useful wrapper targets:

```bash
make preflight
make build
make buildbot
make pipeline
```

## Run

```bash
./casimir
```

If a local file named `inp` exists, the executable reads it automatically and prints a formatted startup banner, compiler information, README reference, license reference, and the numerical results to standard output.

You can also pass an explicit file path, for example:

```bash
./casimir examples/sample_input.inp
```

A typical external run directory can contain:

```text
inp
sample_dielectrics.dat
```

and be launched with:

```bash
/Users/supal/Desktop/Project/Casimir/casimir > out
```

This writes the blue Casimir banner, compiler information, and numerical results to a file named `out`.

## Buildbot pipeline

The project now has a small Octopus-style buildbot flow:

1. `preflight` checks the source tree, sample input deck, dielectric table, and configured Fortran compiler
2. `build` compiles the executable
3. `smoke test` runs the sample deck through CTest and fails if the output contains `NaN` or is missing the main observables

Run it with:

```bash
make buildbot
```

or directly through CMake:

```bash
cmake --build build --target buildbot
```

The smoke log is written to `build/smoke.out`. A successful build prints a friendly message with the folder and executable path. The install step also prints the final `bin/casimir` location.

## Input format

If no argument is given, the solver reads a local file named `inp` in the current run directory.

A sample input deck is provided at [`examples/sample_input.inp`](examples/sample_input.inp):

```text
# Octopus-style input for the Casimir platform

PhysicsModel = "twisted_plates"
DielectricTable = "sample_dielectrics.dat"
TemperatureK = 300.0
SeparationM = 8.0e-9
Plate1TwistDeg = 0.0
Plate2TwistDeg = 30.0
MuFluid = 1.0
MuPlate1 = 1.0
MuPlate2 = 1.0
KMaxFactor = 24.0
KSteps = 240
DeltaAM = 2.0e-11
DeltaPhiDeg = 0.25
```

The parser accepts plain `key = value` entries and simple `%Block ... %EndBlock` sections for Octopus-like layouts. The `PhysicsModel` keyword selects the registered solver. Right now the available model is:

```text
twisted_plates
```

The dielectric table must contain six numeric columns:

```text
xi  eps_fluid  eps1_parallel  eps1_perp  eps2_parallel  eps2_perp
```

Blank lines and lines starting with `#` or `!` are ignored. Relative data-file paths are resolved from the directory that contains the input file, so keeping `inp` and the dielectric file together works naturally.

## Notes and limitations

- The bundled dielectric table is synthetic example data for testing the code path.
- Replace the sample dielectric table with experimentally derived or model-derived data for real calculations.
- The current version skips zero or nonpositive-frequency rows instead of explicitly regularizing the `n = 0` Matsubara contribution.
- Results are reported per unit area.

## License

This project is released under the [MIT License](LICENSE).
