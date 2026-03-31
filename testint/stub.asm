; SPDX-FileCopyrightText: 2026 Zeal 8-bit Computer <contact@zeal8bit.com>
;
; SPDX-License-Identifier: Apache-2.0

; stub.asm - Zeal 8-bit OS emulation stub for zealwrap
;
; Assembled with z80asm, loaded at 0x0000 by zealwrap before the main binary.
;
; Port protocol (must match zealwrap.c constants):
;   OUT (0x20), cmd   -> issue syscall  (cmd = L register = Zeal syscall number)
;                        C wrapper reads HL, DE, BC for parameters
;   IN  A, (0x20)     <- status code (A)
;   IN  B, (C) C=0x21 <- count high byte  (READ/WRITE only)
;   IN  C, (C) C=0x22 <- count low byte   (READ/WRITE only)
;
; Communication area (written by zealwrap before execution starts):
;   0x0030  WORD  _boot_args_ptr  address of the args string (default 0x0100)
;   0x0032  WORD  _boot_args_cnt  0 = no args,  1 = args present
;   0x0100  ...   args string,    null-terminated, written by zealwrap
;
; The boot stub (at _boot) loads these values into DE and BC then jumps to 0x4000.
; Zeal's assemble_main entry expects: DE = args string, BC = 0 or 1.

    org 0x0000

    jp _boot                    ; 3 bytes at 0x0000

    defs 0x0008 - $, 0          ; pad RST vectors 1-7 with zeros

; ---------------------------------------------------------------------------
; RST 0x08 - Zeal OS syscall dispatcher
;
; On entry (set by Zeal API macros before RST 8):
;   L  = syscall number
;   H  = device / flags
;   DE = buffer address  (READ / WRITE)
;   BC = size / filename address (READ / WRITE / OPEN)
; ---------------------------------------------------------------------------
_syscall:
    ld a, l
    cp 15                       ; EXIT (L=15)?
    jr z, _syscall_exit

    out (0x20), a               ; send syscall; wrapper already has HL,DE,BC
    in a, (0x20)                ; A = status code
    push af                     ; save status

    ld a, l
    cp 0                        ; READ -> also return byte count
    jr z, _get_count
    cp 1                        ; WRITE -> also return byte count
    jr z, _get_count
    pop af
    ret

_syscall_exit:
    out (0x20), a               ; wrapper reads H for exit code, sets exit_requested
    halt                        ; wrapper loop exits on seeing halt

_get_count:
    ld c, 0x21
    in b, (c)                   ; B = count high byte (port 0x21)
    inc c
    in c, (c)                   ; C = count low byte  (port 0x22)
    pop af                      ; restore status in A
    ret

    defs 0x0030 - $, 0          ; pad to communication area

; ---------------------------------------------------------------------------
; Communication area - zealwrap writes args_cnt and args string here before
; starting execution.  args_ptr is fixed at 0x0100.
; ---------------------------------------------------------------------------
_boot_args_ptr: dw 0x0100       ; address of args string (always 0x0100)
_boot_args_cnt: dw 0x0000       ; zealwrap writes 0 or length in bytes here

; ---------------------------------------------------------------------------
; Boot entry point
; ---------------------------------------------------------------------------
_boot:
    ld sp, 0xFFFE
    ld de, (_boot_args_ptr)     ; DE = args string address
    ld bc, (_boot_args_cnt)     ; BC = 0 (no args) or length in bytes
    jp 0x4000
