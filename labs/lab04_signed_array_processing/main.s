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
    ldr r0, =values       @ R0 = pointer to the current signed byte
    mov r1, #9            @ R1 = remaining element count
    mov r3, #0            @ R3 = final result (initialized to 0)
    mov r4, #0            @ R4 = changed_count (originally negative values)

loop:
    ldrsb r2, [r0]        @ R2 = current signed byte, sign-extended to 32 bits
    cmp r2, #0            @ Compare signed value with 0 (updates N, Z, C, V)
    bge non_negative      @ Signed R2 >= 0 (N = V): double value (includes 0)

    rsb r2, r2, #0        @ Negative: R2 = 0 - R2 (negate to positive)
    add r4, r4, #1        @ Increment changed_count
    b store_element

non_negative:
    lsl r2, r2, #1        @ Non-negative: R2 = R2 * 2

store_element:
    strb r2, [r0]         @ Store transformed low byte back in place
    add r0, r0, #1        @ Advance pointer by 1 byte
    subs r1, r1, #1       @ Decrement remaining count and set flags
    bne loop              @ Continue while R1 != 0 (offsets 0 through 8)

    lsl r3, r4, #2        @ R3 = changed_count * 4 (result = 4 << 2 = 16)

stop:
    nop
    b stop
.size main, .-main
