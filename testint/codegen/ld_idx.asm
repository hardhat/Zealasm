    org 0x4000
    ; LD r, (IX+d)
    ld b, (ix+0)
    ld c, (ix+1)
    ld d, (ix+127)
    ld e, (ix+0xff)
    ld h, (ix+0x80)
    ld l, (ix+16)
    ld a, (ix+0)
    ; LD (IX+d), r
    ld (ix+0), b
    ld (ix+1), c
    ld (ix+2), d
    ld (ix+3), e
    ld (ix+4), h
    ld (ix+5), l
    ld (ix+6), a
    ; LD (IX+d), n
    ld (ix+0), 0xab
    ; LD r, (IY+d)
    ld b, (iy+0)
    ld c, (iy+1)
    ld d, (iy+127)
    ld e, (iy+0xff)
    ld h, (iy+0x80)
    ld l, (iy+16)
    ld a, (iy+0)
    ; LD (IY+d), r
    ld (iy+0), b
    ld (iy+1), c
    ld (iy+2), d
    ld (iy+3), e
    ld (iy+4), h
    ld (iy+5), l
    ld (iy+6), a
    ; LD (IY+d), n
    ld (iy+0), 0xcd
