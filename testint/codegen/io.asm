    org 0x4000
    ; IN A, (n) — port as immediate
    in a, (0)
    in a, (0x7f)
    in a, (0xff)
    ; IN r, (C) — all registers
    in b, (c)
    in c, (c)
    in d, (c)
    in e, (c)
    in h, (c)
    in l, (c)
    in a, (c)
    ; OUT (n), A — port as immediate
    out (0), a
    out (0x7f), a
    out (0xff), a
    ; OUT (C), r — all registers
    out (c), b
    out (c), c
    out (c), d
    out (c), e
    out (c), h
    out (c), l
    out (c), a
