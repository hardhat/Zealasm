; test_single_of_double.asm
; Verify that get_token returns the single-character token type when a
; potentially two-character operator is followed by a non-matching character.
;
; Each input string is "<op>+" so that get_token reads <op>, peeks '+',
; sees it is not a valid second character, un-gets '+', and returns the
; single-character token type.
;
; Results: 4 bytes at TEST_RESULTS (0x5000).
;
; Expected token constants (from expr.asm):
;   TOKEN_BITOR  = '|' = 0x7C   (|  followed by +)
;   TOKEN_BITAND = '&' = 0x26   (&  followed by +)
;   TOKEN_LT     = 'L' = 0x4C   (<  followed by +)
;   TOKEN_GT     = 'G' = 0x47   (>  followed by +)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN get_token

_test_main:
    LD SP, 0xFFFE

    LD HL, str_bitor
    CALL get_token
    LD (TEST_RESULTS + 0), A   ; expect TOKEN_BITOR  = '|' = 0x7C

    LD HL, str_bitand
    CALL get_token
    LD (TEST_RESULTS + 1), A   ; expect TOKEN_BITAND = '&' = 0x26

    LD HL, str_lt
    CALL get_token
    LD (TEST_RESULTS + 2), A   ; expect TOKEN_LT     = 'L' = 0x4C

    LD HL, str_gt
    CALL get_token
    LD (TEST_RESULTS + 3), A   ; expect TOKEN_GT     = 'G' = 0x47

    LD L, 15
    RST 8

str_bitor:  DB '|', '+', 0
str_bitand: DB '&', '+', 0
str_lt:     DB '<', '+', 0
str_gt:     DB '>', '+', 0
