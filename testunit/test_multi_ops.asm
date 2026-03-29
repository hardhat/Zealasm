; test_multi_ops.asm
; Verify that get_token returns the correct token type for two-character
; operator sequences: || && == != << >> <= >=
;
; Each input string contains exactly the two-character operator followed by
; a NUL byte.  get_token must consume both characters and return the
; composite token.
;
; Results: 8 bytes at TEST_RESULTS (0x5000), one per operator.
;
; Expected token constants (from expr.asm):
;   TOKEN_LOGOR  = 'O' = 0x4F   (||)
;   TOKEN_LOGAND = 'A' = 0x41   (&&)
;   TOKEN_EQ     = 'E' = 0x45   (==)
;   TOKEN_NEQ    = 'N' = 0x4E   (!=)
;   TOKEN_SHL    = '<' = 0x3C   (<<)
;   TOKEN_SHR    = '>' = 0x3E   (>>)
;   TOKEN_LE     = 'H' = 0x48   (<=)
;   TOKEN_GE     = 'I' = 0x49   (>=)

    INCLUDE "assembler_macros_h.asm"

    DEFC TEST_RESULTS = 0x5000

    ORG 0x4000
    SECTION TEXT
    SECTION DATA

    SECTION TEXT

    EXTERN get_token

_test_main:
    LD SP, 0xFFFE

    LD HL, str_logor
    CALL get_token
    LD (TEST_RESULTS + 0), A   ; expect TOKEN_LOGOR  = 'O' = 0x4F

    LD HL, str_logand
    CALL get_token
    LD (TEST_RESULTS + 1), A   ; expect TOKEN_LOGAND = 'A' = 0x41

    LD HL, str_eq
    CALL get_token
    LD (TEST_RESULTS + 2), A   ; expect TOKEN_EQ     = 'E' = 0x45

    LD HL, str_neq
    CALL get_token
    LD (TEST_RESULTS + 3), A   ; expect TOKEN_NEQ    = 'N' = 0x4E

    LD HL, str_shl
    CALL get_token
    LD (TEST_RESULTS + 4), A   ; expect TOKEN_SHL    = '<' = 0x3C

    LD HL, str_shr
    CALL get_token
    LD (TEST_RESULTS + 5), A   ; expect TOKEN_SHR    = '>' = 0x3E

    LD HL, str_le
    CALL get_token
    LD (TEST_RESULTS + 6), A   ; expect TOKEN_LE     = 'H' = 0x48

    LD HL, str_ge
    CALL get_token
    LD (TEST_RESULTS + 7), A   ; expect TOKEN_GE     = 'I' = 0x49

    LD L, 15
    RST 8

str_logor:  DB '|', '|', 0
str_logand: DB '&', '&', 0
str_eq:     DB '=', '=', 0
str_neq:    DB '!', '=', 0
str_shl:    DB '<', '<', 0
str_shr:    DB '>', '>', 0
str_le:     DB '<', '=', 0
str_ge:     DB '>', '=', 0
