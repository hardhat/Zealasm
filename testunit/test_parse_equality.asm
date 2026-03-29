; test_parse_equality.asm
; Unit tests for parse_equality.
;
; Grammar: equality → relational (('==' | '!=') relational)*
; Semantics: result is 1 if comparison is true, 0 otherwise.
;            If no operator, returns operand value unchanged.
;
; Each case stores 3 bytes at TEST_RESULTS:
;   [offset+0] = E  (low byte of result)
;   [offset+1] = D  (high byte of result)
;   [offset+2] = B  (0=success, 0x87=error)
;
; Cases (DUMP_BYTES = 18):
;   Offset  0: "2==2"     → 1            (01 00 00)
;   Offset  3: "2==3"     → 0            (00 00 00)
;   Offset  6: "2!=3"     → 1            (01 00 00)
;   Offset  9: "2!=2"     → 0            (00 00 00)
;   Offset 12: "1==1==1"  → (1==1)==1=1  (01 00 00)
;   Offset 15: "7"        → passthrough  (07 00 00)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_equality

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

    ; "2==2" → 1
    LD HL, str_2eq2
    CALL parse_equality
    STORE_RESULT TEST_RESULTS, 0      ; expect 01 00 00

    ; "2==3" → 0
    LD HL, str_2eq3
    CALL parse_equality
    STORE_RESULT TEST_RESULTS, 3      ; expect 00 00 00

    ; "2!=3" → 1
    LD HL, str_2ne3
    CALL parse_equality
    STORE_RESULT TEST_RESULTS, 6      ; expect 01 00 00

    ; "2!=2" → 0
    LD HL, str_2ne2
    CALL parse_equality
    STORE_RESULT TEST_RESULTS, 9      ; expect 00 00 00

    ; "1==1==1" → (1==1)==1 = 1==1 = 1
    LD HL, str_chain
    CALL parse_equality
    STORE_RESULT TEST_RESULTS, 12     ; expect 01 00 00

    ; "7" → 7 (passthrough, no operator)
    LD HL, str_passthrough
    CALL parse_equality
    STORE_RESULT TEST_RESULTS, 15     ; expect 07 00 00

    ; Done
    CALL 0x0080     ; _sys_exit in ucsim_stub

    SECTION DATA
str_2eq2:       DEFM "2==2", 0
str_2eq3:       DEFM "2==3", 0
str_2ne3:       DEFM "2!=3", 0
str_2ne2:       DEFM "2!=2", 0
str_chain:      DEFM "1==1==1", 0
str_passthrough: DEFM "7", 0
