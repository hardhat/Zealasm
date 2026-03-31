    org 0x4000
    ; Accumulator rotates (single-byte, no CB prefix)
    rlca
    rrca
    rla
    rra
    ; RLC r / (HL)
    rlc b
    rlc c
    rlc d
    rlc e
    rlc h
    rlc l
    rlc a
    rlc (hl)
    ; RRC r / (HL)
    rrc b
    rrc c
    rrc d
    rrc e
    rrc h
    rrc l
    rrc a
    rrc (hl)
    ; RL r / (HL)
    rl b
    rl c
    rl d
    rl e
    rl h
    rl l
    rl a
    rl (hl)
    ; RR r / (HL)
    rr b
    rr c
    rr d
    rr e
    rr h
    rr l
    rr a
    rr (hl)
    ; SLA r / (HL)
    sla b
    sla c
    sla d
    sla e
    sla h
    sla l
    sla a
    sla (hl)
    ; SRA r / (HL)
    sra b
    sra c
    sra d
    sra e
    sra h
    sra l
    sra a
    sra (hl)
    ; SRL r / (HL)
    srl b
    srl c
    srl d
    srl e
    srl h
    srl l
    srl a
    srl (hl)
    ; Indexed — IX
    rlc (ix+3)
    rrc (ix+3)
    rl  (ix+3)
    rr  (ix+3)
    sla (ix+3)
    sra (ix+3)
    srl (ix+3)
    ; Indexed — IY
    rlc (iy+3)
    rrc (iy+3)
    rl  (iy+3)
    rr  (iy+3)
    sla (iy+3)
    sra (iy+3)
    srl (iy+3)
