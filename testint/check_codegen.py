#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Zeal 8-bit Computer <contact@zeal8bit.com>
# SPDX-License-Identifier: Apache-2.0

"""
check_codegen.py - Code generation regression tests for Zealasm.

For each *.asm file in codegen/ (or the files given on the command line), this
script compiles the source with zealasm (via zealwrap), disassembles the result
with  zealwrap -b 0x4000 -D  , and compares against a *.expected file.

Usage:
  python3 check_codegen.py generate [<file.asm> ...]  # build expected files
  python3 check_codegen.py check    [<file.asm> ...]  # diff against expected
  python3 check_codegen.py suite                      # check all codegen/*.asm

All paths are resolved relative to this script's directory so you can invoke it
from any working directory.
"""

import re
import sys
import subprocess
import pathlib

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
HERE     = pathlib.Path(__file__).parent.resolve()
OUTDIR   = HERE / "out"
ZEALASM  = (HERE / ".." / "bin" / "zealasm.bin").resolve()
ZEALWRAP = HERE / "zealwrap"
CODEGEN  = HERE / "codegen"

LOAD_ADDR = 0x4000


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def eprint(*args):
    print(*args, file=sys.stderr)


def run_cmd(args, **kwargs):
    return subprocess.run([str(a) for a in args], capture_output=True, **kwargs)


def compile_asm(src: pathlib.Path) -> pathlib.Path:
    """Compile src.asm via zealasm → out/<name>.bin.  Raises RuntimeError on failure."""
    OUTDIR.mkdir(exist_ok=True)
    out = OUTDIR / src.with_suffix(".bin").name
    r = run_cmd([ZEALWRAP, ZEALASM, src, out])
    combined = r.stderr.decode() + r.stdout.decode()
    # zealasm prints "error occurred" on stderr on failure
    if "error occurred" in combined or r.returncode != 0:
        raise RuntimeError(combined.strip())
    return out


def disasm_bin(binfile: pathlib.Path) -> list:
    """Disassemble binfile from LOAD_ADDR to LOAD_ADDR+size-1.

    Returns only the address lines (strips breakpoint notification and register
    dump that zealwrap prints before the disassembly).
    """
    end = LOAD_ADDR + binfile.stat().st_size - 1
    r = run_cmd([
        ZEALWRAP,
        "-b", hex(LOAD_ADDR),
        "-D", f"{hex(LOAD_ADDR)}:{hex(end)}",
        binfile,
    ])
    lines = r.stderr.decode().splitlines()
    # Keep only lines whose first token looks like a 4-digit hex address
    return [l for l in lines if re.match(r'^[0-9A-F]{4} ', l)]


# ---------------------------------------------------------------------------
# Core workflow
# ---------------------------------------------------------------------------

def generate(src: pathlib.Path) -> bool:
    try:
        out_bin = compile_asm(src)
    except RuntimeError as e:
        eprint(f"ERROR   {src.name}:\n  {e}")
        return False
    lines = disasm_bin(out_bin)
    expected_file = src.with_suffix(".expected")
    expected_file.write_text("\n".join(lines) + "\n")
    print(f"GENERATED  {src.name}  ({len(lines)} lines → {expected_file.name})")
    return True


def check(src: pathlib.Path) -> bool:
    expected_file = src.with_suffix(".expected")
    if not expected_file.exists():
        print(f"MISSING    {src.name}  (no .expected file — run 'generate' first)")
        return False
    try:
        out_bin = compile_asm(src)
    except RuntimeError as e:
        print(f"FAIL       {src.name}  (compile error)")
        eprint(f"  {e}")
        return False
    lines    = disasm_bin(out_bin)
    expected = expected_file.read_text().splitlines()
    # Trim trailing blank lines
    while expected and not expected[-1]:
        expected.pop()

    if lines == expected:
        print(f"PASS       {src.name}")
        return True

    print(f"FAIL       {src.name}")
    shown = 0
    max_lines = max(len(expected), len(lines))
    for i in range(max_lines):
        a = expected[i] if i < len(expected) else "<missing>"
        b = lines[i]    if i < len(lines)    else "<missing>"
        if a != b:
            eprint(f"  [{i+1}] expected: {a}")
            eprint(f"  [{i+1}]   actual: {b}")
            shown += 1
            if shown >= 8:
                eprint(f"  ... ({max_lines - i - 1} more lines)")
                break
    if len(expected) != len(lines):
        eprint(f"  length: expected {len(expected)} lines, got {len(lines)}")
    return False


# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------

def resolve_files(args):
    if args:
        return [pathlib.Path(a).resolve() for a in args]
    return sorted(CODEGEN.glob("*.asm"))


def main():
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        print(__doc__)
        sys.exit(0)

    mode = sys.argv[1]
    rest = sys.argv[2:]

    if mode == "suite":
        files = sorted(CODEGEN.glob("*.asm"))
    elif mode in ("generate", "check"):
        files = resolve_files(rest)
    else:
        eprint(f"Unknown mode: {mode!r}  (expected: generate / check / suite)")
        sys.exit(1)

    if not files:
        eprint("No test files found.")
        sys.exit(1)

    results = [generate(f) if mode == "generate" else check(f) for f in files]

    passed = sum(results)
    total  = len(results)
    if mode != "generate":
        print(f"\n{passed}/{total} passed")
        sys.exit(0 if passed == total else 1)


if __name__ == "__main__":
    main()
