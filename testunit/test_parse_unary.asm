; test_parse_unary.asm
; Unit tests for parse_unary.
;
; Grammar: unary → ('~' | '+' | '-') unary | primary
; Semantics:
;   ~x  bitwise complement (16-bit one's complement)
;   -x  two's complement negation
;   +x  identity
;   If no unary operator, delegates to parse_primary.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 21):
;   Offset  0: "~0"   → 0xFFFF        (FF FF 00)
;   Offset  3: "-5"   → 0xFFFB (-5)   (FB FF 00)
;   Offset  6: "+7"   → 7             (07 00 00)
;   Offset  9: "~~3"  → 3 (double ~)  (03 00 00)
;   Offset 12: "--4"  → 4 (double -)  (04 00 00)
;   Offset 15: "-~0"  → 1 (~0=0xFFFF, -0xFFFF=1)  (01 00 00)
;   Offset 18: "6"    → 6 (passthrough)  (06 00 00)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_unary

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

    ; "~0" → 0xFFFF
    LD HL, str_not0
    CALL parse_unary
    STORE_RESULT TEST_RESULTS, 0      ; expect FF FF 00

    ; "-5" → 0xFFFB
    LD HL, str_neg5
    CALL parse_unary
    STORE_RESULT TEST_RESULTS, 3      ; expect FB FF 00

    ; "+7" → 7
    LD HL, str_pos7
    CALL parse_unary
    STORE_RESULT TEST_RESULTS, 6      ; expect 07 00 00

    ; "~~3" → 3 (double complement)
    LD HL, str_notnot3
    CALL parse_unary
    STORE_RESULT TEST_RESULTS, 9      ; expect 03 00 00

    ; "--4" → 4 (double negation)
    LD HL, str_negneg4
    CALL parse_unary
    STORE_RESULT TEST_RESULTS, 12     ; expect 04 00 00

    ; "-~0" → 1  (~0=0xFFFF, -0xFFFF = 1)
    LD HL, str_negnot0
    CALL parse_unary
    STORE_RESULT TEST_RESULTS, 15     ; expect 01 00 00

    ; "6" → 6 (passthrough, no unary operator)
    LD HL, str_passthrough
    CALL parse_unary
    STORE_RESULT TEST_RESULTS, 18     ; expect 06 00 00

    ; Done
    CALL 0x0080     ; _sys_exit in ucsim_stub

    SECTION DATA
str_not0:       DEFM "~0", 0
str_neg5:       DEFM "-5", 0
str_pos7:       DEFM "+7", 0
str_notnot3:    DEFM "~~3", 0
str_negneg4:    DEFM "--4", 0
str_negnot0:    DEFM "-~0", 0
str_passthrough: DEFM "6", 0
