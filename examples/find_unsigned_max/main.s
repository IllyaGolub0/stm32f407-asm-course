.syntax unified
.cpu cortex-m4
.thumb
.global main

.section .data
.balign 4
array:
    .word 10, 0x80000000, 42, 0xF0000000, 99

.text
.type main, %function
.thumb_func
main:
    mov r0, #5            @ R0 = remaining element count
    mov r1, #0            @ R1 = unsigned maximum so far
    ldr r2, =array        @ R2 = pointer to current word

loop:
    ldr r3, [r2]          @ R3 = next unsigned 32-bit value
    cmp r1, r3
    bhs next_element      @ Unsigned max >= value: keep max (C = 1, no borrow)
    mov r1, r3
next_element:
    add r2, r2, #4        @ Each .word occupies four bytes
    subs r0, r0, #1
    bne loop              @ Stop after exactly five loads
    @ R1 = 0xF0000000 (4026531840 unsigned)

stop:
    nop
    b stop
.size main, .-main
