; test_parse_relational.asm
; Unit tests for parse_relational.
;
; Grammar: relational → shift (('<' | '>' | '<=' | '>=') shift)*
; Semantics: result is 1 if comparison is true, 0 otherwise (unsigned 16-bit).
;            If no operator, returns operand value unchanged.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 21):
;   Offset  0: "3<5"   → 1   (01 00 00)
;   Offset  3: "5<3"   → 0   (00 00 00)
;   Offset  6: "5>3"   → 1   (01 00 00)
;   Offset  9: "3<=3"  → 1   (equal edge case for <=)  (01 00 00)
;   Offset 12: "4<=3"  → 0   (strictly greater → <= is false) (00 00 00)
;   Offset 15: "5>=3"  → 1   (01 00 00)
;   Offset 18: "4"     → 4   (passthrough) (04 00 00)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_relational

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

    ; "3<5" → 1
    LD HL, str_3lt5
    CALL parse_relational
    STORE_RESULT TEST_RESULTS, 0      ; expect 01 00 00

    ; "5<3" → 0
    LD HL, str_5lt3
    CALL parse_relational
    STORE_RESULT TEST_RESULTS, 3      ; expect 00 00 00

    ; "5>3" → 1
    LD HL, str_5gt3
    CALL parse_relational
    STORE_RESULT TEST_RESULTS, 6      ; expect 01 00 00

    ; "3<=3" → 1  (equal satisfies <=)
    LD HL, str_3le3
    CALL parse_relational
    STORE_RESULT TEST_RESULTS, 9      ; expect 01 00 00

    ; "4<=3" → 0  (greater does not satisfy <=)
    LD HL, str_4le3
    CALL parse_relational
    STORE_RESULT TEST_RESULTS, 12     ; expect 00 00 00

    ; "5>=3" → 1
    LD HL, str_5ge3
    CALL parse_relational
    STORE_RESULT TEST_RESULTS, 15     ; expect 01 00 00

    ; "4" → 4 (passthrough, no operator)
    LD HL, str_passthrough
    CALL parse_relational
    STORE_RESULT TEST_RESULTS, 18     ; expect 04 00 00

    ; Done
    CALL 0x0080     ; _sys_exit in ucsim_stub

    SECTION DATA
str_3lt5:       DEFM "3<5", 0
str_5lt3:       DEFM "5<3", 0
str_5gt3:       DEFM "5>3", 0
str_3le3:       DEFM "3<=3", 0
str_4le3:       DEFM "4<=3", 0
str_5ge3:       DEFM "5>=3", 0
str_passthrough: DEFM "4", 0
