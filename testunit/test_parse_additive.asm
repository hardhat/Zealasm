; test_parse_additive.asm
; Unit tests for parse_additive.
;
; Grammar: additive → multiplicative (('+' | '-') multiplicative)*
; Semantics: 16-bit addition/subtraction; if no operator, value passes through.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 18):
;   Offset  0: "3+4"    → 7   (07 00 00)
;   Offset  3: "10-3"   → 7   (07 00 00)
;   Offset  6: "1+2+3"  → 6   (06 00 00)  chained addition
;   Offset  9: "10-3-2" → 5   (05 00 00)  chained subtraction
;   Offset 12: "5+3-2"  → 6   (06 00 00)  mixed operators
;   Offset 15: "9"      → 9   (09 00 00)  passthrough

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_additive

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

    ; "3+4" → 7
    LD HL, str_3p4
    CALL parse_additive
    STORE_RESULT TEST_RESULTS, 0      ; expect 07 00 00

    ; "10-3" → 7
    LD HL, str_10m3
    CALL parse_additive
    STORE_RESULT TEST_RESULTS, 3      ; expect 07 00 00

    ; "1+2+3" → 6  (left-associative chain)
    LD HL, str_chain_add
    CALL parse_additive
    STORE_RESULT TEST_RESULTS, 6      ; expect 06 00 00

    ; "10-3-2" → 5  (left-associative chain)
    LD HL, str_chain_sub
    CALL parse_additive
    STORE_RESULT TEST_RESULTS, 9      ; expect 05 00 00

    ; "5+3-2" → 6  (mixed)
    LD HL, str_mixed
    CALL parse_additive
    STORE_RESULT TEST_RESULTS, 12     ; expect 06 00 00

    ; "9" → 9  (passthrough, no operator)
    LD HL, str_passthrough
    CALL parse_additive
    STORE_RESULT TEST_RESULTS, 15     ; expect 09 00 00

    ; Done
    CALL 0x0080     ; _sys_exit in ucsim_stub

    SECTION DATA
str_3p4:        DEFM "3+4", 0
str_10m3:       DEFM "10-3", 0
str_chain_add:  DEFM "1+2+3", 0
str_chain_sub:  DEFM "10-3-2", 0
str_mixed:      DEFM "5+3-2", 0
str_passthrough: DEFM "9", 0
