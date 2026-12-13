.syntax unified
.cpu cortex-m4
.thumb
.global main

.section .data
SIGN_DATA:
    .byte 13, -10, 9, 14, -18, -9, 12, -19, 16

.text
.type main, %function
.thumb_func
main:
    ldr r0, =SIGN_DATA    @ R0 = byte pointer
    mov r1, #9            @ R1 = remaining element count
    mov r3, #0            @ R3 = signed sum

loop:
    ldrsb r2, [r0]        @ R2 = current value, sign-extended to 32 bits
    @ For -10 (0xF6), LDRSB gives 0xFFFFFFF6; LDRB would give +246
    add r3, r3, r2
    add r0, r0, #1        @ Each .byte occupies one byte
    subs r1, r1, #1
    bne loop
    @ R3 = 13 - 10 + 9 + 14 - 18 - 9 + 12 - 19 + 16 = 8

stop:
    nop
    b stop
.size main, .-main
