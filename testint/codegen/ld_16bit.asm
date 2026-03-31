    org 0x4000
    ; LD rr, nn
    ld bc, 0x0000
    ld de, 0x1234
    ld hl, 0xabcd
    ld sp, 0xfffe
    ld ix, 0x5678
    ld iy, 0x9abc
    ; LD HL/dd/IX/IY, (nn)
    ld hl, (0x8000)
    ld bc, (0x8000)
    ld de, (0x8000)
    ld sp, (0x8000)
    ld ix, (0x8000)
    ld iy, (0x8000)
    ; LD (nn), HL/dd/IX/IY
    ld (0x8000), hl
    ld (0x8000), bc
    ld (0x8000), de
    ld (0x8000), sp
    ld (0x8000), ix
    ld (0x8000), iy
    ; LD SP, HL / IX / IY
    ld sp, hl
    ld sp, ix
    ld sp, iy
    ; PUSH / POP
    push bc
    push de
    push hl
    push af
    push ix
    push iy
    pop bc
    pop de
    pop hl
    pop af
    pop ix
    pop iy
