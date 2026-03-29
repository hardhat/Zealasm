; test_parse_logor.asm
; Unit tests for parse_logor.
;
; Grammar: logor → logand ('||' logand)*
; Semantics: result is 1 if any operand is non-zero, 0 otherwise.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 18):
;   Offset  0: "0||0"   → 0 || 0  = 0   (00 00 00)
;   Offset  3: "1||0"   → 1 || 0  = 1   (01 00 00)
;   Offset  6: "0||5"   → 0 || 5  = 1   (01 00 00)
;   Offset  9: "3||7"   → 3 || 7  = 1   (01 00 00)
;   Offset 12: "0||0||9"→ 0||0||9 = 1   (01 00 00)
;   Offset 15: "2"      → plain 2 (no operator) = 2  (02 00 00)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_logor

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

    ; "0||0" → 0
    LD HL, str_0or0
    CALL parse_logor
    STORE_RESULT TEST_RESULTS, 0      ; expect 00 00 00

    ; "1||0" → 1
    LD HL, str_1or0
    CALL parse_logor
    STORE_RESULT TEST_RESULTS, 3      ; expect 01 00 00

    ; "0||5" → 1
    LD HL, str_0or5
    CALL parse_logor
    STORE_RESULT TEST_RESULTS, 6      ; expect 01 00 00

    ; "3||7" → 1
    LD HL, str_3or7
    CALL parse_logor
    STORE_RESULT TEST_RESULTS, 9      ; expect 01 00 00

    ; "0||0||9" → 1  (chains correctly)
    LD HL, str_0or0or9
    CALL parse_logor
    STORE_RESULT TEST_RESULTS, 12     ; expect 01 00 00

    ; "2" – no operator, passes through → 2
    LD HL, str_2
    CALL parse_logor
    STORE_RESULT TEST_RESULTS, 15     ; expect 02 00 00

    LD L, 15
    RST 8

str_0or0:   DB '0', '|', '|', '0', 0
str_1or0:   DB '1', '|', '|', '0', 0
str_0or5:   DB '0', '|', '|', '5', 0
str_3or7:   DB '3', '|', '|', '7', 0
str_0or0or9: DB '0', '|', '|', '0', '|', '|', '9', 0
str_2:      DB '2', 0
