; test_single_ops.asm
; Verify that get_token returns the correct token type for each single-character
; operator:  ? : ^ + - % * / ( ) ~
;
; Results: 11 bytes written sequentially to TEST_RESULTS (0x5000).
; Each byte is the token-type value (A register) returned by get_token.
;
; Expected token constants (from expr.asm):
;   TOKEN_QUESTION = '?' = 0x3F
;   TOKEN_COLON    = ':' = 0x3A
;   TOKEN_BITXOR   = '^' = 0x5E
;   TOKEN_PLUS     = '+' = 0x2B
;   TOKEN_MINUS    = '-' = 0x2D
;   TOKEN_MOD      = '%' = 0x25
;   TOKEN_MUL      = '*' = 0x2A
;   TOKEN_DIV      = '/' = 0x2F
;   TOKEN_LPAREN   = '(' = 0x28
;   TOKEN_RPAREN   = ')' = 0x29
;   TOKEN_NOT      = '~' = 0x7E

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN get_token

; Entry point – _boot_up in ucsim_stub jumps here (0x4000).
_test_main:
    LD SP, 0xFFFE

    LD HL, str_q
    CALL get_token
    LD (TEST_RESULTS + 0), A

    LD HL, str_colon
    CALL get_token
    LD (TEST_RESULTS + 1), A

    LD HL, str_hat
    CALL get_token
    LD (TEST_RESULTS + 2), A

    LD HL, str_plus
    CALL get_token
    LD (TEST_RESULTS + 3), A

    LD HL, str_minus
    CALL get_token
    LD (TEST_RESULTS + 4), A

    LD HL, str_pct
    CALL get_token
    LD (TEST_RESULTS + 5), A

    LD HL, str_star
    CALL get_token
    LD (TEST_RESULTS + 6), A

    LD HL, str_slash
    CALL get_token
    LD (TEST_RESULTS + 7), A

    LD HL, str_lparen
    CALL get_token
    LD (TEST_RESULTS + 8), A

    LD HL, str_rparen
    CALL get_token
    LD (TEST_RESULTS + 9), A

    LD HL, str_tilde
    CALL get_token
    LD (TEST_RESULTS + 10), A

    ; Exit via sys_exit (RST 8, L=15)
    LD L, 15
    RST 8

; Test input strings – each is a single operator followed by NUL.
str_q:      DB '?', 0
str_colon:  DB ':', 0
str_hat:    DB '^', 0
str_plus:   DB '+', 0
str_minus:  DB '-', 0
str_pct:    DB '%', 0
str_star:   DB '*', 0
str_slash:  DB '/', 0
str_lparen: DB '(', 0
str_rparen: DB ')', 0
str_tilde:  DB '~', 0
