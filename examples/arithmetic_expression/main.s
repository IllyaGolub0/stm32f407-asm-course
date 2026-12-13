.syntax unified
.cpu cortex-m4
.thumb
.global main

.text
.type main, %function
.thumb_func
main:
    @ (A + 8B + 7C - 27) / 4; A = 25, B = 19, C = 99
    mov r0, #25           @ A = 25
    mov r1, #19           @ B = 19
    add r0, r0, r1, lsl #3 @ A + 8B = 177; 8B = B << 3
    mov r1, #7            @ Coefficient for C
    mov r2, #99           @ C = 99
    mla r0, r1, r2, r0    @ A + 8B + 7C = 870; 7C = C * 7
    sub r0, r0, #27       @ A + 8B + 7C - 27 = 843
    asr r0, r0, #2        @ Divide by 4: R0 = 210 (0xD2), remainder 3
    @ ASR rounds negative values down, not toward zero

stop:
    nop
    b stop
.size main, .-main
