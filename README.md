# Casimir Solver for Twisted Anisotropic Plates

Modern Fortran command-line software for computing Casimir-Lifshitz free energy, force, and torque between two twisted uniaxial anisotropic plates separated by an isotropic fluid.

The implementation follows a reflection-matrix formulation for anisotropic plates and evaluates the interaction on the imaginary-frequency axis.

## Features

- Computes free energy density `F(a, phi)` in `J/m^2`
- Computes force density `-dF/da` in `N/m^2`
- Computes torque density `-dF/dphi` in `J/m^2/rad`
- Reads an Octopus-style `*.inp` input deck
- Reads tabulated dielectric data on the imaginary-frequency axis

## Project layout

- `src/` core Fortran modules
- `app/` command-line entry point
- `examples/` sample input files
- `test/` reserved for future validation cases

## Build

CMake-style build:

```bash
cmake -S . -B build
cmake --build build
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

## Run

```bash
./casimir
```

If a local file named `inp` exists, the executable reads it automatically and prints a formatted startup banner, compiler information, README reference, license reference, and the numerical results to standard output.

## Smoke test

```bash
make test
```

A successful build prints a friendly message with the folder and executable path. The install step also prints the final `bin/casimir` location.

## Input format

If no argument is given, the solver reads a local file named `inp` in the current run directory.

You can also pass an explicit file path, for example `./casimir examples/sample_input.inp`.

A sample Octopus-style input deck is provided at [`examples/sample_input.inp`](examples/sample_input.inp):

```text
# Octopus-style input for the Casimir anisotropic-plate solver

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

The parser accepts plain `key = value` entries and also supports simple `%Block ... %EndBlock` sections for Octopus-like layouts.

The dielectric table must contain six numeric columns:

```text
xi  eps_fluid  eps1_parallel  eps1_perp  eps2_parallel  eps2_perp
```

Blank lines and lines starting with `#` or `!` are ignored.

A typical external run directory can contain:

```text
inp
sample_dielectrics.dat
```

Relative data-file paths are resolved from the directory that contains the input file, so keeping `inp` and the dielectric file together works naturally.

and then be launched with:

```bash
/Users/supal/Desktop/Project/casimir_app/casimir > out
```

This writes the full startup banner, compiler information, and numerical results to a file named `out`.

## Notes and limitations

- The bundled dielectric table is synthetic example data for testing the code path.
- Replace the sample dielectric table with experimentally derived or model-derived data for real calculations.
- The current version skips zero or nonpositive-frequency rows instead of explicitly regularizing the `n = 0` Matsubara contribution.
- Results are reported per unit area.
## License

This project is released under the [MIT License](LICENSE).

