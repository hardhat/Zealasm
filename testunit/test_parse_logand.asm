; test_parse_logand.asm
; Unit tests for parse_logand.
;
; Grammar: logand → bitor ('&&' bitor)*
; Semantics: result is 1 if all operands are non-zero, 0 otherwise.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 18):
;   Offset  0: "1&&1"   → 1 && 1  = 1   (01 00 00)
;   Offset  3: "0&&1"   → 0 && 1  = 0   (00 00 00)
;   Offset  6: "1&&0"   → 1 && 0  = 0   (00 00 00)
;   Offset  9: "3&&7"   → 3 && 7  = 1   (01 00 00)
;   Offset 12: "1&&1&&0"→ 1&&1&&0 = 0   (00 00 00)
;   Offset 15: "5"      → plain 5 (no operator) = 5  (05 00 00)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_logand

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

    ; "1&&1" → 1
    LD HL, str_1and1
    CALL parse_logand
    STORE_RESULT TEST_RESULTS, 0      ; expect 01 00 00

    ; "0&&1" → 0
    LD HL, str_0and1
    CALL parse_logand
    STORE_RESULT TEST_RESULTS, 3      ; expect 00 00 00

    ; "1&&0" → 0
    LD HL, str_1and0
    CALL parse_logand
    STORE_RESULT TEST_RESULTS, 6      ; expect 00 00 00

    ; "3&&7" → 1  (both non-zero → 1)
    LD HL, str_3and7
    CALL parse_logand
    STORE_RESULT TEST_RESULTS, 9      ; expect 01 00 00

    ; "1&&1&&0" → 0  (chains correctly)
    LD HL, str_1and1and0
    CALL parse_logand
    STORE_RESULT TEST_RESULTS, 12     ; expect 00 00 00

    ; "5" – no operator, passes through → 5
    LD HL, str_5
    CALL parse_logand
    STORE_RESULT TEST_RESULTS, 15     ; expect 05 00 00

    LD L, 15
    RST 8

str_1and1:    DB '1', '&', '&', '1', 0
str_0and1:    DB '0', '&', '&', '1', 0
str_1and0:    DB '1', '&', '&', '0', 0
str_3and7:    DB '3', '&', '&', '7', 0
str_1and1and0: DB '1', '&', '&', '1', '&', '&', '0', 0
str_5:        DB '5', 0
