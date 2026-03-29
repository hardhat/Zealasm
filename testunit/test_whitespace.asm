; test_whitespace.asm
; Verify that get_token skips leading spaces and tabs and returns the token
; for the first non-whitespace character.
;
; Results: 2 bytes at TEST_RESULTS (0x5000).
;   Offset 0: token type for "   +" (three spaces then '+') → TOKEN_PLUS  = 0x2B
;   Offset 1: token type for "\t-"  (one tab     then '-') → TOKEN_MINUS = 0x2D

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN get_token

_test_main:
    LD SP, 0xFFFE

    ; Three leading spaces before '+'
    LD HL, str_spaces_plus
    CALL get_token
    LD (TEST_RESULTS + 0), A   ; expect TOKEN_PLUS  = '+' = 0x2B

    ; One leading tab before '-'
    LD HL, str_tab_minus
    CALL get_token
    LD (TEST_RESULTS + 1), A   ; expect TOKEN_MINUS = '-' = 0x2D

    LD L, 15
    RST 8

str_spaces_plus: DB ' ', ' ', ' ', '+', 0
str_tab_minus:   DB '\t', '-', 0
