# expression parsing for instruction parameters

Using a LL(1) parser, calculate the values from an expression

```
parse_expr:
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
; primary        → NUMBER | label | '(' expr ')'
```

Goal handle examples like:
```
    LD A, 4*3-1
    LD BC, label_end-label_start
    LD (label+2),BC
    CP 0x45-base
    DW 4+3
```
But anything that would affect the size or position of the generated code like:
```
    DS label
    ORG label
```
would be illegal if label is a forward reference

---

## Integration checklist

### Phase 1 — 2-pass assembler infrastructure

- [ ] **Add a pass counter to `main.asm`**.  Declare a 1-byte variable `assemble_pass` (1 or 2).
  Set it to 1 before the first call to `assemble_file`, then set it to 2 and reset
  `current_addr` / `assemble_binary` / `directive_detected` / `directive_size` before the
  second call.

- [ ] **Run `assemble_file` twice** in `assemble_main`:
  - Pass 1 collects all label definitions (labels → addresses) and does expression arithmetic
    with 0 as the value of any label not yet seen.
  - Pass 2 re-reads the same input file and re-assembles using the complete label table.
  - Seek back to the start of the input file between passes (or buffer all lines on pass 1).

- [ ] **Remove `assemble_replace_references` and `list_ref`**. The patch-at-end mechanism
  is superseded by the second pass.  Remove the `list_ref` variable, the
  `data_list_new_entry` / `data_list_prepend_entry` calls in `assemble_file`, the
  `_assemble_ref_label` storage, and `assemble_replace_references` itself.

### Phase 2 — `parse_label`

`parse_label` is already declared `EXTERN` in `expr.asm`.  Implement it (e.g. in `data.asm`
or a new file) with the following 2-pass semantics:

```
; Parameters:
;   HL - Label name (NUL-terminated string)
; Returns:
;   B  - 0 on success (always on pass 1; only when found on pass 2)
;        ASSEMBLE_INVALID_OPERAND if label is not found on pass 2
;   DE - Label value (0 when not found on pass 1)
;   HL - Unchanged (same pointer)
; Alters: A, BC, DE
```

- [ ] Call `data_get` (HL = label string).
- [ ] On **not found** during pass 1: set `DE = 0`, `B = 0`, and set the global flag
  `_expr_had_undef_label` (see Phase 3).  Return.
- [ ] On **not found** during pass 2: set `B = ASSEMBLE_INVALID_OPERAND`.  Return.
- [ ] On **found**: `DE` already holds the value from `data_get`; set `B = 0`.  Return.
- [ ] Declare `PUBLIC parse_label` and add `EXTERN parse_label` to
  `assembler_macros_h.asm`.

In a 2-pass assembler it is **normal** for every label to be 0 on the first pass.  Returning
0 without error is the correct behaviour; errors are only appropriate on pass 2.

### Phase 3 — undefined-label flag

- [ ] Add a 1-byte global `_expr_had_undef_label` (PUBLIC) in `expr.asm`.  Clear it at the
  top of `parse_expr`.  `parse_label` sets it to 1 whenever it returns `DE = 0` for a
  missing label (pass 1 only).

This flag lets callers that produce position-altering output (DS, ORG) detect that the
expression result may change between passes and reject the source rather than silently
producing wrong output.

### Phase 4 — build integration

- [ ] Add `expr.asm` to the `Makefile` (both the object file target and the linker step).
- [ ] Add `EXTERN parse_expr` and `EXTERN _expr_had_undef_label` to `assembler_macros_h.asm`
  (or to the relevant include).

### Phase 5 — replace `parse_int` call sites

`parse_int` returns the value in **HL**, error in **A**.  `parse_expr` returns the value in
**DE**, error in **B**.  Every replacement needs both adaptations.

- [ ] **`_assemble_direct_db`** — replace `call parse_int` with `call parse_expr`.
  Check `B = 0` (error), then check `D = 0` (value must fit in 8 bits), then `ld a, e` /
  `jp assemble_def_byte`.

- [ ] **`_assemble_direct_dw`** — replace `call parse_int` with `call parse_expr`.
  Check `B = 0`, then `ex de, hl` / `jp assemble_def_word`.
  DW with a forward reference is valid — `parse_label` returns 0 on pass 1 and the real
  value on pass 2; the size of a DW never changes so alignment is not affected.

- [ ] **`_assemble_direct_ds`** — replace `call parse_int` with `call parse_expr`.
  After checking `B = 0`, also check `_expr_had_undef_label = 0`; if the flag is set,
  return `ASSEMBLE_INVALID_OPERAND` (the space size is not known on pass 1, which would
  corrupt alignment on pass 2).  Then `ex de, hl` / `jp assemble_def_space`.

### Phase 6 — replace label/constant branch in `_assemble_operand_n_chars`

The current flow is: try `parse_int` → try `af'` → try `ix/iy+c` → fall through to label.
With `parse_expr` absorbing both numbers and labels, the flow becomes:

- [ ] Check for `af'` **first** (unchanged — `parse_expr` would not handle the apostrophe).
- [ ] Check for `ix+c` / `iy+c` register forms **second** (unchanged).
- [ ] Replace all remaining code (the `parse_int` call, and `_assemble_operand_n_chars_label`)
  with a single `call parse_expr`.  On `B ≠ 0` return `ASSEMBLE_SYNTAX_ERROR`.  On
  success, `DE` is already the constant value; set `C = ASSEMBLE_CONSTANT_N` and return.

This single change propagates to every instruction handler that calls `_assemble_operand_hl`
(approximately 20 call sites), covering `(label+2)` memory-access operands automatically
because `_assemble_operand_mem_access` already routes through `_assemble_operand_n_chars`.

### Phase 7 — ORG with expression

- [ ] `_assemble_direct_org` uses `_assemble_operand_hl`, which after Phase 6 will call
  `parse_expr` for n-char operands.  After the `_assemble_operand_hl` call, additionally
  check `_expr_had_undef_label`; if set, return `ASSEMBLE_INVALID_OPERAND`.

### Phase 8 — integration tests

- [ ] `LD A, 4*3-1` → opcode for `LD A, 11`
- [ ] `LD HL, 0xff00 | 0x0055` → `LD HL, 0xff55`
- [ ] `DW 4+3` → bytes `07 00`
- [ ] `DB ~0 & 0xff` → byte `ff`
- [ ] `LD HL, label_end - label_start` → correct 16-bit difference (requires pass 2)
- [ ] `LD (label+2), A` → correct address (requires pass 2)
- [ ] `DS label` → assembler rejects with invalid-operand error
- [ ] `ORG label` → assembler rejects with invalid-operand error
