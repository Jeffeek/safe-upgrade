SHELL := /bin/bash
SCRIPT := safe-upgrade.sh
IMAGES ?= debian:12 debian:13 ubuntu:22.04 ubuntu:24.04 ubuntu:26.04

# Release workflow scripts (not part of the release tarball, hence the wildcard)
RELEASE_SH := $(wildcard .github/scripts/*.sh)

# Files checked by shfmt
SH_FILES := $(SCRIPT) \
  tests/test_helper.bash tests/stubs.bash \
  tests/integration/container-test.sh \
  tests/integration/systemd-test.sh \
  contrib/hooks/pre-upgrade-snapshot.sh \
  $(RELEASE_SH)
BATS_FILES := $(wildcard tests/*.bats .github/scripts/*.bats)
# Executable scripts checked by bash -n and shellcheck (bats files are not valid bash)
CHECK_SH := $(SCRIPT) \
  tests/integration/container-test.sh \
  tests/integration/systemd-test.sh \
  contrib/hooks/pre-upgrade-snapshot.sh \
  $(RELEASE_SH)

.PHONY: help lint hygiene fmt fmt-check test integration check

help:
	@echo "make lint         hygiene + bash -n + shellcheck + shfmt check"
	@echo "make fmt          format shell and bats files with shfmt (rewrites files)"
	@echo "make fmt-check    show shfmt formatting diffs, fail if any"
	@echo "make test         bats unit + CLI tests (needs bats)"
	@echo "make integration  end-to-end tests in Docker (IMAGES='$(IMAGES)')"
	@echo "make check        lint + test"
	@echo "Offline integration run: make integration SKIP_REAL_APT=1"

lint: hygiene fmt-check
	bash -n $(CHECK_SH)
	shellcheck --severity=warning $(CHECK_SH)

# Shebang on line 1 and no CRLF line endings (the shebang and bash both break on \r).
hygiene:
	@first=$$(head -n 1 $(SCRIPT)); \
	if [ "$$first" != '#!/usr/bin/env bash' ]; then \
	  echo "$(SCRIPT): shebang must be line 1; first line bytes:"; \
	  head -n 1 $(SCRIPT) | od -c | head -n 2; \
	  exit 1; \
	fi
	@if grep -rIl $$'\r' --include='*.sh' --include='*.bash' --include='*.bats' \
	    --include='*.yml' --include='*.yaml' --include='*.md' --include='Makefile' . ; then \
	  echo "CRLF line endings found in the files listed above"; exit 1; \
	fi

fmt:
	shfmt -w $(SH_FILES) $(BATS_FILES)

fmt-check:
	shfmt -d $(SH_FILES) $(BATS_FILES)

test:
	bats --print-output-on-failure $(BATS_FILES)

integration:
	@for img in $(IMAGES); do \
	  echo "== integration: $$img =="; \
	  docker run --rm \
	    -e DEBIAN_FRONTEND=noninteractive \
	    $${SKIP_REAL_APT:+-e SKIP_REAL_APT=$$SKIP_REAL_APT} \
	    -v "$(CURDIR):/src:ro" \
	    "$$img" bash -c '\
	      set -eu; \
	      printf "#!/bin/sh\nexit 101\n" > /usr/sbin/policy-rc.d; \
	      chmod +x /usr/sbin/policy-rc.d; \
	      apt-get update -qq; \
	      apt-get install -y -qq ca-certificates util-linux >/dev/null; \
	      bash /src/tests/integration/container-test.sh' \
	    || exit 1; \
	done

check: lint test
