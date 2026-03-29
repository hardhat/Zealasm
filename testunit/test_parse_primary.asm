; test_parse_primary.asm
; Unit tests for parse_primary.
;
; parse_primary grammar:
;   primary → NUMBER | label | '(' ternary ')'
;
; For each case the test stores 3 bytes to TEST_RESULTS:
;   [offset+0] = E  (low byte of DE result)
;   [offset+1] = D  (high byte of DE result)
;   [offset+2] = B  (0 = success, 0x87 = ASSEMBLE_UNEXPECTED_TOKEN)
;
; The error-only case stores 1 byte (B) at its offset.
;
; Memory map (0x5000):
;   Offset  0-2  : "7"        → DE=7,  B=0
;   Offset  3-5  : "42"       → DE=42, B=0
;   Offset  6-8  : "a"        → DE=1,  B=0  (stub: 'a'-'a'+1 = 1)
;   Offset  9-11 : "(5)"      → DE=5,  B=0
;   Offset 12    : ""  (empty)→ B=0x87 (unexpected token / end of input)
;
; DUMP_BYTES = 13

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN parse_primary

; Helper: store 3-byte result {E, D, B} at (IX+0).
; Clobbers: A. Preserves IX by adding 3 after the call site, not here.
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

    ; --- Test 1: single-digit number "7" ---
    ; parse_int stub: backs up to '7', returns DE=7
    LD HL, str_7
    CALL parse_primary
    STORE_RESULT TEST_RESULTS, 0   ; expect 07 00 00

    ; --- Test 2: two-digit number "42" ---
    ; parse_int stub: backs up to '4', accumulates '2' → DE=42
    LD HL, str_42
    CALL parse_primary
    STORE_RESULT TEST_RESULTS, 3   ; expect 2A 00 00

    ; --- Test 3: single-char label "a" ---
    ; parse_label stub: 'a'-'a'+1 = 1 → DE=1
    LD HL, str_a
    CALL parse_primary
    STORE_RESULT TEST_RESULTS, 6   ; expect 01 00 00

    ; --- Test 4: parenthesised expression "(5)" ---
    ; parse_primary reads '(', calls parse_ternary→parse_primary on "5"
    ; then expects ')' → DE=5
    LD HL, str_paren5
    CALL parse_primary
    STORE_RESULT TEST_RESULTS, 9   ; expect 05 00 00

    ; --- Test 5: empty string → error (unexpected token) ---
    ; get_token returns TOKEN_ERROR; parse_primary maps it to
    ; ASSEMBLE_UNEXPECTED_TOKEN (0x87) in B.
    LD HL, str_empty
    CALL parse_primary
    LD A, B
    LD (TEST_RESULTS + 12), A     ; expect 87

    ; Exit via sys_exit (RST 8, L=15)
    LD L, 15
    RST 8

str_7:      DB '7', 0
str_42:     DB '4', '2', 0
str_a:      DB 'a', 0
str_paren5: DB '(', '5', ')', 0
str_empty:  DB 0
