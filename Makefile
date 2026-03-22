BUILD_DIR ?= build
OPENMP ?= OFF
BLAS ?= OFF
LAPACK ?= OFF
FFTW ?= OFF
MPI ?= OFF

FEATURE_FLAGS = \
	-DCASIMIR_ENABLE_OPENMP=$(OPENMP) \
	-DCASIMIR_ENABLE_BLAS=$(BLAS) \
	-DCASIMIR_ENABLE_LAPACK=$(LAPACK) \
	-DCASIMIR_ENABLE_FFTW=$(FFTW) \
	-DCASIMIR_ENABLE_MPI=$(MPI)

configure:
	@cmake -S . -B $(BUILD_DIR) $(FEATURE_FLAGS)

preflight: configure
	@cmake --build $(BUILD_DIR) --target casimir_preflight

build: configure
	@cmake --build $(BUILD_DIR) --target casimir
	@printf '\nCasimir is built in the folder: %s\n' "$(CURDIR)"
	@printf 'Executable: %s/casimir\n' "$(CURDIR)"
	@printf 'Backends: OpenMP=%s BLAS=%s LAPACK=%s FFTW=%s MPI=%s\n' "$(OPENMP)" "$(BLAS)" "$(LAPACK)" "$(FFTW)" "$(MPI)"

buildbot: configure
	@cmake --build $(BUILD_DIR) --target buildbot
	@printf '\nCasimir buildbot pipeline: PASS\n'
	@printf 'Smoke log: %s/$(BUILD_DIR)/smoke.out\n' "$(CURDIR)"
	@printf 'Backends: OpenMP=%s BLAS=%s LAPACK=%s FFTW=%s MPI=%s\n' "$(OPENMP)" "$(BLAS)" "$(LAPACK)" "$(FFTW)" "$(MPI)"

all: buildbot

test: buildbot

install: buildbot
	@cmake --install $(BUILD_DIR)
	@printf '\nCasimir is installed in the folder: %s/bin\n' "$(CURDIR)"
	@printf 'Executable: %s/bin/casimir\n' "$(CURDIR)"

pipeline: install

run-example: build
	./casimir examples/sample_input.inp

clean:
	rm -rf $(BUILD_DIR) bin casimir casimir_solver *.mod CMakeCache.txt cmake_install.cmake build-openmp

.PHONY: configure preflight build buildbot all test install pipeline run-example clean
