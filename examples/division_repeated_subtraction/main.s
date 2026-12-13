.syntax unified
.cpu cortex-m4
.thumb
.global main

.text
.type main, %function
.thumb_func
main:
    mov r0, #60           @ R0 = remaining dividend, finally the remainder
    mov r1, #10           @ R1 = nonzero unsigned divisor
    mov r2, #0            @ R2 = quotient

loop:
    cmp r0, r1
    blo stop              @ Unsigned remaining dividend < divisor: finished
    sub r0, r0, r1
    add r2, r2, #1
    b loop
    @ At stop: quotient R2 = 6; remainder R0 = 0; divisor R1 = 10

stop:
    nop
    b stop
.size main, .-main
