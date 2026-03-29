# Zealasm/test/Makefile
# Unit test harness for expr.asm using ucsim_z80.
#
# ucsim_stub.asm  - z80asm syntax, assembled with z80asm, loaded at 0x0000
# test_*.asm      - z88dk-z80asm syntax,  loaded at 0x4000
# test_stubs.asm  - PUBLIC stub implementations for EXTERNs (parse_int etc.)
# ../src/expr.asm - code under test
#
# Test results are written to 0x5000 at runtime; ucsim dumps that region.
#
# Usage:
#   make               - run all tests
#   make check TEST=test_single_ops
#   make run   TEST=test_single_ops    (print actual output)
#   make generate-expected TEST=test_single_ops  (capture baseline)
#   make clean

SHELL := /bin/bash

SIM       ?= ucsim_z80
ASM_STUB  ?= z80asm
ASM       ?= z88dk-z80asm
OBJCOPY   ?= sdobjcopy

SRCDIR    := ../src
TEST      ?= test_single_ops

MAKEFLAGS += --no-print-directory

STUB_ASM    := ucsim_stub.asm
STUB_BIN    := out/ucsim_stub.bin
STUB_IHX    := out/ucsim_stub.ihx
STUB_LABELS := out/ucsim_stub.labels.txt

TEST_SRCS   := $(TEST).asm test_stubs.asm $(SRCDIR)/expr.asm
TEST_BIN    := out/$(TEST).bin
TEST_IHX    := out/$(TEST).ihx

COMMANDS    := out/$(TEST).commands.txt
ACTUAL      := out/$(TEST).actual.txt
EXPECTED    := $(TEST).expected.txt

DUMP_ADDR   ?= 0x5000
DUMP_SPACE  ?= rom
STEP_COUNT  ?= 50000

# Per-test overrides -------------------------------------------------------
ifeq ($(TEST),test_single_ops)
DUMP_BYTES  := 11
endif
ifeq ($(TEST),test_multi_ops)
DUMP_BYTES  := 8
endif
ifeq ($(TEST),test_single_of_double)
DUMP_BYTES  := 4
endif
ifeq ($(TEST),test_whitespace)
DUMP_BYTES  := 2
endif
ifeq ($(TEST),test_eof)
DUMP_BYTES  := 2
endif
ifeq ($(TEST),test_unget_token)
DUMP_BYTES  := 2
endif
ifeq ($(TEST),test_parse_primary)
DUMP_BYTES  := 13
endif
ifeq ($(TEST),test_parse_ternary)
DUMP_BYTES  := 10
endif
ifeq ($(TEST),test_parse_logor)
DUMP_BYTES  := 18
endif
ifeq ($(TEST),test_parse_logand)
DUMP_BYTES  := 18
endif
ifeq ($(TEST),test_parse_bitor)
DUMP_BYTES  := 18
endif
ifeq ($(TEST),test_parse_bitxor)
DUMP_BYTES  := 18
endif
ifeq ($(TEST),test_parse_bitand)
DUMP_BYTES  := 18
endif
ifeq ($(TEST),test_parse_equality)
DUMP_BYTES  := 18
endif
ifeq ($(TEST),test_parse_relational)
DUMP_BYTES  := 21
endif
ifeq ($(TEST),test_parse_shift)
DUMP_BYTES  := 18
endif
ifeq ($(TEST),test_parse_additive)
DUMP_BYTES  := 18
endif
ifeq ($(TEST),test_parse_unary)
DUMP_BYTES  := 21
endif
ifeq ($(TEST),test_parse_multiplicative)
DUMP_BYTES  := 27
endif

DUMP_BYTES ?= 8

# Suite --------------------------------------------------------------------
SUITE_TESTS := \
	test_single_ops \
	test_multi_ops \
	test_single_of_double \
	test_whitespace \
	test_eof \
	test_unget_token \
	test_parse_primary \
	test_parse_ternary \
	test_parse_logor \
	test_parse_logand \
	test_parse_bitor \
	test_parse_bitxor \
	test_parse_bitand \
	test_parse_equality \
	test_parse_relational \
	test_parse_shift \
	test_parse_additive \
	test_parse_unary \
	test_parse_multiplicative

SUITE_CHECK_TARGETS := $(addprefix check-,$(subst _,-,$(SUITE_TESTS)))
SHARED_TEST_ARTIFACTS := $(STUB_IHX)

.PHONY: all suite check run generate-expected clean FORCE
.SILENT: suite check run out $(STUB_BIN) $(STUB_IHX) $(TEST_BIN) $(TEST_IHX) \
         $(COMMANDS) $(ACTUAL) clean

all: suite

suite: $(SHARED_TEST_ARTIFACTS) $(SUITE_CHECK_TARGETS)

check-%: $(SHARED_TEST_ARTIFACTS) FORCE
	$(MAKE) check TEST=$(subst -,_,$*)

run-%: $(SHARED_TEST_ARTIFACTS) FORCE
	$(MAKE) run TEST=$(subst -,_,$*)

FORCE:

check: $(ACTUAL)
	if cmp -s $(ACTUAL) $(EXPECTED); then \
		printf 'PASS %s\n' '$(TEST)'; \
	else \
		printf 'FAIL %s\n' '$(TEST)' >&2; \
		printf 'Expected:\n' >&2; \
		cat $(EXPECTED) >&2; \
		printf 'Actual:\n' >&2; \
		cat $(ACTUAL) >&2; \
		exit 1; \
	fi

run: $(ACTUAL)
	@cat $(ACTUAL)

# Generate (or regenerate) the expected file from the current actual output.
generate-expected: $(ACTUAL)
	cp $(ACTUAL) $(EXPECTED)
	printf 'Generated %s\n' '$(EXPECTED)'

# Build targets ------------------------------------------------------------

out:
	mkdir -p out

# Compile ucsim stub (z80asm syntax) and capture its label listing.
$(STUB_LABELS): $(STUB_ASM) | out
	$(ASM_STUB) -L -o $(STUB_BIN) $< > /dev/null 2> $@

$(STUB_BIN): $(STUB_LABELS)
	@:

$(STUB_IHX): $(STUB_BIN)
	$(OBJCOPY) -I binary -O ihex $< $@

# Compile the test program (z88dk-z80asm syntax).
# Files: <test>.asm  test_stubs.asm  ../src/expr.asm
$(TEST_BIN): $(TEST_SRCS) | out
	$(ASM) -b -I$(SRCDIR) -Oout -o$(TEST).bin $(TEST_SRCS)

# Convert test binary to Intel HEX, relocating it to 0x4000.
$(TEST_IHX): $(TEST_BIN)
	$(OBJCOPY) -I binary -O ihex --change-addresses 0x4000 $< $@
	grep -vi '^:..00000[35]' $@ > $@.tmp
	mv $@.tmp $@

# Build the ucsim command script: tbreak at _sys_exit, step, dump, quit.
$(COMMANDS): $(TEST_IHX) $(STUB_LABELS) FORCE | out
	addr_hex=$(DUMP_ADDR); \
	addr_no_prefix=$${addr_hex#0x}; \
	end_hex=$$(printf '0x%04X' $$((0x$$addr_no_prefix + $(DUMP_BYTES) - 1))); \
	stub_exit_hex=$$(awk '/^_sys_exit:[[:space:]]+equ[[:space:]]+\$$[0-9A-Fa-f]+/ { printf "0x%s", substr($$3, 2); exit }' $(STUB_LABELS)); \
	if [ -n "$$stub_exit_hex" ]; then \
		printf 'tbreak %s\nstep %s\ndump /h %s %s %s\nquit\n' \
			"$$stub_exit_hex" "$(STEP_COUNT)" "$(DUMP_SPACE)" \
			"$(DUMP_ADDR)" "$$end_hex" > $@; \
	else \
		printf 'step %s\ndump /h %s %s %s\nquit\n' \
			"$(STEP_COUNT)" "$(DUMP_SPACE)" \
			"$(DUMP_ADDR)" "$$end_hex" > $@; \
	fi

# Run ucsim and filter the dump output to the result region.
$(ACTUAL): $(STUB_IHX) $(TEST_IHX) $(COMMANDS) FORCE
	addr_hex=$(DUMP_ADDR); \
	addr_no_prefix=$${addr_hex#0x}; \
	end_hex=$$(printf '0x%04X' $$((0x$$addr_no_prefix + $(DUMP_BYTES) - 1))); \
	$(SIM) -q -X 10M -t Z80 $(STUB_IHX) $(TEST_IHX) < $(COMMANDS) | \
		awk -v start="$(DUMP_ADDR)" -v end="$$end_hex" \
			'BEGIN { s = strtonum(start); e = strtonum(end); } \
			 /^0x[0-9a-fA-F]+[[:space:]]/ { a = strtonum($$1); if (a >= s && a <= e) print; }' | \
		sed 's/^0x[0-9a-fA-F]\{4\} //' > $@

clean:
	rm -rf out
