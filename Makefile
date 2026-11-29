SHELL := /bin/bash
SCRIPT := safe-upgrade.sh
IMAGES ?= debian:12 debian:13 ubuntu:22.04 ubuntu:24.04 ubuntu:26.04

# Files checked by shfmt (shellcheck keeps its own list below)
SH_FILES := $(SCRIPT) \
  tests/test_helper.bash tests/stubs.bash \
  tests/integration/container-test.sh \
  tests/integration/systemd-test.sh \
  contrib/hooks/pre-upgrade-snapshot.sh
BATS_FILES := $(wildcard tests/*.bats)

.PHONY: help lint fmt fmt-check test integration check

help:
	@echo "make lint         bash -n + shellcheck + shfmt check"
	@echo "make fmt          format shell and bats files with shfmt (rewrites files)"
	@echo "make fmt-check    show shfmt formatting diffs, fail if any"
	@echo "make test         bats unit + CLI tests (needs bats)"
	@echo "make integration  end-to-end tests in Docker (IMAGES='$(IMAGES)')"
	@echo "make check        lint + test"
	@echo "Offline integration run: make integration SKIP_REAL_APT=1"

lint:
	bash -n $(SCRIPT)
	shellcheck --severity=warning $(SCRIPT) \
	  tests/integration/container-test.sh \
	  tests/integration/systemd-test.sh \
	  contrib/hooks/pre-upgrade-snapshot.sh
	$(MAKE) fmt-check

fmt:
	shfmt -w $(SH_FILES) $(BATS_FILES)

fmt-check:
	shfmt -d $(SH_FILES) $(BATS_FILES)
