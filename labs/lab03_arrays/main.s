.syntax unified
.cpu cortex-m4
.thumb
.global main

.data
@ TODO: Declare the input and destination arrays required by your variant.
@ TODO: Use .balign 4 before each word array.

.text
.type main, %function
.thumb_func
main:
    @ TODO: Implement your variant using explicit loads and stores.
    @ TODO: Preserve original values until their last use; do not use loops.
    nop

stop:
    nop
    b stop
.size main, .-main
