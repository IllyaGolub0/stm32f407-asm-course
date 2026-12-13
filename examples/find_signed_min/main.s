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
    ldrsb r3, [r0]        @ R3 = signed minimum, initialized from first byte
    add r0, r0, #1
    mov r1, #8            @ Only eight elements remain after the first load

loop:
    ldrsb r2, [r0]        @ R2 = current signed value
    cmp r2, r3
    bge next_element      @ Signed current >= minimum: keep minimum (N = V)
    @ BHS compares unsigned values; BGE compares signed values
    mov r3, r2
next_element:
    add r0, r0, #1
    subs r1, r1, #1
    bne loop              @ Eight loads here: offsets 1 through 8 only
    @ R3 = -19 (0xFFFFFFED); R0 points one byte past the array

stop:
    nop
    b stop
.size main, .-main
