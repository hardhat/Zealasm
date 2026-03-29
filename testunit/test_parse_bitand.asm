; test_parse_bitand.asm
; Unit tests for parse_bitand.
;
; Grammar: bitand → equality ('&' equality)*
; Semantics: result is bitwise AND of all operands (16-bit).
;            If no operator, returns operand value unchanged.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 18):
;   Offset  0: "0&0"    → 0&0   = 0   (00 00 00)
;   Offset  3: "5&3"    → 5&3   = 1   (01 00 00)  (101&011=001)
;   Offset  6: "12&3"   → 12&3  = 0   (00 00 00)  (1100&0011=0000)
;   Offset  9: "7&5"    → 7&5   = 5   (05 00 00)  (111&101=101)
;   Offset 12: "7&5&4"  → chain = 4   (04 00 00)  (111&101=101, 101&100=100)
;   Offset 15: "9"      → passthrough = 9  (09 00 00)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_bitand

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

    ; "0&0" → 0
    LD HL, str_0and0
    CALL parse_bitand
    STORE_RESULT TEST_RESULTS, 0      ; expect 00 00 00

    ; "5&3" → 1
    LD HL, str_5and3
    CALL parse_bitand
    STORE_RESULT TEST_RESULTS, 3      ; expect 01 00 00

    ; "12&3" → 0
    LD HL, str_12and3
    CALL parse_bitand
    STORE_RESULT TEST_RESULTS, 6      ; expect 00 00 00

    ; "7&5" → 5
    LD HL, str_7and5
    CALL parse_bitand
    STORE_RESULT TEST_RESULTS, 9      ; expect 05 00 00

    ; "7&5&4" → 4
    LD HL, str_chain
    CALL parse_bitand
    STORE_RESULT TEST_RESULTS, 12     ; expect 04 00 00

    ; "9" → 9 (passthrough, no operator)
    LD HL, str_passthrough
    CALL parse_bitand
    STORE_RESULT TEST_RESULTS, 15     ; expect 09 00 00

    ; Done
    CALL 0x0080     ; _sys_exit in ucsim_stub

    SECTION DATA
str_0and0:      DEFM "0&0", 0
str_5and3:      DEFM "5&3", 0
str_12and3:     DEFM "12&3", 0
str_7and5:      DEFM "7&5", 0
str_chain:      DEFM "7&5&4", 0
str_passthrough: DEFM "9", 0
