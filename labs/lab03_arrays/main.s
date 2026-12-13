.syntax unified
.cpu cortex-m4
.thumb
.global main

.data
.balign 4
numbers:
    .word 10, 20, 30, 40, 50

.balign 4
result:
 .space 12

.text
.type main, %function
.thumb_func
main:
    ldr r0, =numbers
    ldr r1, =result
    @ 1. result[0] = numbers[0] + numbers[1]
    ldr r2, [r0]
    ldr r5, [r0, #4]
    add r2, r2, r5  @ 10 + 20 = 30
    str r2, [r1]
    @ 2. result[1] = numbers[2] + numbers[3]
    ldr r3, [r0, #8]
    ldr r5, [r0, #12]
    add r3, r3, r5
    str r3, [r1, #4]    @ 30 + 40 = 70
    @ 3. result[2] = numbers[4]
    ldr r4, [r0, #16]
    str r4, [r1, #8]
stop:
    nop
    b stop
.size main, .-main
