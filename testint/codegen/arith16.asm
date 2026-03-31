    org 0x4000
    ; ADD HL, rr
    add hl, bc
    add hl, de
    add hl, hl
    add hl, sp
    ; ADC HL, rr
    adc hl, bc
    adc hl, de
    adc hl, hl
    adc hl, sp
    ; SBC HL, rr
    sbc hl, bc
    sbc hl, de
    sbc hl, hl
    sbc hl, sp
    ; ADD IX, rr
    add ix, bc
    add ix, de
    add ix, ix
    add ix, sp
    ; ADD IY, rr
    add iy, bc
    add iy, de
    add iy, iy
    add iy, sp
    ; INC rr
    inc bc
    inc de
    inc hl
    inc sp
    inc ix
    inc iy
    ; DEC rr
    dec bc
    dec de
    dec hl
    dec sp
    dec ix
    dec iy
