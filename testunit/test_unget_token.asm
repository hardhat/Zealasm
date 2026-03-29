; test_unget_token.asm
; Verify that unget_token rewinds HL to the start of the last consumed token
; so that calling get_token again returns the same token.
;
; Sequence:
;   1. get_token  on "+"  → A = TOKEN_PLUS (0x2B), stored at offset 0
;   2. unget_token        → HL rewound to start of "+"
;   3. get_token  again   → A = TOKEN_PLUS (0x2B), stored at offset 1
;
; Results: 2 bytes at TEST_RESULTS (0x5000).
;   Both bytes must be TOKEN_PLUS = '+' = 0x2B.

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN get_token
    EXTERN unget_token

_test_main:
    LD SP, 0xFFFE

    LD HL, str_plus

    ; First call
    CALL get_token
    LD (TEST_RESULTS + 0), A   ; expect TOKEN_PLUS = '+' = 0x2B

    ; Rewind
    CALL unget_token

    ; Second call on the same token
    CALL get_token
    LD (TEST_RESULTS + 1), A   ; expect TOKEN_PLUS = '+' = 0x2B

    LD L, 15
    RST 8

str_plus: DB '+', 0
