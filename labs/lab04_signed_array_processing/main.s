.syntax unified
.cpu cortex-m4
.thumb
.global main

.data
values:
    .byte 13, -10, 0, 14, -18, -9, 12, -19, 16

.text
.type main, %function
.thumb_func
main:
    ldr r0, =values       @ R0 = pointer to the first signed byte
    @ TODO: R0 = pointer, R1 = remaining count, R2 = current signed value.
    @ TODO: Use LDRSB and the comparisons or parity test for your variant.
    @ TODO: Calculate the final expression in R3; keep the count in R4.
    nop

stop:
    nop
    b stop
.size main, .-main
