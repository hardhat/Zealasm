/*
 * SPDX-FileCopyrightText: 2026 hardhat (dmwick@yahoo.com)
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 * zealwrap.c - Z80 emulation wrapper for Zeal 8-bit OS binaries
 *
 * Loads stub.bin at 0x0000 and a Zeal binary at 0x4000, emulates a Z80 CPU
 * using libz80ex, and intercepts RST 0x08 syscalls via a port-based protocol
 * implemented in stub.asm.
 *
 * Usage:
 *   zealwrap [options] <binary.bin> [program-args...]
 *
 * Options:
 *   -b addr, --breakpoint addr   Print registers and halt when PC == addr
 *   -r, --registers              Dump all registers on exit
 *   -d start[:end]               Hex-dump memory range on exit (default 16 bytes)
 *   -D start[:end]               Disassemble memory range on exit
 *
 * Port protocol (must match stub.asm):
 *   pwrite(0x20, cmd)  -> do_syscall(); registers still valid for reading
 *   pread (0x20)       -> pending_result   (status byte, A)
 *   pread (0x21)       -> pending_count_hi (high byte of BC count)
 *   pread (0x22)       -> pending_count_lo (low byte  of BC count)
 *   pwrite(0x10, ch)   -> fputc(ch, stdout)
 *   pread (0x10)       -> fgetc(stdin)
 */

#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <libgen.h>
#include <limits.h>

#include <z80ex/z80ex.h>
#include <z80ex/z80ex_dasm.h>

/* ---------------------------------------------------------------------------
 * Memory layout
 * ------------------------------------------------------------------------- */
#define MEM_SIZE        0x10000u
#define STUB_LOAD_ADDR  0x0000u
#define BIN_LOAD_ADDR   0x4000u

/* Communication area in stub (must match stub.asm offsets) */
#define STUB_ARGS_PTR   0x0030u  /* 2 bytes LE: address of args string */
#define STUB_ARGS_CNT   0x0032u  /* 2 bytes LE: 0=no args, 1=args present */
#define STUB_ARGS_STR   0x0100u  /* args string, NUL-terminated */

/* ---------------------------------------------------------------------------
 * Port assignments (must match stub.asm)
 * ------------------------------------------------------------------------- */
#define PORT_SYSCALL    0x20
#define PORT_COUNT_HI   0x21
#define PORT_COUNT_LO   0x22
#define PORT_CHAR       0x10

/* ---------------------------------------------------------------------------
 * Zeal OS constants
 * ------------------------------------------------------------------------- */
/* Syscall numbers (L register value) */
#define ZOS_READ        0
#define ZOS_WRITE       1
#define ZOS_OPEN        2
#define ZOS_CLOSE       3
#define ZOS_SEEK        6
#define ZOS_EXIT        15

/* Open flags (H register on OPEN) */
#define ZOS_O_RDONLY    0
#define ZOS_O_WRONLY    1
#define ZOS_O_RDWR      2
#define ZOS_O_TRUNC     4
#define ZOS_O_CREAT    16

/* Error codes (from zos_err.asm) */
#define ERR_SUCCESS              0
#define ERR_FAILURE              1
#define ERR_NOT_IMPLEMENTED      2
#define ERR_NOT_SUPPORTED        3
#define ERR_NO_SUCH_ENTRY        4
#define ERR_INVALID_SYSCALL      5
#define ERR_INVALID_PARAMETER    6
#define ERR_INVALID_FILEDEV     13
#define ERR_CANNOT_REGISTER_MORE 20
#define ERR_NO_MORE_ENTRIES      21

/* ---------------------------------------------------------------------------
 * Global state
 * ------------------------------------------------------------------------- */
static uint8_t mem[MEM_SIZE];
static Z80EX_CONTEXT *cpu;

/* File descriptor table: index = Zeal dev number, value = host FILE*
 * dev 0 = stdout (write-only), dev 1 = stdin (read-only), dev 2+ = files */
#define MAX_DEVS 16
static FILE *dev_table[MAX_DEVS];
static int   next_dev = 2;

/* Syscall return values; set by pwrite callback, read by pread callback */
static uint8_t pending_result    = 0;
static uint8_t pending_count_hi  = 0;
static uint8_t pending_count_lo  = 0;

/* Emulation flow control */
static int exit_requested = 0;
static int exit_code      = 0;

/* Debug options */
static int      opt_registers   = 0;
static int      opt_dump        = 0;
static uint16_t dump_start      = 0, dump_end = 0;
static int      opt_dasm        = 0;
static uint16_t dasm_start      = 0, dasm_end = 0;
static int      opt_breakpoint  = 0;
static uint16_t breakpoint_addr = 0;

/* ---------------------------------------------------------------------------
 * Utilities
 * ------------------------------------------------------------------------- */

static void parse_range(const char *s, uint16_t *start, uint16_t *end,
                        unsigned default_size)
{
    char *colon = strchr(s, ':');
    *start = (uint16_t)strtoul(s, NULL, 0);
    if (colon)
        *end = (uint16_t)strtoul(colon + 1, NULL, 0);
    else
        *end = (uint16_t)(*start + default_size - 1u);
}

static int load_binary(const char *path, unsigned addr)
{
    FILE *f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "zealwrap: cannot open '%s': ", path);
        perror("");
        return -1;
    }
    size_t n = fread(&mem[addr], 1, MEM_SIZE - addr, f);
    fclose(f);
    return (int)n;
}

/* ---------------------------------------------------------------------------
 * Syscall dispatcher (called from pwrite callback when port == PORT_SYSCALL)
 * ------------------------------------------------------------------------- */

static void do_syscall(Z80EX_CONTEXT *c, uint8_t cmd)
{
    uint16_t hl = z80ex_get_reg(c, regHL);
    uint16_t de = z80ex_get_reg(c, regDE);
    uint16_t bc = z80ex_get_reg(c, regBC);
    uint8_t  h  = (uint8_t)(hl >> 8);

    pending_result   = ERR_SUCCESS;
    pending_count_hi = 0;
    pending_count_lo = 0;

    switch (cmd) {

    case ZOS_READ: {
        size_t n = 0;
        if (h == 1) {                               /* stdin */
            for (uint16_t i = 0; i < bc; i++) {
                int ch = fgetc(stdin);
                if (ch == EOF) break;
                mem[de + i] = (uint8_t)ch;
                n++;
            }
        } else if (h < MAX_DEVS && dev_table[h]) {
            n = fread(&mem[de], 1, bc, dev_table[h]);
            /* Real Zeal OS returns A=ERR_SUCCESS, BC=0 at EOF for file reads.
             * ERR_NO_MORE_ENTRIES is only correct for READDIR, not READ. */
        } else {
            pending_result = ERR_INVALID_FILEDEV;
        }
        pending_count_hi = (uint8_t)(n >> 8);
        pending_count_lo = (uint8_t)(n & 0xFFu);
        break;
    }

    case ZOS_WRITE: {
        size_t n = 0;
        if (h == 0) {                               /* stdout */
            n = fwrite(&mem[de], 1, bc, stdout);
            fflush(stdout);
        } else if (h < MAX_DEVS && dev_table[h]) {
            n = fwrite(&mem[de], 1, bc, dev_table[h]);
        } else {
            pending_result = ERR_INVALID_FILEDEV;
        }
        pending_count_hi = (uint8_t)(n >> 8);
        pending_count_lo = (uint8_t)(n & 0xFFu);
        break;
    }

    case ZOS_OPEN: {
        if (next_dev >= MAX_DEVS) { pending_result = (uint8_t)(-ERR_CANNOT_REGISTER_MORE); break; }
        const char *filename = (const char *)&mem[bc];
        const char *mode;
        if (h == ZOS_O_RDONLY)
            mode = "rb";
        else if (h & ZOS_O_CREAT)
            mode = "wb";               /* create / truncate */
        else if ((h & ZOS_O_RDWR) == ZOS_O_RDWR)
            mode = "r+b";
        else
            mode = "wb";
        FILE *f = fopen(filename, mode);
        if (!f) { pending_result = (uint8_t)(-ERR_FAILURE); break; }
        dev_table[next_dev] = f;
        pending_result = (uint8_t)next_dev++;
        break;
    }

    case ZOS_CLOSE:
        if (h >= 2 && h < MAX_DEVS && dev_table[h]) {
            fclose(dev_table[h]);
            dev_table[h] = NULL;
        } else if (h >= 2) {
            pending_result = ERR_INVALID_FILEDEV;
        }
        break;

    case ZOS_SEEK: {
        /* H=dev, DE=offset (signed 16-bit), BC=whence (0=SET,1=CUR,2=END) */
        if (bc >= 3) { pending_result = ERR_INVALID_PARAMETER; break; }
        static const int whence_map[] = { SEEK_SET, SEEK_CUR, SEEK_END };
        if (h >= 2 && h < MAX_DEVS && dev_table[h])
            fseek(dev_table[h], (long)(int16_t)de, whence_map[bc]);
        else
            pending_result = ERR_INVALID_FILEDEV;
        break;
    }

    case ZOS_EXIT:
        exit_code      = h;
        exit_requested = 1;
        break;
    }
}

/* ---------------------------------------------------------------------------
 * z80ex callbacks
 * ------------------------------------------------------------------------- */

static Z80EX_BYTE mread_cb(Z80EX_CONTEXT *c, Z80EX_WORD addr,
                            int m1, void *data)
{
    (void)c; (void)m1; (void)data;
    return mem[addr];
}

static void mwrite_cb(Z80EX_CONTEXT *c, Z80EX_WORD addr,
                      Z80EX_BYTE value, void *data)
{
    (void)c; (void)data;
    mem[addr] = value;
}

static Z80EX_BYTE pread_cb(Z80EX_CONTEXT *c, Z80EX_WORD port, void *data)
{
    (void)c; (void)data;
    switch (port & 0xFFu) {
    case PORT_SYSCALL:  return pending_result;
    case PORT_COUNT_HI: return pending_count_hi;
    case PORT_COUNT_LO: return pending_count_lo;
    case PORT_CHAR:     return (Z80EX_BYTE)fgetc(stdin);
    default:            return 0xFF;
    }
}

static void pwrite_cb(Z80EX_CONTEXT *c, Z80EX_WORD port,
                      Z80EX_BYTE value, void *data)
{
    (void)data;
    switch (port & 0xFFu) {
    case PORT_SYSCALL:
        do_syscall(c, value);
        break;
    case PORT_CHAR:
        fputc(value, stdout);
        fflush(stdout);
        break;
    }
}

static Z80EX_BYTE intread_cb(Z80EX_CONTEXT *c, void *data)
{
    (void)c; (void)data;
    return 0xFF;
}

/* ---------------------------------------------------------------------------
 * Debug output
 * ------------------------------------------------------------------------- */

static void dump_registers(void)
{
    fprintf(stderr, "AF =%04X  BC =%04X  DE =%04X  HL =%04X\n",
            z80ex_get_reg(cpu, regAF),  z80ex_get_reg(cpu, regBC),
            z80ex_get_reg(cpu, regDE),  z80ex_get_reg(cpu, regHL));
    fprintf(stderr, "AF'=%04X  BC'=%04X  DE'=%04X  HL'=%04X\n",
            z80ex_get_reg(cpu, regAF_), z80ex_get_reg(cpu, regBC_),
            z80ex_get_reg(cpu, regDE_), z80ex_get_reg(cpu, regHL_));
    fprintf(stderr, "IX =%04X  IY =%04X  SP =%04X  PC =%04X\n",
            z80ex_get_reg(cpu, regIX),  z80ex_get_reg(cpu, regIY),
            z80ex_get_reg(cpu, regSP),  z80ex_get_reg(cpu, regPC));
    fprintf(stderr, "I  =%02X    R  =%02X    IM =%d   IFF1=%d IFF2=%d\n",
            z80ex_get_reg(cpu, regI),   z80ex_get_reg(cpu, regR),
            z80ex_get_reg(cpu, regIM),
            z80ex_get_reg(cpu, regIFF1), z80ex_get_reg(cpu, regIFF2));
}

static void dump_memory(uint16_t start, uint16_t end)
{
    for (unsigned a = start; a <= (unsigned)end; a += 16) {
        fprintf(stderr, "%04X:", a);
        unsigned row_end = (a + 15u < (unsigned)end) ? a + 15u : (unsigned)end;
        for (unsigned i = a; i <= row_end; i++)
            fprintf(stderr, " %02X", mem[i]);
        fputc('\n', stderr);
        if (row_end == 0xFFFFu) break;   /* prevent wrap-around */
    }
}

static Z80EX_BYTE dasm_readbyte(Z80EX_WORD addr, void *data)
{
    (void)data;
    return mem[addr];
}

static void disassemble(uint16_t start, uint16_t end)
{
    unsigned addr = start;
    while (addr <= (unsigned)end) {
        char buf[64];
        int t1, t2;
        int len = z80ex_dasm(buf, (int)sizeof(buf), 0, &t1, &t2,
                             dasm_readbyte, (Z80EX_WORD)addr, NULL);
        fprintf(stderr, "%04X  %s\n", addr, buf);
        addr += (unsigned)len;
        if (addr < (unsigned)start) break;   /* 16-bit overflow */
    }
}

/* ---------------------------------------------------------------------------
 * main
 * ------------------------------------------------------------------------- */

int main(int argc, char *argv[])
{
    int binary_idx = -1;

    /* --- Parse options -------------------------------------------------- */
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "-r") == 0 ||
            strcmp(argv[i], "--registers") == 0) {
            opt_registers = 1;

        } else if ((strcmp(argv[i], "-b") == 0 ||
                    strcmp(argv[i], "--breakpoint") == 0) && i + 1 < argc) {
            opt_breakpoint  = 1;
            breakpoint_addr = (uint16_t)strtoul(argv[++i], NULL, 0);

        } else if (strcmp(argv[i], "-d") == 0 && i + 1 < argc) {
            opt_dump = 1;
            parse_range(argv[++i], &dump_start, &dump_end, 16);

        } else if (strcmp(argv[i], "-D") == 0 && i + 1 < argc) {
            opt_dasm = 1;
            parse_range(argv[++i], &dasm_start, &dasm_end, 16);

        } else if (argv[i][0] != '-') {
            binary_idx = i;
            break;

        } else {
            fprintf(stderr, "zealwrap: unknown option: %s\n", argv[i]);
            return 1;
        }
    }

    if (binary_idx < 0) {
        fprintf(stderr,
                "usage: zealwrap [options] <binary.bin> [args...]\n"
                "options:\n"
                "  -b addr, --breakpoint addr  halt and dump regs at address\n"
                "  -r, --registers             dump registers on exit\n"
                "  -d start[:end]              hex dump on exit (default 16 bytes)\n"
                "  -D start[:end]              disassemble on exit\n");
        return 1;
    }

    /* --- Locate stub.bin (same directory as zealwrap executable) -------- */
    char stub_path[PATH_MAX];
    {
        char argv0_buf[PATH_MAX];
        strncpy(argv0_buf, argv[0], PATH_MAX - 1);
        argv0_buf[PATH_MAX - 1] = '\0';
        snprintf(stub_path, sizeof(stub_path), "%s/stub.bin", dirname(argv0_buf));
    }

    /* --- Initialise -------------------------------------------------------- */
    memset(mem, 0, sizeof(mem));
    dev_table[0] = stdout;
    dev_table[1] = stdin;

    if (load_binary(stub_path, STUB_LOAD_ADDR) < 0)
        return 1;
    if (load_binary(argv[binary_idx], BIN_LOAD_ADDR) < 0)
        return 1;

    /* --- Write args string and communication area ----------------------- */
    {
        char *p = (char *)&mem[STUB_ARGS_STR];
        int args_present = (binary_idx + 1 < argc);
        for (int i = binary_idx + 1; i < argc; i++) {
            if (i > binary_idx + 1) *p++ = ' ';
            size_t len = strlen(argv[i]);
            memcpy(p, argv[i], len);
            p += len;
        }
        *p = '\0';

        /* args_ptr at STUB_ARGS_PTR, little-endian */
        mem[STUB_ARGS_PTR]     = (uint8_t)(STUB_ARGS_STR & 0xFFu);
        mem[STUB_ARGS_PTR + 1] = (uint8_t)(STUB_ARGS_STR >> 8);
        /* args_cnt at STUB_ARGS_CNT, little-endian */
        int len = (int)(p - (char *)&mem[STUB_ARGS_STR]);
        mem[STUB_ARGS_CNT]     = args_present ? len&255 : 0;
        mem[STUB_ARGS_CNT + 1] = (len>>8 & 255);
    }

    /* --- Create CPU and run --------------------------------------------- */
    cpu = z80ex_create(mread_cb,   NULL,
                       mwrite_cb,  NULL,
                       pread_cb,   NULL,
                       pwrite_cb,  NULL,
                       intread_cb, NULL);

    /* PC starts at 0x0000 (boot stub sets up SP, DE, BC then jumps to 0x4000) */
    z80ex_set_reg(cpu, regPC, 0x0000);

    while (!exit_requested && !z80ex_doing_halt(cpu)) {
        if (opt_breakpoint &&
            z80ex_get_reg(cpu, regPC) == breakpoint_addr) {
            fprintf(stderr, "Breakpoint at %04X\n", breakpoint_addr);
            dump_registers();
            break;
        }
        z80ex_step(cpu);
    }

    /* --- Exit-time debug output ----------------------------------------- */
    if (opt_registers) dump_registers();
    if (opt_dump)      dump_memory(dump_start, dump_end);
    if (opt_dasm)      disassemble(dasm_start, dasm_end);

    z80ex_destroy(cpu);
    return exit_code;
}
