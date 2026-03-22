FC = gfortran
FFLAGS ?= -std=f2018 -O2 -Wall -Wextra -pedantic

SRC = \
	src/constants.f90 \
	src/io_config.f90 \
	src/dielectric_table.f90 \
	src/linear_algebra.f90 \
	src/casimir_model.f90

APP = app/casimir_cli.f90
BIN = casimir_solver

all: $(BIN)

$(BIN): $(SRC) $(APP)
	@mkdir -p build
	$(FC) $(FFLAGS) -Jbuild -o $@ $(SRC) $(APP)

run-example: $(BIN)
	./$(BIN) examples/sample_input.nml

test: $(BIN)
	./$(BIN) examples/sample_input.nml > build/smoke.out
	@if grep -qi "nan" build/smoke.out; then echo "Smoke test failed: NaN detected"; cat build/smoke.out; exit 1; fi
	@echo "Smoke test passed"
	@cat build/smoke.out

clean:
	rm -rf build *.mod $(BIN)

.PHONY: all run-example test clean
