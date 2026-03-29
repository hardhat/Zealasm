; test_parse_shift.asm
; Unit tests for parse_shift.
;
; Grammar: shift → additive (('<<' | '>>') additive)*
; Semantics: 16-bit logical shift; if no operator, value passes through.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 18):
;   Offset  0: "2<<3"     → 2<<3     = 16  (10 00 00)
;   Offset  3: "16>>2"    → 16>>2    = 4   (04 00 00)
;   Offset  6: "1<<0"     → 1<<0     = 1   (01 00 00)  shift by 0
;   Offset  9: "24>>3"    → 24>>3    = 3   (03 00 00)
;   Offset 12: "1<<2<<1"  → (1<<2)<<1 = 8  (08 00 00)  chained
;   Offset 15: "8"        → passthrough = 8 (08 00 00)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_shift

MACRO STORE_RESULT _addr, _offset
    LD A, E
    LD (_addr + _offset + 0), A
    LD A, D
    LD (_addr + _offset + 1), A
    LD A, B
    LD (_addr + _offset + 2), A
ENDM

_test_main:
    LD SP, 0xFFFE

    ; "2<<3" → 16
    LD HL, str_2shl3
    CALL parse_shift
    STORE_RESULT TEST_RESULTS, 0      ; expect 10 00 00

    ; "16>>2" → 4
    LD HL, str_16shr2
    CALL parse_shift
    STORE_RESULT TEST_RESULTS, 3      ; expect 04 00 00

    ; "1<<0" → 1  (shift by zero)
    LD HL, str_1shl0
    CALL parse_shift
    STORE_RESULT TEST_RESULTS, 6      ; expect 01 00 00

    ; "24>>3" → 3
    LD HL, str_24shr3
    CALL parse_shift
    STORE_RESULT TEST_RESULTS, 9      ; expect 03 00 00

    ; "1<<2<<1" → 8  (left-associative chain)
    LD HL, str_chain
    CALL parse_shift
    STORE_RESULT TEST_RESULTS, 12     ; expect 08 00 00

    ; "8" → 8  (passthrough, no operator)
    LD HL, str_passthrough
    CALL parse_shift
    STORE_RESULT TEST_RESULTS, 15     ; expect 08 00 00

    ; Done
    CALL 0x0080     ; _sys_exit in ucsim_stub

    SECTION DATA
str_2shl3:      DEFM "2<<3", 0
str_16shr2:     DEFM "16>>2", 0
str_1shl0:      DEFM "1<<0", 0
str_24shr3:     DEFM "24>>3", 0
str_chain:      DEFM "1<<2<<1", 0
str_passthrough: DEFM "8", 0
