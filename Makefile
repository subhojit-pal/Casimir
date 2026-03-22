BUILD_DIR = build

configure:
	@cmake -S . -B $(BUILD_DIR)

preflight: configure
	@cmake --build $(BUILD_DIR) --target casimir_preflight

build: configure
	@cmake --build $(BUILD_DIR) --target casimir
	@printf '\nCasimir is built in the folder: %s\n' "$(CURDIR)"
	@printf 'Executable: %s/casimir\n' "$(CURDIR)"

buildbot: configure
	@cmake --build $(BUILD_DIR) --target buildbot
	@printf '\nCasimir buildbot pipeline: PASS\n'
	@printf 'Smoke log: %s/$(BUILD_DIR)/smoke.out\n' "$(CURDIR)"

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
	rm -rf $(BUILD_DIR) bin casimir casimir_solver *.mod CMakeCache.txt cmake_install.cmake

.PHONY: configure preflight build buildbot all test install pipeline run-example clean
