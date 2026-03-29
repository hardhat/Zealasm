    INCLUDE "assembler_macros_h.asm"
    EXTERN parse_label  ; not yet in assembler_macros_h.asm

; This file contains the code for evaluating expressions. It is used by the parser to evaluate expressions in the source code.
; The main function in this file is eval_expr, which takes a pointer to an expression and evaluates it with an LL(1) parser.
    DEFC TOKEN_ERROR = 0
    DEFC TOKEN_NUMBER = 1
    DEFC TOKEN_LABEL  = 2
    DEFC TOKEN_QUESTION = '?'
    DEFC TOKEN_COLON = ':'
    DEFC TOKEN_LOGOR = 'O'
    DEFC TOKEN_LOGAND = 'A'
    DEFC TOKEN_BITOR = '|'
    DEFC TOKEN_BITAND = '&'
    DEFC TOKEN_BITXOR = '^'
    DEFC TOKEN_EQ = 'E'
    DEFC TOKEN_NEQ = 'N'
    DEFC TOKEN_LT = 'L'
    DEFC TOKEN_GT = 'G'
    DEFC TOKEN_LE = 'H'
    DEFC TOKEN_GE = 'I'
    DEFC TOKEN_SHL = '<'
    DEFC TOKEN_SHR = '>'
    DEFC TOKEN_PLUS = '+'
    DEFC TOKEN_MINUS = '-'
    DEFC TOKEN_MUL = '*'
    DEFC TOKEN_DIV = '/'
    DEFC TOKEN_MOD = '%'
    DEFC TOKEN_NOT = '~'
    DEFC TOKEN_LPAREN = '('
    DEFC TOKEN_RPAREN = ')'
    DEFC ASSEMBLE_UNEXPECTED_TOKEN = 0x87
    
    SECTION TEXT

    ; Parse the expression pointed to by HL. 
    ; Parameters
    ;   HL - Address of the expression (string)
    ; Returns:
    ;   B - 0 on success, error code else
    ;   DE - Value of the expression on success, undefined else
    ;   HL - Updated to point to the next character after the parsed expression
    ; Alters:
    ;   A
    ; Uses the grammar:
    ; expr           → ternary
    ; ternary        → logor ('?' logor ':' ternary)?
    ; logor          → logand ('||' logand)*
    ; logand         → bitor ('&&' bitor)*
    ; bitor          → bitxor ('|' bitxor)*
    ; bitxor         → bitand ('^' bitand)*
    ; bitand         → equality ('&' equality)*
    ; equality       → relational (('==' | '!=') relational)*
    ; relational     → shift (('<' | '>' | '<=' | '>=') shift)*
    ; shift          → additive (('<<' | '>>') additive)*
    ; additive       → multiplicative (('+' | '-') multiplicative)*
    ; multiplicative → unary (('*' | '/' | '%') unary)*
    ; unary          → ('~' | '+' | '-') unary | primary
    ; primary        → NUMBER | label | '(' ternary ')'

    PUBLIC parse_expr
parse_expr:
    ; Call the function to parse the expression
    CALL parse_ternary
    ; Check if there was an error
    LD A, B
    OR A
    JR NZ, _pe_done
    ; If no error, the result is in DE
    ; Check if there are extra characters after the expression (not just whitespace)
    CALL parse_get_next_char
    OR A
    JR Z, _pe_done  ; End of string is fine
    CP ' ' ; Check for whitespace
    JR z, _pe_done  ; Trailing whitespace is fine
    CP '\t' ; Check for tabs
    JR z, _pe_done  ; Trailing tabs are fine
    ; If we get here, there are extra non-whitespace characters after the expression, which is an error
    LD B, ASSEMBLE_UNEXPECTED_TOKEN
_pe_done:
    RET

    PUBLIC parse_ternary
parse_ternary:
    CALL parse_logor
    BIT 7,B
    RET NZ                   ; Error in condition
    PUSH DE                  ; Save condition value (may be sole result if no '?')
    CALL get_token
    CP TOKEN_QUESTION
    JR NZ, _pt_no_ternary    ; Peek found non-'?' → unget it and return logor result
    ; --- Full ternary: condition already on stack, parse true branch ---
    CALL parse_logor
    LD A, B
    OR A
    JR NZ, _pt_bad_true      ; Error in true expression
    PUSH DE                  ; Save true expression result; stack: [true, condition]
    CALL get_token
    CP TOKEN_COLON
    JR NZ, _pt_missing_colon
    CALL parse_ternary       ; Parse false expression (right-associative)
    BIT 7,B
    JR NZ, _pt_bad_false     ; Error in false expression
    POP BC                   ; BC = true result; TOS = condition value
    EX (SP), HL              ; HL = condition, (SP) = string pointer (old HL)
    LD A, H
    OR L
    JR Z, _pt_cond_false     ; Condition zero → keep DE (false result)
    LD D, B                  ; Condition non-zero → use BC (true result)
    LD E, C
_pt_cond_false:
    LD B, 0                  ; Success
    POP HL                   ; Restore string pointer saved by EX (SP),HL
    RET

_pt_no_ternary:
    ; The peeked token was not '?'; push it back and return the logor value.
    CALL unget_token
    POP DE                   ; Restore logor result as our result
    LD B, 0
    RET

_pt_bad_false:
    POP DE                   ; Discard stacked true expression
_pt_bad_true:
    POP DE                   ; Discard stacked condition
    RET

_pt_missing_colon:
    POP DE                   ; Discard stacked true expression
    POP DE                   ; Discard stacked condition
    LD B, ASSEMBLE_UNEXPECTED_TOKEN
    RET

    PUBLIC parse_logor
parse_logor:
    ; logor → logand ('||' logand)*
    ; Result: if no operator present, returns logand value unchanged.
    ;         If operator(s) present, returns 0 or 1 (boolean).
    CALL parse_logand
    BIT 7, B
    RET NZ                   ; Error in first operand
    CALL get_token
    CP TOKEN_LOGOR
    JR Z, _plo_have_op       ; Got '||' – enter operator loop
    ; No operator – return logand result unchanged.
    CALL unget_token
    RET                      ; B=0 already, DE = logand result

_plo_have_op:
    ; We have at least one '||'.  Normalise left operand.
    LD A, D
    OR E
    JR Z, _plo_left_zero
    LD DE, 1
_plo_left_zero:
    PUSH DE                  ; [stack: normalised left]
_plo_rhs:
    ; Right-hand operand (operator token already consumed)
    CALL parse_logand
    BIT 7, B
    JR NZ, _plo_err
    ; Normalise right
    LD A, D
    OR E
    JR Z, _plo_right_zero
    LD DE, 1
_plo_right_zero:
    POP BC                   ; BC = accumulated left (0 or 1)
    LD A, C
    OR E                     ; A = left | right
    LD D, 0
    LD E, A
    PUSH DE
    CALL get_token
    CP TOKEN_LOGOR
    JR Z, _plo_rhs
    CALL unget_token
    POP DE
    LD B, 0
    RET

_plo_err:
    POP DE
    RET

    PUBLIC parse_logand
parse_logand:
    ; logand → bitor ('&&' bitor)*
    ; Result: if no operator present, returns bitor value unchanged.
    ;         If operator(s) present, returns 0 or 1 (boolean).
    CALL parse_bitor
    BIT 7, B
    RET NZ
    CALL get_token
    CP TOKEN_LOGAND
    JR Z, _pla_have_op
    CALL unget_token
    RET

_pla_have_op:
    LD A, D
    OR E
    JR Z, _pla_left_zero
    LD DE, 1
_pla_left_zero:
    PUSH DE
_pla_rhs:
    CALL parse_bitor
    BIT 7, B
    JR NZ, _pla_err
    LD A, D
    OR E
    JR Z, _pla_right_zero
    LD DE, 1
_pla_right_zero:
    POP BC
    LD A, C
    AND E
    LD D, 0
    LD E, A
    PUSH DE
    CALL get_token
    CP TOKEN_LOGAND
    JR Z, _pla_rhs
    CALL unget_token
    POP DE
    LD B, 0
    RET

_pla_err:
    POP DE
    RET

    PUBLIC parse_bitor
parse_bitor:
    ; bitor → bitxor ('|' bitxor)*
    ; Result: if no operator present, returns bitxor value unchanged.
    ;         If operator(s) present, returns bitwise OR of all operands.
    CALL parse_bitxor
    BIT 7, B
    RET NZ
    CALL get_token
    CP TOKEN_BITOR
    JR Z, _pbior_have_op
    CALL unget_token
    RET

_pbior_have_op:
    PUSH DE                  ; [stack: left]
_pbior_rhs:
    CALL parse_bitxor
    BIT 7, B
    JR NZ, _pbior_err
    POP BC                   ; BC = accumulated (B=high, C=low)
    LD A, C
    OR E
    LD E, A
    LD A, B
    OR D
    LD D, A
    PUSH DE
    CALL get_token
    CP TOKEN_BITOR
    JR Z, _pbior_rhs
    CALL unget_token
    POP DE
    LD B, 0
    RET

_pbior_err:
    POP DE
    RET

    PUBLIC parse_bitxor
parse_bitxor:
    ; bitxor → bitand ('^' bitand)*
    ; Result: if no operator present, returns bitand value unchanged.
    ;         If operator(s) present, returns bitwise XOR of all operands.
    CALL parse_bitand
    BIT 7, B
    RET NZ
    CALL get_token
    CP TOKEN_BITXOR
    JR Z, _pbxor_have_op
    CALL unget_token
    RET

_pbxor_have_op:
    PUSH DE                  ; [stack: left]
_pbxor_rhs:
    CALL parse_bitand
    BIT 7, B
    JR NZ, _pbxor_err
    POP BC                   ; BC = accumulated (B=high, C=low)
    LD A, C
    XOR E
    LD E, A
    LD A, B
    XOR D
    LD D, A
    PUSH DE
    CALL get_token
    CP TOKEN_BITXOR
    JR Z, _pbxor_rhs
    CALL unget_token
    POP DE
    LD B, 0
    RET

_pbxor_err:
    POP DE
    RET

    PUBLIC parse_bitand
parse_bitand:
    ; bitand → equality ('&' equality)*
    ; Result: if no operator present, returns equality value unchanged.
    ;         If operator(s) present, returns bitwise AND of all operands.
    CALL parse_equality
    BIT 7, B
    RET NZ
    CALL get_token
    CP TOKEN_BITAND
    JR Z, _pband_have_op
    CALL unget_token
    RET

_pband_have_op:
    PUSH DE                  ; [stack: left]
_pband_rhs:
    CALL parse_equality
    BIT 7, B
    JR NZ, _pband_err
    POP BC                   ; BC = accumulated (B=high, C=low)
    LD A, C
    AND E
    LD E, A
    LD A, B
    AND D
    LD D, A
    PUSH DE
    CALL get_token
    CP TOKEN_BITAND
    JR Z, _pband_rhs
    CALL unget_token
    POP DE
    LD B, 0
    RET

_pband_err:
    POP DE
    RET

    PUBLIC parse_equality
parse_equality:
    ; equality → relational (('==' | '!=') relational)*
    ; Result: if no operator present, returns relational value unchanged.
    ;         If operator(s) present, returns 0 or 1 (boolean).
    CALL parse_relational
    BIT 7, B
    RET NZ
    CALL get_token
    CP TOKEN_EQ
    JR Z, _peq_have_op
    CP TOKEN_NEQ
    JR Z, _peq_have_op
    CALL unget_token
    RET

_peq_have_op:
    ; A = operator (EQ or NEQ), DE = accumulated left
    PUSH DE              ; push left
_peq_rhs_entry:
    PUSH AF              ; save operator token
    CALL parse_relational
    BIT 7, B
    JP NZ, _peq_err
    POP AF               ; A = op token
    POP BC               ; BC = accumulated left
    ; HL = string_ptr, DE = right
    ; Temporarily stash op token in H (save string_ptr to stack first)
    PUSH HL              ; save string_ptr
    LD H, A              ; H = op token
    ; 16-bit equality: BC vs DE
    LD A, C
    XOR E                ; Z=1 if low bytes equal
    JR NZ, _peq_inequal
    LD A, B
    XOR D                ; Z=1 if high bytes also equal
_peq_inequal:
    LD A, H              ; A = op token  (LD: no flag change)
    POP HL               ; restore string_ptr (POP: no flag change)
    JR Z, _peq_was_equal
    ; Not equal: == → 0, != → 1
    CP TOKEN_EQ
    LD DE, 0
    JR Z, _peq_store     ; EQ op + not-equal → 0
    INC E                ; NEQ op + not-equal → 1
    JR _peq_store
_peq_was_equal:
    ; Equal: == → 1, != → 0
    CP TOKEN_EQ
    LD DE, 1
    JR Z, _peq_store     ; EQ op + equal → 1
    LD E, 0              ; NEQ op + equal → 0
_peq_store:
    PUSH DE              ; new accumulated left
    CALL get_token
    CP TOKEN_EQ
    JR Z, _peq_next_op
    CP TOKEN_NEQ
    JR Z, _peq_next_op
    CALL unget_token
    POP DE
    LD B, 0
    RET
_peq_next_op:
    JP _peq_rhs_entry    ; backward — needs JP

_peq_err:
    POP AF               ; discard saved op
    POP DE               ; discard stacked left
    RET                  ; B still holds error code

    PUBLIC parse_relational
parse_relational:
    ; relational → shift (('<' | '>' | '<=' | '>=') shift)*
    ; Result: if no operator present, returns shift value unchanged.
    ;         If operator(s) present, returns 0 or 1 (boolean).
    ;         Comparison is unsigned 16-bit.
    CALL parse_shift
    BIT 7, B
    RET NZ
    CALL get_token
    CP TOKEN_LT
    JR Z, _prel_have_op
    CP TOKEN_LE
    JR Z, _prel_have_op
    CP TOKEN_GT
    JR Z, _prel_have_op
    CP TOKEN_GE
    JR Z, _prel_have_op
    CALL unget_token
    RET

_prel_have_op:
    ; A = operator token, DE = accumulated left
    PUSH DE              ; push left
_prel_rhs_entry:
    PUSH AF              ; save operator token
    CALL parse_shift
    BIT 7, B
    JP NZ, _prel_err
    POP AF               ; A = operator token
    POP BC               ; BC = accumulated left
    ; HL = string_ptr, DE = right, A = op, BC = left
    CP TOKEN_LT
    JR Z, _prel_do_lt
    CP TOKEN_LE
    JR Z, _prel_do_le
    CP TOKEN_GT
    JR Z, _prel_do_gt
    ; Fall through to GE

_prel_do_ge:
    ; BC >= DE unsigned: C=0 after SBC HL(=BC), DE (no borrow)
    PUSH HL
    LD H, B
    LD L, C
    XOR A
    SBC HL, DE           ; C=1 iff BC < DE (borrow)
    POP HL               ; (POP preserves flags)
    LD DE, 1             ; assume true (>=)
    JR NC, _prel_store   ; C=0 → no borrow → BC >= DE → true
    LD E, 0              ; C=1 → borrow → BC < DE → false
    JR _prel_store

_prel_do_lt:
    ; BC < DE unsigned: C=1 after SBC
    PUSH HL
    LD H, B
    LD L, C
    XOR A
    SBC HL, DE
    POP HL
    LD DE, 0             ; assume false
    JR NC, _prel_store   ; C=0 → BC >= DE → false
    INC E                ; C=1 → BC < DE → true
    JR _prel_store

_prel_do_le:
    ; BC <= DE: C=1 (less) OR Z=1 (equal)
    PUSH HL
    LD H, B
    LD L, C
    XOR A
    SBC HL, DE
    POP HL
    LD DE, 1             ; assume true
    JR C, _prel_store    ; C=1 → less → true
    JR Z, _prel_store    ; Z=1 → equal → true
    LD E, 0              ; C=0, Z=0 → greater → false
    JR _prel_store

_prel_do_gt:
    ; BC > DE: C=0 AND Z=0
    PUSH HL
    LD H, B
    LD L, C
    XOR A
    SBC HL, DE
    POP HL
    LD DE, 0             ; assume false
    JR C, _prel_store    ; C=1 → less → false
    JR Z, _prel_store    ; Z=1 → equal → false
    INC E                ; C=0, Z=0 → greater → true
    ; fall through to _prel_store

_prel_store:
    ; DE = result (0 or 1), HL = string_ptr
    PUSH DE              ; new accumulated left
    CALL get_token
    CP TOKEN_LT
    JR Z, _prel_next_op
    CP TOKEN_LE
    JR Z, _prel_next_op
    CP TOKEN_GT
    JR Z, _prel_next_op
    CP TOKEN_GE
    JR Z, _prel_next_op
    CALL unget_token
    POP DE
    LD B, 0
    RET
_prel_next_op:
    JP _prel_rhs_entry   ; backward — needs JP

_prel_err:
    POP AF               ; discard saved op
    POP DE               ; discard stacked left
    RET                  ; B still holds error code

    PUBLIC parse_shift
parse_shift:
    ; shift → additive (('<<' | '>>') additive)*
    ; Result: if no operator present, returns additive value unchanged.
    ;         If operator(s) present, returns 16-bit shift result.
    CALL parse_additive
    BIT 7, B
    RET NZ
    CALL get_token
    CP TOKEN_SHL
    JR Z, _pshl_have_op
    CP TOKEN_SHR
    JR Z, _pshl_have_op
    CALL unget_token
    RET

_pshl_have_op:
    PUSH DE                  ; [stack: left value]
_pshl_rhs_entry:
    PUSH AF                  ; [stack: op, left]
    CALL parse_additive
    BIT 7, B
    JP NZ, _pshl_err
    POP AF                   ; A = op token
    POP BC                   ; BC = left value
    ; HL = string_ptr, DE = shift count, A = op
    PUSH HL                  ; save string_ptr
    LD H, B
    LD L, C                  ; HL = value to shift
    LD B, E                  ; B = shift count (low byte only)
    CP TOKEN_SHL
    JR Z, _pshl_shl_loop
_pshl_shr_loop:
    LD A, B
    OR A
    JR Z, _pshl_shift_done
    SRL H
    RR L
    DEC B
    JR _pshl_shr_loop
_pshl_shl_loop:
    LD A, B
    OR A
    JR Z, _pshl_shift_done
    ADD HL, HL
    DEC B
    JR _pshl_shl_loop
_pshl_shift_done:
    LD D, H
    LD E, L
    POP HL                   ; restore string_ptr
    PUSH DE                  ; new accumulated value
    CALL get_token
    CP TOKEN_SHL
    JR Z, _pshl_next_op
    CP TOKEN_SHR
    JR Z, _pshl_next_op
    CALL unget_token
    POP DE
    LD B, 0
    RET
_pshl_next_op:
    JP _pshl_rhs_entry       ; backward jump — needs JP

_pshl_err:
    POP AF
    POP DE
    RET

    PUBLIC parse_additive
parse_additive:
    ; additive → multiplicative (('+' | '-') multiplicative)*
    ; Result: if no operator present, returns multiplicative value unchanged.
    ;         If operator(s) present, returns the 16-bit sum or difference.
    CALL parse_multiplicative
    BIT 7, B
    RET NZ
    CALL get_token
    CP TOKEN_PLUS
    JR Z, _padd_have_op
    CP TOKEN_MINUS
    JR Z, _padd_have_op
    CALL unget_token
    RET

_padd_have_op:
    PUSH DE                  ; [stack: left value]
_padd_rhs_entry:
    PUSH AF                  ; [stack: op, left]
    CALL parse_multiplicative
    BIT 7, B
    JP NZ, _padd_err
    POP AF                   ; A = op token
    POP BC                   ; BC = left value
    ; HL = string_ptr, DE = right value, A = op
    PUSH HL                  ; save string_ptr
    LD H, B
    LD L, C                  ; HL = left value
    CP TOKEN_PLUS
    JR Z, _padd_do_add
    ; subtract: HL - DE
    XOR A                    ; clear carry (A no longer needed as op)
    SBC HL, DE               ; HL = HL - DE
    JR _padd_result
_padd_do_add:
    ADD HL, DE               ; HL = HL + DE
_padd_result:
    LD D, H
    LD E, L
    POP HL                   ; restore string_ptr
    PUSH DE                  ; new accumulated value
    CALL get_token
    CP TOKEN_PLUS
    JR Z, _padd_next_op
    CP TOKEN_MINUS
    JR Z, _padd_next_op
    CALL unget_token
    POP DE
    LD B, 0
    RET
_padd_next_op:
    JP _padd_rhs_entry       ; backward jump — needs JP

_padd_err:
    POP AF
    POP DE
    RET

    PUBLIC parse_multiplicative
parse_multiplicative:
    ; multiplicative → unary (('*' | '/' | '%') unary)*
    ; Result: if no operator present, returns unary value unchanged.
    ;         If operator(s) present, returns 16-bit product / quotient / remainder.
    CALL parse_unary
    BIT 7, B
    RET NZ
    CALL get_token
    CP TOKEN_MUL
    JR Z, _pmul_have_op
    CP TOKEN_DIV
    JR Z, _pmul_have_op
    CP TOKEN_MOD
    JR Z, _pmul_have_op
    CALL unget_token
    RET

_pmul_have_op:
    PUSH DE                  ; [stack: left value]
_pmul_rhs_entry:
    PUSH AF                  ; [stack: op, left]
    CALL parse_unary
    BIT 7, B
    JP NZ, _pmul_err
    POP AF                   ; A = op token
    POP BC                   ; BC = left value (first operand)
    ; DE = right value (second operand), A = op
    CP TOKEN_MUL
    JR Z, _pmul_do_mul
    CP TOKEN_DIV
    JR Z, _pmul_do_div
    ; Fall through to MOD

_pmul_do_mod:
    ; remainder = BC % DE: numerator BC, denominator DE
    PUSH DE ; Need to swap BC and DE to call _expr_divmod, which expects numerator in DE and denominator in BC
    PUSH BC
    POP DE
    POP BC  ; Done
    PUSH HL                  ; save string_ptr
    CALL _expr_divmod        ; DE=quotient, HL=remainder
    EX DE, HL                ; DE = remainder (what MOD returns)
    POP HL                   ; restore string_ptr
    JR _pmul_store

_pmul_do_div:
    ; DE = BC / DE: numerator BC, denominator DE
    PUSH DE ; Need to swap BC and DE to call _expr_divmod, which expects numerator in DE and denominator in BC
    PUSH BC
    POP DE
    POP BC  ; Done
    PUSH HL
    CALL _expr_divmod        ; DE = quotient, HL = remainder
    POP HL
    JR _pmul_store

_pmul_do_mul:
    ; DE = BC * DE
    PUSH HL
    CALL _expr_multiply      ; BC * DE → DE; HL preserved by callee
    POP HL
    ; fall through to store

_pmul_store:
    PUSH DE                  ; new accumulated value
    CALL get_token
    CP TOKEN_MUL
    JR Z, _pmul_next_op
    CP TOKEN_DIV
    JR Z, _pmul_next_op
    CP TOKEN_MOD
    JR Z, _pmul_next_op
    CALL unget_token
    POP DE
    LD B, 0
    RET
_pmul_next_op:
    JP _pmul_rhs_entry       ; backward — needs JP

_pmul_err:
    POP AF
    POP DE
    RET

; 16-bit multiply: BC * DE → DE.  Preserves HL.
_expr_multiply:
    PUSH HL
    LD HL, 0                 ; accumulator
    LD A, B                  ; A:C = multiplier (BC)
    LD B, 16                 ; loop count
_emul_loop:
    SRL A                    ; shift A right; bit0(A) → carry
    RR C                     ; carry → bit7(C); old bit0(C) → carry
    JR NC, _emul_skip
    ADD HL, DE               ; add multiplicand if current bit was 1
_emul_skip:
    SLA E                    ; shift DE (multiplicand) left one bit
    RL D
    DJNZ _emul_loop
    EX DE, HL                ; result into DE
    POP HL
    RET

; 16-bit divmod: DE ÷ BC → DE (quotient), HL (remainder).  Trashes A.
_expr_divmod:
    LD HL, 0                 ; partial remainder
    LD A, 16
_ediv_loop:
    SLA E                    ; shift DE left: numerator MSB → carry; quotient slot cleared
    RL D
    RL L                     ; shift numerator MSB into remainder LSB
    RL H
    OR A                     ; clear carry for SBC
    SBC HL, BC               ; try to subtract denominator
    JR NC, _ediv_got_bit     ; no borrow → remainder ≥ denominator → quotient bit = 1
    ADD HL, BC               ; restore remainder
    JR _ediv_next            ; quotient bit stays 0
_ediv_got_bit:
    INC E                    ; set quotient bit (bit0 of E cleared by SLA E)
_ediv_next:
    DEC A
    JR NZ, _ediv_loop
    RET                      ; DE = quotient, HL = remainder

    PUBLIC parse_unary
parse_unary:
    ; unary → ('~' | '+' | '-') unary | primary
    ; Result: applies operator to result of recursive parse_unary call,
    ;         or delegates to parse_primary if no unary operator.
    CALL get_token
    BIT 7, B
    RET NZ
    CP TOKEN_NOT
    JR Z, _pun_not
    CP TOKEN_MINUS
    JR Z, _pun_neg
    CP TOKEN_PLUS
    JR Z, _pun_pos
    ; Not a unary operator — put it back and fall through to primary.
    CALL unget_token
    JP parse_primary         ; tail call — no unary wrapper needed

_pun_not:
    CALL parse_unary         ; recurse for operand
    BIT 7, B
    RET NZ
    ; Bitwise complement of DE (16-bit one's complement)
    LD A, E
    CPL
    LD E, A
    LD A, D
    CPL
    LD D, A
    RET

_pun_neg:
    CALL parse_unary         ; recurse for operand
    BIT 7, B
    RET NZ
    ; Two's complement negate of DE
    XOR A                    ; A = 0, and clears carry
    SUB E                    ; A = 0 - E (low byte); C = borrow
    LD E, A
    LD A, 0                  ; LD does not affect carry
    SBC A, D                 ; A = 0 - D - borrow (high byte)
    LD D, A
    RET

_pun_pos:
    ; Unary + is identity — just recurse with no post-processing.
    JP parse_unary           ; tail call

    PUBLIC parse_primary
parse_primary:
    CALL get_token
    BIT 7,B
    RET NZ ; Error
    CP TOKEN_NUMBER
    RET Z ; Result is in DE
    CP TOKEN_LABEL
    RET Z ; Result is in DE
    CP TOKEN_LPAREN
    JR NZ, _pp_unexpected ; Not a primary expression
    CALL parse_ternary ; Parse the expression inside the parentheses
    BIT 7,B
    JR NZ, _pp_bad_paren_expr ; Error in parenthesized expression
    PUSH DE
    CALL get_token
    POP DE
    CP TOKEN_RPAREN
    JR NZ, _pp_missing_rparen
    RET
_pp_unexpected:
_pp_bad_paren_expr:
_pp_missing_rparen:
    LD B, ASSEMBLE_UNEXPECTED_TOKEN
    RET


; Input: HL - pointer to the expression string
; Output: B - 0 on success, error code else, A is the token type, HL updated to point to the next character after the parsed expression
    PUBLIC get_token
get_token:
    LD (token_start), HL ; Store the start of the token for error reporting

    CALL parse_get_next_char
    OR A
    JP Z, _gt_eof        ; End of string – JP needed (target is >127 bytes forward)
    CP ' '
    JR z, get_token      ; Skip whitespace (re-saves token_start past the space)
    CP '\t'
    JR z, get_token      ; Skip tabs
    CP '?'
    JR z, _gt_done
    CP ':'
    JR z, _gt_done
    CP '|'
    JR z, _gt_or         ; Could be '|' or '||'
    CP '&'
    JR z, _gt_and        ; Could be '&' or '&&'
    CP '^'
    JR z, _gt_done
    CP '='
    JR z, _gt_eq         ; Could be '==' or '='
    CP '!'
    JP z, _gt_neq        ; JP needed (target is >127 bytes forward)
    CP '<'
    JP z, _gt_lt         ; JP needed (target is >127 bytes forward)
    CP '>'
    JP z, _gt_gt         ; JP needed (target is >127 bytes forward)
    CP '+'
    JR z, _gt_done
    CP '-'
    JR z, _gt_done
    CP '*'
    JR z, _gt_done
    CP '/'
    JR z, _gt_done
    CP '%'
    JR z, _gt_done
    CP '~'
    JR z, _gt_done
    CP '('
    JR z, _gt_done
    CP ')'
    JR z, _gt_done
    ; If we get here, check for label or integer
    CP '0'
    JP C, _gt_label      ; JP needed (target is >127 bytes forward)
    CP '9'+1
    JP NC, _gt_label     ; JP needed (target is >127 bytes forward)
    ; Otherwise it is a digit
    JR _gt_number
_gt_done:
    LD B, 0              ; Success
    RET

_gt_or:
    CALL parse_get_next_char
    CP '|'
    JR z, _gt_logor
    LD A, TOKEN_BITOR
    CALL parse_unget_char
    JR _gt_done
_gt_logor:
    LD A, TOKEN_LOGOR
    JR _gt_done

_gt_and:
    CALL parse_get_next_char
    CP '&'
    JR z, _gt_logand
    LD A, TOKEN_BITAND
    CALL parse_unget_char
    JR _gt_done
_gt_logand:
    LD A, TOKEN_LOGAND
    JR _gt_done

_gt_eq:
    CALL parse_get_next_char
    CP '='
    JR z, _gt_eq2
    LD A, TOKEN_EQ
    CALL parse_unget_char ; single '=' treated same as '=='
    JR _gt_done
_gt_eq2:
    LD A, TOKEN_EQ
    JR _gt_done

_gt_neq:
    CALL parse_get_next_char
    CP '='
    JR z, _gt_neq2
    LD A, TOKEN_NOT      ; lone '!' treated as bitwise NOT
    CALL parse_unget_char
    JR _gt_done
_gt_neq2:
    LD A, TOKEN_NEQ
    JR _gt_done

_gt_lt:
    CALL parse_get_next_char
    CP '<'
    JR z, _gt_shl
    CP '='
    JR z, _gt_le
    LD A, TOKEN_LT
    CALL parse_unget_char
    JR _gt_done
_gt_shl:
    LD A, TOKEN_SHL
    JR _gt_done
_gt_le:
    LD A, TOKEN_LE
    JR _gt_done

_gt_gt:
    CALL parse_get_next_char
    CP '>'
    JR z, _gt_shr
    CP '='
    JR z, _gt_ge
    LD A, TOKEN_GT
    CALL parse_unget_char
    JR _gt_done
_gt_shr:
    LD A, TOKEN_SHR
    JR _gt_done
_gt_ge:
    LD A, TOKEN_GE
    JR _gt_done

_gt_number:
    ; HL points past the first digit (already consumed above).
    ; parse_int reads from HL and returns value in HL, error in A.
    CALL parse_int
    LD A, B
    OR A
    JR NZ, _gt_num_err
    LD A, TOKEN_NUMBER
    JP _gt_done          ; backward >127 bytes – JP needed
_gt_label:
    ; HL points past the first character of the label (already consumed above).
    CALL parse_label
    LD A, B
    OR A
    JR NZ, _gt_label_err
    LD A, TOKEN_LABEL
    JP _gt_done          ; backward >127 bytes – JP needed
_gt_label_err:
    LD B, ASSEMBLE_UNEXPECTED_TOKEN
    RET
_gt_num_err:
    LD B, ASSEMBLE_UNEXPECTED_TOKEN
    RET
_gt_eof:
    LD B, 0  ; No error – end of input; A is already TOKEN_ERROR (0)
    RET

; Input: HL - pointer to the expression string, B - token type, A - token value (if applicable)
; Output: B - 0 on success, error code else, HL updated to point to the next character after the parsed token
    PUBLIC unget_token
unget_token:
    ; Restore HL to the position saved at the start of the last get_token call.
    LD HL,(token_start)
    RET

parse_get_next_char:
    LD A, (HL)
    OR A
    JR Z, _pgnc_eof  ; End of string – do not advance HL
    INC HL
_pgnc_eof:
    RET

parse_unget_char:
    DEC HL
    RET

    SECTION DATA
token_start:
    DEFS 2 ; Saves HL at the start of each get_token call, for unget_token support