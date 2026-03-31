    org 0x4000
    ; LD r, r'
    ld b, b
    ld b, c
    ld b, d
    ld b, e
    ld b, h
    ld b, l
    ld b, a
    ld c, b
    ld c, c
    ld c, d
    ld c, e
    ld c, h
    ld c, l
    ld c, a
    ld d, b
    ld d, c
    ld d, d
    ld d, e
    ld d, h
    ld d, l
    ld d, a
    ld e, b
    ld e, c
    ld e, d
    ld e, e
    ld e, h
    ld e, l
    ld e, a
    ld h, b
    ld h, c
    ld h, d
    ld h, e
    ld h, h
    ld h, l
    ld h, a
    ld l, b
    ld l, c
    ld l, d
    ld l, e
    ld l, h
    ld l, l
    ld l, a
    ld a, b
    ld a, c
    ld a, d
    ld a, e
    ld a, h
    ld a, l
    ld a, a
    ; LD r, n
    ld b, 0
    ld c, 0x0f
    ld d, 127
    ld e, 0xff
    ld h, 0x12
    ld l, 0x34
    ld a, 0xab
    ; LD r, (HL)
    ld b, (hl)
    ld c, (hl)
    ld d, (hl)
    ld e, (hl)
    ld h, (hl)
    ld l, (hl)
    ld a, (hl)
    ; LD (HL), r
    ld (hl), b
    ld (hl), c
    ld (hl), d
    ld (hl), e
    ld (hl), h
    ld (hl), l
    ld (hl), a
    ; LD (HL), n
    ld (hl), 0xbe
    ; LD A, (BC) / (DE) / (nn)
    ld a, (bc)
    ld a, (de)
    ld a, (0x8000)
    ; LD (BC) / (DE) / (nn), A
    ld (bc), a
    ld (de), a
    ld (0x8000), a
    ; LD A, I / A, R / I, A / R, A
    ld a, i
    ld a, r
    ld i, a
    ld r, a
