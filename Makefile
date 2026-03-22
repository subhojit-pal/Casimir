BUILD_DIR = build

all:
	@cmake -S . -B $(BUILD_DIR)
	@cmake --build $(BUILD_DIR)
	@printf '\nCasimir is built in the folder: %s\n' "$(CURDIR)"
	@printf 'Executable: %s/casimir\n' "$(CURDIR)"

install: all
	@cmake --install $(BUILD_DIR)
	@printf '\nCasimir is installed in the folder: %s/bin\n' "$(CURDIR)"
	@printf 'Executable: %s/bin/casimir\n' "$(CURDIR)"

run-example: all
	./casimir examples/sample_input.inp

test: all
	./casimir examples/sample_input.inp > $(BUILD_DIR)/smoke.out
	@if grep -qi "nan" $(BUILD_DIR)/smoke.out; then echo "Smoke test failed: NaN detected"; cat $(BUILD_DIR)/smoke.out; exit 1; fi
	@echo "Smoke test passed"
	@cat $(BUILD_DIR)/smoke.out

clean:
	rm -rf $(BUILD_DIR) bin casimir casimir_solver *.mod CMakeCache.txt cmake_install.cmake

.PHONY: all install run-example test clean
