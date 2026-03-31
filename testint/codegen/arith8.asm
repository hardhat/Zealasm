    org 0x4000
    ; ADD A, r
    add a, b
    add a, c
    add a, d
    add a, e
    add a, h
    add a, l
    add a, a
    add a, (hl)
    add a, 0
    add a, 0xff
    add a, (ix+3)
    add a, (iy+3)
    ; ADC A, r
    adc a, b
    adc a, c
    adc a, d
    adc a, e
    adc a, h
    adc a, l
    adc a, a
    adc a, (hl)
    adc a, 0x10
    adc a, (ix+5)
    adc a, (iy+5)
    ; SUB r
    sub b
    sub c
    sub d
    sub e
    sub h
    sub l
    sub a
    sub (hl)
    sub 0x42
    sub (ix+7)
    sub (iy+7)
    ; SBC A, r
    sbc a, b
    sbc a, c
    sbc a, d
    sbc a, e
    sbc a, h
    sbc a, l
    sbc a, a
    sbc a, (hl)
    sbc a, 0x10
    sbc a, (ix+9)
    sbc a, (iy+9)
    ; AND r
    and b
    and c
    and d
    and e
    and h
    and l
    and a
    and (hl)
    and 0xf0
    and (ix+1)
    and (iy+1)
    ; OR r
    or b
    or c
    or d
    or e
    or h
    or l
    or a
    or (hl)
    or 0x0f
    or (ix+1)
    or (iy+1)
    ; XOR r
    xor b
    xor c
    xor d
    xor e
    xor h
    xor l
    xor a
    xor (hl)
    xor 0x55
    xor (ix+1)
    xor (iy+1)
    ; CP r
    cp b
    cp c
    cp d
    cp e
    cp h
    cp l
    cp a
    cp (hl)
    cp 0x80
    cp (ix+1)
    cp (iy+1)
