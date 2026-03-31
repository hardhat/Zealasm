    org 0x4000
    ; BIT b, r — all bits, all registers
    bit 0, b
    bit 1, c
    bit 2, d
    bit 3, e
    bit 4, h
    bit 5, l
    bit 6, a
    bit 7, b
    ; BIT b, (HL)
    bit 0, (hl)
    bit 7, (hl)
    ; BIT b, (IX+d) / (IY+d)
    bit 3, (ix+5)
    bit 4, (iy+0xfe)
    ; SET b, r — spot checks
    set 0, b
    set 3, c
    set 7, a
    ; SET b, (HL)
    set 0, (hl)
    set 7, (hl)
    ; SET b, (IX+d) / (IY+d)
    set 3, (ix+5)
    set 4, (iy+0xfe)
    ; RES b, r — spot checks
    res 0, b
    res 3, c
    res 7, a
    ; RES b, (HL)
    res 0, (hl)
    res 7, (hl)
    ; RES b, (IX+d) / (IY+d)
    res 3, (ix+5)
    res 4, (iy+0xfe)
