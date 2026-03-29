; test_parse_ternary.asm
; Unit tests for parse_ternary.
;
; parse_ternary grammar:
;   ternary → logor ('?' logor ':' ternary)?
;
; The grammar is currently a chain down to parse_primary so numeric literals
; and labels work end-to-end through the call chain.
;
; For each case the test stores 3 bytes to TEST_RESULTS:
;   [offset+0] = E  (low byte of DE result)
;   [offset+1] = D  (high byte of DE result)
;   [offset+2] = B  (0 = success, 0x87 = error)
;
; The error-only case stores 1 byte (B) at its offset.
;
; Memory map (0x5000):
;   Offset 0-2  : "5"       plain number passthrough → DE=5,  B=0
;   Offset 3-5  : "1?2:3"  true  branch (condition=1) → DE=2,  B=0
;   Offset 6-8  : "0?2:3"  false branch (condition=0) → DE=3,  B=0
;   Offset 9    : "1?2"    missing colon error        → B=0x87
;
; DUMP_BYTES = 10

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_ternary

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

    ; --- Test 1: plain number "5" – no ternary operator ---
    ; parse_ternary peeks for '?', sees end-of-string, ungets it,
    ; and returns the logor result (5) unchanged.
    LD HL, str_5
    CALL parse_ternary
    STORE_RESULT TEST_RESULTS, 0   ; expect 05 00 00

    ; --- Test 2: "1?2:3" – condition TRUE ---
    ; condition = 1 (non-zero) → true branch selected → result = 2
    LD HL, str_true
    CALL parse_ternary
    STORE_RESULT TEST_RESULTS, 3   ; expect 02 00 00

    ; --- Test 3: "0?2:3" – condition FALSE ---
    ; condition = 0 (zero) → false branch selected → result = 3
    LD HL, str_false
    CALL parse_ternary
    STORE_RESULT TEST_RESULTS, 6   ; expect 03 00 00

    ; --- Test 4: "1?2" – missing colon → error ---
    ; parse_ternary reads '?', parses true branch (2), then expects ':'
    ; but finds end-of-string → ASSEMBLE_UNEXPECTED_TOKEN (0x87) in B.
    LD HL, str_no_colon
    CALL parse_ternary
    LD A, B
    LD (TEST_RESULTS + 9), A      ; expect 87

    ; Exit via sys_exit (RST 8, L=15)
    LD L, 15
    RST 8

str_5:        DB '5', 0
str_true:     DB '1', '?', '2', ':', '3', 0
str_false:    DB '0', '?', '2', ':', '3', 0
str_no_colon: DB '1', '?', '2', 0
