; vim: ts=4 sw=4 expandtab:
    .title  6809 rom

; memory map (eagle/6809-sch.pdf):
;   0000-7fff   ram (62256, selected by !A15)
;   8000-bfff   i/o (IOSEL, 2K per device)
;   c000-ffff   rom (28C256, half selected by JP2)
;   fff0-ffff   vectors (vectab.asm)
    .bank   ram (BASE=0x0000,SIZE=0x8000)
    .bank   rom (BASE=0xc000,SIZE=0x3ff0)   ; stops short of the vectors

; areas are laid out within a bank in the order declared here
    .area   dp      (PAG,BANK=ram)          ; direct page, DP=0 out of reset
    .area   ram     (REL,CON,BANK=ram)
    .area   rom     (REL,CON,BANK=rom)
    .area   romdata (REL,CON,BANK=rom)

    .setdp  0,dp

stacktop = 0x8000                           ; top of ram

; zero page vars
    .area   dp
ATESTVAR:   .rmb    2
ATESTVAR2:  .rmb    2

; start of rom
    .area   rom
rombase:
    lds     #stacktop

    ; configure the uart
    bsr     uart_config

    ; display a nice welcome screen
    ldx     #welcome_str
    bsr     uart_write_string

romloop:
    ldx     #prompt_str
    bsr     uart_write_string

.readloop:
    bsr     uart_read

    cmpa    #'\r
    beq     .endofline

.echo:
    bsr     uart_write
    bra     .readloop

.endofline:
    bsr     uart_write
    lda     #'\n
    bsr     uart_write

    bra     romloop

unhandled_vector:
    bra     .

    .area romdata (REL,CON)
welcome_str:
    .asciz "welcome to the computer\r\n"
prompt_str:
    .asciz "> "

; vim: syntax=as6809:
