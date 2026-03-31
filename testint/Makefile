# Zealasm/testint/Makefile
# Builds zealwrap (C wrapper + Z80 stub) for Zealasm integration testing.
#
# Usage:
#   make            - build zealwrap and stub.bin
#   make suite      - run all integration tests
#   make check TEST=test_name
#   make run   TEST=test_name    (print actual output)
#   make generate-expected TEST=test_name
#   make clean

SHELL := /bin/bash

CC         ?= gcc
CFLAGS     ?= -O2 -Wall -Wextra
LDFLAGS    ?= -lz80ex -lz80ex_dasm
ASM_STUB   ?= z80asm

# Path to Zeal 8-bit OS headers (for assembling zealasm itself)
ifndef ZOS_PATH
$(error "Please define ZOS_PATH environment variable pointing to Zeal 8-bit OS source")
endif

SRCDIR     := ../src
BINDIR     := ../bin

MAKEFLAGS  += --no-print-directory

.PHONY: all suite check run generate-expected clean FORCE
.SILENT: suite check run

all: zealwrap stub.bin

# ---------------------------------------------------------------------------
# Build targets
# ---------------------------------------------------------------------------

# Assemble the Z80 OS stub into a flat binary
stub.bin: stub.asm
	$(ASM_STUB) -o $@ $<

# Build the C wrapper
zealwrap: zealwrap.c
	$(CC) $(CFLAGS) -o $@ $< $(LDFLAGS)

# Build zealasm.bin if not already present
$(BINDIR)/zealasm.bin:
	$(MAKE) -C .. ZOS_PATH=$(ZOS_PATH)

# ---------------------------------------------------------------------------
# Integration test harness
# ---------------------------------------------------------------------------
# Each test lives in tests/<name>/
#   source.asm        - source to assemble (or a shell snippet to generate it)
#   expected.txt      - expected stdout of the assembled binary
#
# The test pipeline:
#   1. Assemble tests/<name>/source.asm with zealasm (via zealwrap)
#      -> produces tests/<name>/out.bin
#   2. Run tests/<name>/out.bin (via zealwrap)
#      -> captures stdout
#   3. Diff against tests/<name>/expected.txt

TESTS_DIR  := tests
TEST       ?= smoke

TEST_SRC   := $(TESTS_DIR)/$(TEST)/source.asm
TEST_OUT   := $(TESTS_DIR)/$(TEST)/out.bin
TEST_ASM   := $(BINDIR)/zealasm.bin
ACTUAL     := $(TESTS_DIR)/$(TEST)/actual.txt
EXPECTED   := $(TESTS_DIR)/$(TEST)/expected.txt

check: zealwrap stub.bin $(TEST_ASM) FORCE
	mkdir -p $(TESTS_DIR)/$(TEST)
	./zealwrap $(TEST_ASM) "$(TEST_SRC) $(TEST_OUT)"
	./zealwrap $(TEST_OUT) > $(ACTUAL)
	if cmp -s $(ACTUAL) $(EXPECTED); then \
		printf 'PASS %s\n' '$(TEST)'; \
	else \
		printf 'FAIL %s\n' '$(TEST)' >&2; \
		diff -u $(EXPECTED) $(ACTUAL) >&2; \
		exit 1; \
	fi

run: zealwrap stub.bin $(TEST_ASM) FORCE
	mkdir -p $(TESTS_DIR)/$(TEST)
	./zealwrap $(TEST_ASM) "$(TEST_SRC) $(TEST_OUT)"
	./zealwrap $(TEST_OUT)

generate-expected: zealwrap stub.bin $(TEST_ASM) FORCE
	mkdir -p $(TESTS_DIR)/$(TEST)
	./zealwrap $(TEST_ASM) "$(TEST_SRC) $(TEST_OUT)"
	./zealwrap $(TEST_OUT) > $(EXPECTED)
	printf 'Generated %s\n' '$(EXPECTED)'

# Run all tests in tests/
SUITE_TESTS := $(sort $(notdir $(wildcard $(TESTS_DIR)/*/)))

suite: zealwrap stub.bin $(TEST_ASM)
	@total=0; passed=0; failed=0; \
	for t in $(SUITE_TESTS); do \
		total=$$((total+1)); \
		if $(MAKE) check TEST=$$t 2>/dev/null; then \
			passed=$$((passed+1)); \
		else \
			failed=$$((failed+1)); \
		fi; \
	done; \
	printf '\n%d/%d tests passed' $$passed $$total; \
	if [ $$failed -gt 0 ]; then printf ' (%d FAILED)' $$failed; exit 1; fi; \
	printf '\n'
	@$(MAKE) codegen

FORCE:

# ---------------------------------------------------------------------------
# Code-generation tests (compile → disassemble → compare .expected)
# ---------------------------------------------------------------------------
CODEGEN_SCRIPT := check_codegen.py
CODEGEN_DIR    := codegen

# Run all codegen/*.asm tests (compare against *.expected)
.PHONY: codegen
codegen: zealwrap stub.bin $(TEST_ASM)
	python3 $(CODEGEN_SCRIPT) suite

# (Re-)generate the *.expected baseline files from current zealasm output
.PHONY: codegen-generate
codegen-generate: zealwrap stub.bin $(TEST_ASM)
	python3 $(CODEGEN_SCRIPT) generate $(CODEGEN_DIR)/*.asm

# ---------------------------------------------------------------------------
clean:
	rm -f zealwrap stub.bin
	rm -rf out
	find $(TESTS_DIR) -name 'actual.txt' -o -name 'out.bin' 2>/dev/null | xargs rm -f || true
	find $(CODEGEN_DIR) -name '*.expected' 2>/dev/null | xargs rm -f || true
