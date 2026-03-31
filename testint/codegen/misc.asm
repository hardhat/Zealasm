    org 0x4000
    ; No-operation / halt
    nop
    halt
    ; Interrupt enable / disable
    di
    ei
    ; Carry flag ops
    ccf
    scf
    ; Accumulator ops
    daa
    cpl
    ; Extended accumulator / register ops
    neg
    rld
    rrd
    ; Interrupt modes
    im 0
    im 1
    im 2
    ; Zeal-specific syscall shorthand (RST 0x08)
    sysc
