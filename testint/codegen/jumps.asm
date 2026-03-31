    org 0x4000
    ; JP nn — unconditional
    jp 0x5000
    ; JP cc, nn — all 8 conditions
    jp nz, 0x5000
    jp z,  0x5000
    jp nc, 0x5000
    jp c,  0x5000
    jp po, 0x5000
    jp pe, 0x5000
    jp p,  0x5000
    jp m,  0x5000
    ; JP (HL) / (IX) / (IY) — indirect
    jp (hl)
    jp (ix)
    jp (iy)
    ; JR e — relative, all conditions
    ; Target is jr_target: defined below — zealasm computes offset
jr_target:
    jr  jr_target
    jr nz, jr_target
    jr z,  jr_target
    jr nc, jr_target
    jr c,  jr_target
    ; DJNZ
    djnz jr_target
