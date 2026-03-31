# Integration tests of Zealasm

To do integration tests on the host computer, we will use an emulation wrapper that provides the Zeal-8-bit-OS calls needed to run Zealasm.

It uses libz80ex-dev package under Ubuntu to provide the Z80 emulation, with a wrapper that follows the syntax:

zealwrap Zealasm.bin testsource.asm

ie:
zealwrap [&lt;extra parameters&gt;] &lt;Zeal binary to load at 0x4000&gt; &lt;command line parameters for zeal binary&gt;

For extra parameters, that would include:
| Parameter | Description |
| --- | --- |
| `-b` or `--breakpoint` address | Sets a breakpoint at the specified address in decimal or C-style hexadecimal, halts emulation |
| `-r` or `--registers` | Dumps all registers on exit |
| `-d` start:end | Dumps a range of memory (if not colon is given, dump 16 bytes) on exit |

For stdin and stdout, it uses port 0x10 from the OS stub.

For file I/O it accesses local files in the local file system through communication between the OS stub and the emulation wrapper.

The emulation wrapper, does the exit tasks, and exits if it encounters a Z80 halt instruction, or as a result of calling the OS exit function (RST 8 with L=15 and H=status code).  It passes through the status code.

---

## Implementation checklist

### 1 — Directory and build infrastructure

- [x] Create `testint/Makefile` that builds `zealwrap` from `zealwrap.c` and `stub.asm`, linking against `-lz80ex`.
- [x] `stub.asm` is assembled with `z80asm` to a flat binary `stub.bin` (origin 0x0000).
- [x] `Makefile` also has a `suite` target that runs the suite of integration tests (shell scripts or a small test runner).

### 2 — Port protocol (shared contract between stub and wrapper)

Define these constants in both `stub.asm` and `zealwrap.c`:

```
PORT_SYSCALL = 0x20   ; OUT (PORT_SYSCALL), A  →  issue command
                      ; IN  A, (PORT_SYSCALL)  ←  read result byte
```

Command byte sent via `OUT` mirrors the Zeal syscall `L` value:

| L  | Syscall | Parameters read from Z80 regs by wrapper |
|----|---------|------------------------------------------|
|  0 | READ    | H=dev, DE=buf addr, BC=size              |
|  1 | WRITE   | H=dev, DE=buf addr, BC=size              |
|  2 | OPEN    | BC=filename addr, H=flags                |
|  3 | CLOSE   | H=dev                                    |
|  6 | SEEK    | H=dev, DE=offset, BC=whence              |
| 15 | EXIT    | H=exit code                              |

For syscalls that return a byte count, the stub reads it back via two additional `IN r,(C)` instructions:

```z80
    LD   C, 0x21
    IN   B, (C)     ; high byte of count from port 0x21
    INC  C
    IN   C, (C)     ; low byte of count from port 0x22
```

The wrapper stores the high byte of the count in a `pending_count_hi` variable (returned by `pread(0x21)`) and the low byte in `pending_count_lo` (returned by `pread(0x22)`).  The status byte is still returned by `pread(0x20)` as before.

Port 0x10 is used for single-character stdin/stdout in stub loops (compatible with existing ucsim stubs).

### 3 — OS stub (`stub.asm`)

- [x] Origin 0x0000. Reserve RST vectors: place a `jp rst8_handler` at address 0x0008 (RST 0x8).
- [x] `rst8_handler`: reads `L` register (already set by the Zeal API macros), loads it into `A`, issues `OUT (0x20), A` to send the command, then reads `IN A, (0x20)` to get the return value, stores it in `A`, and returns (`ret`).
- [x] For WRITE to DEV_STDOUT (H=0) or DEV_STDERR: the stub may loop byte-by-byte `OUT (0x10), A` instead of going through port 0x20, for simplicity.  The C wrapper's `pwrite(0x10)` callback writes the byte to `stdout`.
- [x] For READ from DEV_STDIN (H=1): loop `IN A, (0x10)`, store into Z80 memory at DE, count bytes in BC; the wrapper's `pread(0x10)` callback reads one byte from `stdin`.
- [x] After each OUT/IN exchange, the stub populates `A` (return code) and, where the Zeal API requires, `BC` (bytes transferred).  Returns to caller via `ret`.
- [x] EXIT (L=15): issue `OUT (0x20), A`, then execute `HALT` (the C wrapper will catch the halt and exit with the code H contained in the last OUT).

### 4 — C wrapper (`zealwrap.c`)

- [x] Allocate a 64 KB `uint8_t mem[65536]` array for Z80 memory.
- [x] Load `stub.bin` into `mem[0x0000]`.
- [x] Load the Zeal binary (first positional argument) into `mem[0x4000]`.
- [x] Call `z80ex_create()` with:
  - `mread_cb`: returns `mem[addr]`.
  - `mwrite_cb`: sets `mem[addr] = value`.
  - `pwrite_cb(port=0x20, value=cmd)`: dispatch table — call `z80ex_get_reg()` to read HL/DE/BC, perform the host operation, store result in a `pending_result` variable.
  - `pread_cb(port=0x20)`: return `pending_result`.
  - `pread_cb(port=0x21)`: return `pending_count_hi`.
  - `pread_cb(port=0x22)`: return `pending_count_lo`.
  - `pwrite_cb(port=0x10, value=ch)`: `fputc(ch, stdout)`.
  - `pread_cb(port=0x10)`: `fgetc(stdin)` (block until available).
- [x] Set `PC` to `0x0000` (boot stub sets up SP and args then jumps to 0x4000).
- [x] Main loop: call `z80ex_step()` until `z80ex_doing_halt()` is true or `exit_requested` flag is set by the EXIT handler.
- [x] Maintain a small file-descriptor table mapping Zeal dev numbers (2–N) to host `FILE *` pointers.  Dev 0 → stdout, dev 1 → stdin.

**Syscall handlers in the pwrite callback:**

- [x] `OPEN` (cmd=2): read null-terminated filename string from `mem` starting at `z80ex_get_reg(regBC)`, call `fopen()` with translated flags (from H), allocate next dev number, store `FILE *` in table, set `pending_result = dev_number`.
- [x] `CLOSE` (cmd=3): `fclose()` the dev, set `pending_result = ERR_SUCCESS`.
- [x] `READ` (cmd=0): `fread()` up to BC bytes from dev into `&mem[DE]`; set `pending_result = ERR_SUCCESS`, `pending_count_hi = actual_count >> 8`, `pending_count_lo = actual_count & 0xff`.
- [x] `WRITE` (cmd=1): `fwrite()` BC bytes from `mem[DE]` to dev; set `pending_result = ERR_SUCCESS`, `pending_count_hi/lo` to actual bytes written.
- [x] `SEEK` (cmd=6): `fseek()` on dev, set `pending_result = ERR_SUCCESS`.
- [x] `EXIT` (cmd=15): store `z80ex_get_reg(regHL) >> 8` (the H register) as the process exit code, set `exit_requested = 1`.

### 5 — Argument parsing and debug features

- [x] Parse positional args: `zealwrap [options] <binary.bin> [args...]`.  Pass remaining args to the Z80 program as a space-joined string at a known memory address (0x0100); store its address in DE and count (0 or 1) in BC before jumping to 0x4000.
- [x] `-b addr` / `--breakpoint addr`: after each `z80ex_step()`, compare PC; if matched, print registers (same as `-r`) and stop.
- [x] `-r` / `--registers`: on exit, dump all registers using `z80ex_get_reg()` for AF, BC, DE, HL, AF', BC', DE', HL', IX, IY, SP, PC, I, R, IM, IFF1, IFF2.
- [x] `-d start[:end]` / `--dump start[:end]`: on exit, hex-dump `mem[start..end]` (default 16 bytes if no end given).
- [x] `-D` / `--dasm start[:end]`: on exit, disassemble the range using `z80ex_dasm()`.

### 6 — Integration test harness

- [x] `Makefile` `check`/`run`/`generate-expected` targets assemble a `source.asm` with zealasm (via zealwrap) then run the output binary (via zealwrap) and diff against `expected.txt`.
- [x] `make suite` target runs all tests under `tests/*/` and reports pass/fail counts.
- [ ] Add initial integration tests mirroring the Phase 8 tests in `expr.md`: `LD A, 4*3-1`, `DW 4+3`, `DB ~0 & 0xff`, `LD HL, label_end - label_start`, etc.

## Zealasm Code Generation testing

Code generation tests live in `codegen/` and are run by `check_codegen.py`.
Each test compiles a `.asm` source with zealasm (via zealwrap), disassembles
the output binary with `zealwrap -b 0x4000 -D ...`, and diffs against the
`.expected` file generated by `make codegen-generate`.

```
make codegen            # run all 15 codegen tests
make codegen-generate   # (re-)generate .expected baselines
python3 check_codegen.py check codegen/foo.asm   # single test
```

### Notes on zealasm limitations discovered during test authoring

- `(IX-n)` / `(IY-n)` negative-displacement syntax is **not** supported;
  use `(IX+0xNN)` with the two's-complement byte value instead.
- `.db` / `.dw` directives accept **one value per statement** only.

### Instruction groups covered

- [x] 8-bit loads — `ld_8bit.asm` (LD r,r' · LD r,n · LD r,(HL) · LD A,(BC/DE/nn) · LD A,I/R)
- [x] 16-bit loads — `ld_16bit.asm` (LD rr,nn · LD rr,(nn) · LD (nn),rr · LD SP,HL/IX/IY · PUSH/POP)
- [x] Indexed loads — `ld_idx.asm` (LD r,(IX/IY+d) · LD (IX/IY+d),r · LD (IX/IY+d),n)
- [x] 8-bit arithmetic — `arith8.asm` (ADD/ADC/SUB/SBC/AND/OR/XOR/CP — regs, imm, (HL), indexed)
- [x] 16-bit arithmetic — `arith16.asm` (ADD/ADC/SBC HL,rr · ADD IX/IY,rr · INC/DEC rr)
- [x] INC/DEC 8-bit — `inc_dec.asm` (INC/DEC r · (HL) · (IX+d) · (IY+d))
- [x] Jumps — `jumps.asm` (JP nn · JP cc,nn · JP (HL/IX/IY) · JR · JR cc · DJNZ)
- [x] Calls & returns — `calls.asm` (CALL nn · CALL cc,nn · RET · RET cc · RETI · RETN · RST)
- [x] Rotate & shift — `rotate_shift.asm` (RLCA/RRCA/RLA/RRA · RLC/RRC/RL/RR/SLA/SRA/SRL r/(HL)/indexed)
- [x] Bit operations — `bit_ops.asm` (BIT/SET/RES b,r · b,(HL) · b,(IX+d) · b,(IY+d))
- [x] Exchange — `exchange.asm` (EX AF,AF' · EXX · EX DE,HL · EX (SP),HL/IX/IY)
- [x] Block ops — `block.asm` (LDI/LDIR/LDD/LDDR · CPI/CPIR/CPD/CPDR · INI/INIR/IND/INDR · OUTI/OTIR/OUTD/OTDR)
- [x] I/O — `io.asm` (IN A,(n) · IN r,(C) · OUT (n),A · OUT (C),r)
- [x] Miscellaneous — `misc.asm` (NOP/HALT/DI/EI/CCF/SCF/DAA/CPL/NEG/RLD/RRD/IM 0,1,2/SYSC)
- [x] Directives — `directives.asm` (DB · DW · DM · DS)
