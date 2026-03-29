; test_stubs.asm
; Working stub implementations of EXTERNs required by expr.asm.
;
; parse_int  – called by get_token after consuming the FIRST character of a
;              decimal literal.  HL points PAST that character.  The stub backs
;              up one byte to re-read the first digit, then accumulates any
;              additional decimal digits at HL, advancing HL past them.
;              Returns: DE = integer value, B = 0 on success.
;
; parse_label – called by get_token after consuming the FIRST character of a
;               label.  HL points PAST that character.  The stub assigns
;               value = first_char - 'a' + 1  (so 'a'→1, 'b'→2, … 'z'→26),
;               then skips remaining alphanumeric/underscore chars at HL.
;               Returns: DE = label value, B = 0 on success.

    INCLUDE "assembler_macros_h.asm"

    SECTION TEXT

; ---------------------------------------------------------------------------
; parse_int
; ---------------------------------------------------------------------------
    PUBLIC parse_int
parse_int:
    ; get_token consumed one char before calling us; back up to re-read it.
    DEC HL
    LD A, (HL)
    SUB '0'           ; A = first digit value (0–9)
    LD D, 0
    LD E, A           ; DE = first digit
    INC HL

_si_loop:
    LD A, (HL)
    CP '0'
    JR C, _si_done    ; below '0' – end of number
    CP '9' + 1
    JR NC, _si_done   ; above '9' – end of number

    ; DE = DE * 10 + digit
    SUB '0'           ; A = digit value
    PUSH AF           ; save digit while we multiply

    ; BC = DE * 2
    LD B, D
    LD C, E
    SLA C
    RL B              ; BC = DE * 2

    ; DE = DE * 8  (three left-shifts)
    SLA E
    RL D
    SLA E
    RL D
    SLA E
    RL D              ; DE = DE * 8

    ; DE = DE * 10  =  DE*8 + DE*2
    LD A, E
    ADD A, C
    LD E, A
    LD A, D
    ADC A, B
    LD D, A

    ; DE = DE + digit
    POP AF            ; A = digit
    LD B, 0
    LD C, A
    LD A, E
    ADD A, C
    LD E, A
    LD A, D
    ADC A, B
    LD D, A

    INC HL
    JR _si_loop

_si_done:
    LD B, 0
    RET

; ---------------------------------------------------------------------------
; parse_label
; ---------------------------------------------------------------------------
    PUBLIC parse_label
parse_label:
    ; get_token consumed the first char; back up to read it.
    DEC HL
    LD A, (HL)
    INC HL
    SUB 'a' - 1       ; 'a' → 1, 'b' → 2, …, 'z' → 26
    LD D, 0
    LD E, A           ; DE = label value

    ; Skip remaining alphanumeric / underscore characters
_pl_skip:
    LD A, (HL)
    OR A
    JR Z, _pl_done    ; NUL terminator

    CP '_'
    JR Z, _pl_adv

    CP 'a'
    JR C, _pl_chk_upper
    CP 'z' + 1
    JR C, _pl_adv

_pl_chk_upper:
    CP 'A'
    JR C, _pl_chk_digit
    CP 'Z' + 1
    JR C, _pl_adv

_pl_chk_digit:
    CP '0'
    JR C, _pl_done
    CP '9' + 1
    JR NC, _pl_done

_pl_adv:
    INC HL
    JR _pl_skip

_pl_done:
    LD B, 0
    RET
