; test_parse_multiplicative.asm
; Unit tests for parse_multiplicative.
;
; Grammar: multiplicative → unary (('*' | '/' | '%') unary)*
; Semantics: 16-bit multiply, unsigned divide, unsigned modulo.
;            If no operator, value passes through.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 27):
;   Offset  0: "3*4"     → 12              (0C 00 00)
;   Offset  3: "12/4"    → 3               (03 00 00)
;   Offset  6: "13%5"    → 3               (03 00 00)
;   Offset  9: "2*3*4"   → 24 (chained *)  (18 00 00)
;   Offset 12: "20/4/2"  → 2  (chained /)  (02 00 00)
;   Offset 15: "2*10/4"  → 5  (mixed)      (05 00 00)
;   Offset 18: "100%7"   → 2  (100=14*7+2) (02 00 00)
;   Offset 21: "0*9"     → 0  (multiply by zero) (00 00 00)
;   Offset 24: "7"       → 7  (passthrough)       (07 00 00)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_multiplicative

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

    ; "3*4" → 12
    LD HL, str_3mul4
    CALL parse_multiplicative
    STORE_RESULT TEST_RESULTS, 0      ; expect 0C 00 00

    ; "12/4" → 3
    LD HL, str_12div4
    CALL parse_multiplicative
    STORE_RESULT TEST_RESULTS, 3      ; expect 03 00 00

    ; "13%5" → 3
    LD HL, str_13mod5
    CALL parse_multiplicative
    STORE_RESULT TEST_RESULTS, 6      ; expect 03 00 00

    ; "2*3*4" → 24
    LD HL, str_chain_mul
    CALL parse_multiplicative
    STORE_RESULT TEST_RESULTS, 9      ; expect 18 00 00

    ; "20/4/2" → 2
    LD HL, str_chain_div
    CALL parse_multiplicative
    STORE_RESULT TEST_RESULTS, 12     ; expect 02 00 00

    ; "2*10/4" → 5
    LD HL, str_mixed
    CALL parse_multiplicative
    STORE_RESULT TEST_RESULTS, 15     ; expect 05 00 00

    ; "100%7" → 2  (100 = 14*7 + 2)
    LD HL, str_100mod7
    CALL parse_multiplicative
    STORE_RESULT TEST_RESULTS, 18     ; expect 02 00 00

    ; "0*9" → 0
    LD HL, str_0mul9
    CALL parse_multiplicative
    STORE_RESULT TEST_RESULTS, 21     ; expect 00 00 00

    ; "7" → 7 (passthrough)
    LD HL, str_passthrough
    CALL parse_multiplicative
    STORE_RESULT TEST_RESULTS, 24     ; expect 07 00 00

    ; Done
    CALL 0x0080     ; _sys_exit in ucsim_stub

    SECTION DATA
str_3mul4:      DEFM "3*4", 0
str_12div4:     DEFM "12/4", 0
str_13mod5:     DEFM "13%5", 0
str_chain_mul:  DEFM "2*3*4", 0
str_chain_div:  DEFM "20/4/2", 0
str_mixed:      DEFM "2*10/4", 0
str_100mod7:    DEFM "100%7", 0
str_0mul9:      DEFM "0*9", 0
str_passthrough: DEFM "7", 0
