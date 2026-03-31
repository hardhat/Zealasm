    org 0x4000
    ; DB — define byte(s) — one value per statement
    .db 0x00
    .db 0xff
    .db 42
    .db 0x12
    .db 0x34
    .db 0x56
    ; DW — define word(s) — one value per statement
    .dw 0x0000
    .dw 0x1234
    .dw 0xffff
    .dw 0xabcd
    .dw 0x5678
    ; DM — define message (ASCII, no null terminator)
    .dm "AB"
    ; DS — define space (fills with 0x00)
    .ds 4
