    org 0x4000
    ; CALL nn — unconditional
    call 0x5000
    ; CALL cc, nn — all 8 conditions
    call nz, 0x5000
    call z,  0x5000
    call nc, 0x5000
    call c,  0x5000
    call po, 0x5000
    call pe, 0x5000
    call p,  0x5000
    call m,  0x5000
    ; RET — unconditional
    ret
    ; RET cc — all 8 conditions
    ret nz
    ret z
    ret nc
    ret c
    ret po
    ret pe
    ret p
    ret m
    ; Return-from-interrupt variants
    reti
    retn
    ; RST — all 8 vectors
    rst 0x00
    rst 0x08
    rst 0x10
    rst 0x18
    rst 0x20
    rst 0x28
    rst 0x30
    rst 0x38
