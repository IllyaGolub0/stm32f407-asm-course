.syntax unified
.cpu cortex-m4
.thumb
.global main

.text
.type main, %function
.thumb_func
main:
    mov r0, #17
    lsl r1, r0, #1        @ x << 1 = x * 2: 17 * 2 = 34
    lsl r2, r1, #1        @ x << 2 = x * 4: 17 * 4 = 68
    @ R0 = 17, R1 = 34, R2 = 68

stop:
    nop
    b stop
.size main, .-main
