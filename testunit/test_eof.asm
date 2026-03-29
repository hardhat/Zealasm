; test_eof.asm
; Verify that get_token handles end-of-string input correctly.
; On an empty string (NUL at first position), get_token must return:
;   A = TOKEN_ERROR (0x00)  – no token
;   B = 0                   – no error
;
; Results: 2 bytes at TEST_RESULTS (0x5000).
;   Offset 0: A register (token type)  → 0x00
;   Offset 1: B register (error code)  → 0x00

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN get_token

_test_main:
    LD SP, 0xFFFE

    LD HL, str_empty
    CALL get_token
    LD (TEST_RESULTS + 0), A   ; expect TOKEN_ERROR = 0x00
    LD A, B
    LD (TEST_RESULTS + 1), A   ; expect 0x00 (no error)

    LD L, 15
    RST 8

str_empty: DB 0
