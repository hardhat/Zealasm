; test_parse_bitxor.asm
; Unit tests for parse_bitxor.
;
; Grammar: bitxor → bitand ('^' bitand)*
; Semantics: result is bitwise XOR of all operands (16-bit).
;            If no operator, returns operand value unchanged.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 18):
;   Offset  0: "0^0"    → 0^0   = 0   (00 00 00)
;   Offset  3: "5^3"    → 5^3   = 6   (06 00 00)  (101^011=110)
;   Offset  6: "12^3"   → 12^3  = 15  (0F 00 00)  (1100^0011=1111)
;   Offset  9: "7^7"    → 7^7   = 0   (00 00 00)
;   Offset 12: "1^2^4"  → chain = 7   (07 00 00)  (001^010=011^100=111)
;   Offset 15: "9"      → passthrough = 9  (09 00 00)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_bitxor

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

    ; "0^0" → 0
    LD HL, str_0xor0
    CALL parse_bitxor
    STORE_RESULT TEST_RESULTS, 0      ; expect 00 00 00

    ; "5^3" → 6
    LD HL, str_5xor3
    CALL parse_bitxor
    STORE_RESULT TEST_RESULTS, 3      ; expect 06 00 00

    ; "12^3" → 15
    LD HL, str_12xor3
    CALL parse_bitxor
    STORE_RESULT TEST_RESULTS, 6      ; expect 0F 00 00

    ; "7^7" → 0
    LD HL, str_7xor7
    CALL parse_bitxor
    STORE_RESULT TEST_RESULTS, 9      ; expect 00 00 00

    ; "1^2^4" → 7
    LD HL, str_chain
    CALL parse_bitxor
    STORE_RESULT TEST_RESULTS, 12     ; expect 07 00 00

    ; "9" → 9 (passthrough, no operator)
    LD HL, str_passthrough
    CALL parse_bitxor
    STORE_RESULT TEST_RESULTS, 15     ; expect 09 00 00

    ; Done
    CALL 0x0080     ; _sys_exit in ucsim_stub

    SECTION DATA
str_0xor0:      DEFM "0^0", 0
str_5xor3:      DEFM "5^3", 0
str_12xor3:     DEFM "12^3", 0
str_7xor7:      DEFM "7^7", 0
str_chain:      DEFM "1^2^4", 0
str_passthrough: DEFM "9", 0
