// Only x1..x15 are used so that the image also runs on the RV32E core.

.section .text
.global _start
.global main

_start:
    j       hlt             // no core starts at 0x00

.org 0x10
    li      s1, 0           // frv_1
    j       init
.org 0x20
    li      s1, 1           // frv_4ccx
    j       init
.org 0x30
    li      s1, 2           // frv_8
    j       init
.org 0x40
    li      s1, 3           // frv_1csr
    j       init

init:
    addi x1, zero, 0
    addi x2, zero, 0
    addi x3, zero, 0
    addi x4, zero, 0
    addi x5, zero, 0
    addi x6, zero, 0
    addi x7, zero, 0
    addi x8, zero, 0
    addi x10, zero, 0
    addi x11, zero, 0
    addi x12, zero, 0
    addi x13, zero, 0
    addi x14, zero, 0
    addi x15, zero, 0

    // The test uses no .data or .bss (the cores may run concurrently)

    // stack: 256 bytes per core from the top of the on-chip RAM
    li      sp, 0x20000FF0
    slli    t0, s1, 8
    sub     sp, sp, t0
    mv      a0, s1          // a0 = core id
    j       main

hlt:
    j hlt
