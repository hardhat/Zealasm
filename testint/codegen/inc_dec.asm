    org 0x4000
    ; INC r
    inc b
    inc c
    inc d
    inc e
    inc h
    inc l
    inc a
    ; INC (HL) / (IX+d) / (IY+d)
    inc (hl)
    inc (ix+5)
    inc (iy+5)
    inc (ix+0xfd)
    inc (iy+0xfd)
    ; DEC r
    dec b
    dec c
    dec d
    dec e
    dec h
    dec l
    dec a
    ; DEC (HL) / (IX+d) / (IY+d)
    dec (hl)
    dec (ix+5)
    dec (iy+5)
    dec (ix+0xfd)
    dec (iy+0xfd)
