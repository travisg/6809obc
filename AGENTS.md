# AGENTS.md

This file provides guidance to AI coding agents working with code in this repository.

## What this is

A Motorola 6809 single-board computer: `eagle/` holds the rev 1 board (Eagle 6.6 schematic and layout, plus PDF renders), and `rom/` holds the boot ROM monitor in 6809 assembly. The monitor sets up the 16550 UART and echoes input lines at a `> ` prompt.

## Building the ROM

```sh
cd rom && ./build    # main.asm uart.asm vectab.asm -> rom.ihx, rom.bin, rom.c000.bin
cd rom && ./clean
```

Toolchain, both on PATH:
- ASxxxx **V6** `as6809` and `aslink` (built locally in `~/src/asxxxx/asxv6pxx/asxmak/linux/exe/`). V6 command-line syntax differs from V5: output name via `-o+rom`, area bases via `-a area=addr` (`-b` is for *banks*), Intel hex renamed with `-i+rom.ihx`.
- `hex2bin.py` from the Python `intelhex` package (`uv tool install intelhex`).

Outputs: `rom.c000.bin` is the 16K image of `C000-FFFF`; `rom.bin` is a 32K image of `8000-FFFF` for a whole 28C256, with the ROM in the upper half. There are no tests. To check that a change doesn't move code, compare `rom.ihx` (sorted) or the `rom.rst` listing before and after.

## Memory map (from `eagle/6809-sch.pdf`)

| Range | Device | Decode |
|---|---|---|
| `0000-7FFF` | 32K SRAM (62256) | `!A15` |
| `8000-BFFF` | I/O, 2K per select | 74HC139 on A14/A15, 74HC138 on A11-A13 |
| `C000-FFFF` | 28C256 EEPROM, upper 16K | 74HC139 on A14/A15; the EEPROM's A14 is the CPU's, so always high |

Within I/O: `IOSEL0-3` at `8000/8800/9000/9800` (16550 UART on `IOSEL0`, regs at `8000-8007`), and `EXTIOSEL0-3` at `A000-BFFF` go to the expansion header. The UART runs at 115200 8N1 off a 1.8432 MHz crystal (divisor 1).

JP2 is the EEPROM's write enable: it ties `!WE` to VCC (write-protected) or to GND. The CPU's clock is the 8 MHz oscillator on EXTAL, so a 68B09's E clock is 2 MHz. The 16550's INTR drives `!IRQ` through a PN2222; its MR is tied low, so RESET does not reset the UART.

## ROM layout

The three `.asm` files are assembled together into **one module** (`rom.rel`), so symbols are shared across files without `.globl`, and branch range (`bsr` is ±128 bytes) spans file boundaries in the order `main`, `uart`, `vectab`.

`main.asm` declares the memory layout, so the build passes no addresses:
- `.bank ram` (`0000`, 32K) holds area `dp` (the direct page, 256 bytes, DP is 0 after reset) then `ram`. `.setdp 0,dp` lets the assembler use direct addressing for `dp` variables.
- `.bank rom` (`C000`, size `0x3FF0`) holds `rom` (code) then `romdata` (strings and constants). The size stops short of the vectors, so the linker reports an error if the ROM overflows into them.
- `vectab.asm` is an `ABS` area at `FFF0` with the 6809 vector table. Reset goes to `rombase`; all others go to `unhandled_vector`.
- The stack starts at `stacktop = 0x8000`, the top of RAM.

Areas within a bank are laid out in the order they're declared in `main.asm`. Uninitialized storage (`.rmb`) emits nothing to the hex file.

## Other branches

- `rev2`, `kicad-rev2`: rev 2 board work (Eagle, then a KiCad import).
- `kicad-rev1`: KiCad import of this rev 1 board.
- `rom_c`: WIP monitor rewritten in C with gcc6809 and lwtools, targeting a 6850 UART. It still uses the old libihex build for `rom/`.
