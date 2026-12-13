# Practical Work 4 — Conditional Processing of Signed Arrays

Work in `labs/lab04_signed_array_processing/` on branch `lab04` in your personal
fork. Follow the [student workflow](../../docs/student-workflow.md).
Build from the repository root: `make PROJECT=labs/lab04_signed_array_processing`.
Complete Labs 1–3 first.

## Goal

Combine loads, arithmetic, comparisons, branches, and loop control into a small
algorithm. Process signed bytes using `LDRSB`, sign extension, pointer iteration,
and signed conditions. Practice `TST`, `ADD`, `SUB`, `RSB` or `NEG`, `LSL`, and
`STRB` where your variant needs them. Functions, stack frames, and procedure
calls are not part of this lab.

## Before you begin

A signed byte represents -128 through 127 in two's complement. `LDRSB` extends
the sign bit to a 32-bit register: the byte `0xF6` (-10) becomes `0xFFFFFFF6`.
`LDRB` would produce `0x000000F6` (+246). Use **LDRSB for every array read**.
A register may display a negative value as hexadecimal; interpret the full
32-bit two's-complement value, not just the last two digits.

`CMP a, b` sets flags as if calculating `a - b`, without changing the operands.
Choose the branch according to the order of those operands:

| Branch after `CMP a, b` | Signed condition | Flags |
|---|---|---|
| `BLT` | a < b | N != V |
| `BGT` | a > b | Z = 0 and N = V |
| `BGE` | a >= b | N = V |
| `BLE` | a <= b | Z = 1 or N != V |

`BHS/BLO` test unsigned ordering and do not replace these signed branches.
For example, -10 is less than 0 as a signed value, but `0xFFFFFFF6` is greater
than 0 as an unsigned value. Place each conditional branch immediately after
the comparison or test whose flags it uses.

Useful fragments (R2 contains the current signed value):

```asm
    cmp r2, #0
    bge next_element      @ Skip negative-only work when R2 >= 0
    rsb r2, r2, #0        @ R2 = 0 - R2; NEG is another spelling
```

```asm
    tst r2, #1            @ Test the low bit without changing R2
    bne next_element      @ Odd: low bit is 1, including for negative values
```

```asm
    lsl r2, r2, #1        @ R2 *= 2
    strb r2, [r0]         @ Store the low byte at the current pointer
```

Each fragment illustrates a separate operation; it is not a complete variant.
`STRB` does not change R2 or the pointer. Store before advancing R0. All stored
results for the supplied input fit in a signed byte. In general, doubling can
overflow a byte, and the absolute value of -128 (+128) cannot fit in a signed
byte; the supplied array avoids these cases. Keep sums in 32-bit registers.

## Guided examples

Before implementing your variant, work through all six examples below. Each
listing is a complete, separately buildable project in `examples/`. Predict
the results, then build and step through the code in Cortex-Debug. Pause at
`main` and inspect the final registers at `stop`.

### Example 1 — Find the maximum unsigned word

Build: `make PROJECT=examples/find_unsigned_max`.

Walk through five words and keep the largest unsigned value.

```asm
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
```

R0 = 0, R1 = `0xF0000000` (4026531840 unsigned), R2 = `array + 20`, R3 = 99.
After `CMP r1, r3`, `BHS` skips the update when the current maximum is already
greater than or equal to the new value. Watch the pointer advance by four bytes
and the counter decrease after each load.

### Example 2 — Multiply using shifts

Build: `make PROJECT=examples/shift_multiply`.

Double 17, then double that result again.

```asm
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
```

R0 = 17, R1 = 34, R2 = 68. Each `LSL #1` multiplies its input by two, so
two successive shifts multiply the original value by four. Step through the
three instructions and compare the register values.

### Example 3 — Sum signed bytes

Build: `make PROJECT=examples/sum_signed_bytes`.

Load nine signed bytes and add them to a 32-bit sum.

```asm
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
```

R0 = `SIGN_DATA + 9`, R1 = 0, R2 = 16, R3 = 8. At the second load,
`LDRSB` turns byte `0xF6` into `0xFFFFFFF6` (-10); `LDRB` would give +246.
Watch the pointer advance by one byte and `SUBS` set the flags used by `BNE`.

### Example 4 — Evaluate an arithmetic expression

Build: `make PROJECT=examples/arithmetic_expression`.

Calculate `(A + 8B + 7C - 27) / 4` for A = 25, B = 19, C = 99.

```asm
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
```

R0 = 210 (`0xD2`), R1 = 7, R2 = 99. Follow R0 through 177, 870, 843,
and 210. The shifted `ADD` calculates A + 8B; `MLA` adds 7C. `ASR #2`
divides the positive numerator by four, discarding the remainder of 3. For
negative inputs, arithmetic right shift rounds down rather than toward zero.

### Example 5 — Find the minimum signed byte

Build: `make PROJECT=examples/find_signed_min`.

Initialize the minimum from the first byte, then compare the remaining bytes.

```asm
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
```

R0 = `SIGN_DATA + 9`, R1 = 0, R2 = 16, R3 = -19 (`0xFFFFFFED`).
After `CMP r2, r3`, `BGE` keeps the minimum when the current signed value is
greater than or equal to it. Compare this signed condition with `BHS` in
Example 1. The first byte is read before the loop, so only eight iterations
remain; the last load reads offset 8.

### Example 6 — Divide by repeated subtraction

Build: `make PROJECT=examples/division_repeated_subtraction`.

Subtract 10 from 60 repeatedly and count the successful subtractions.

```asm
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
```

R0 = 0 (remainder), R1 = 10 (divisor), R2 = 6 (quotient). `BLO` ends the
loop when the unsigned remainder is less than the divisor. Equality allows
another subtraction. Watch R0 decrease by 10 and R2 increase by one. The
divisor must be nonzero; a zero divisor would prevent this loop from finishing.

The signed-array examples use their own input data; their results are not
the answers for the lab array below. In your report, briefly record the expected
and observed result of each example. Explain one negative load, a taken and an
untaken signed branch, and the effect of a shift.

## Required tasks

1. Complete all six guided examples above. Then use your Lab 1 variant number
   (1–7) and read its algorithm below.
2. All variants use the **same nine signed bytes**, already in `main.s`:

   ```asm
   values:
       .byte 13, -10, 0, 14, -18, -9, 12, -19, 16
   ```

3. Before coding, write pseudocode and manually trace all nine input elements.
   Predict the final result, event count, and final array in decimal and hex.
4. Complete `main.s` for your variant. Use one forward traversal with a byte
   pointer and `LDRSB`. Use `CMP` with signed branches for value comparisons;
   Variant 5 uses `TST` with `BEQ/BNE` to test parity. Use `SUBS` followed
   immediately by `BNE` for the loop counter. Initialize every working register
   before using it. Do not unroll the loop or hardcode answers.
5. Use the register roles below. Use R5–R7 for temporary values if needed.
   Keep your result and event count available at `stop`.
6. Only variants 4 and 6 modify the array, using `STRB` in place. Do not create
   a second array. All other variants leave the array unchanged. Use shifts,
   not `MUL` or `MLA`, for multiplication by powers of two.
7. Build, debug, and compare the complete register and memory results with
   your manual predictions. Restart the debug session before each run so the
   shared reset handler restores the original `.data` from Flash.

| Register | Role |
|---|---|
| R0 | Pointer to current byte; at `stop`, `values + 9` |
| R1 | Remaining loop count; at `stop`, 0 |
| R2 | Current signed value; may be transformed before storing |
| R3 | Running sum where needed; final `result` after the loop |
| R4 | Event count defined by your variant |
| R5–R7 | Temporary values, bounds, or previous element as needed |

For variants 1–6, start with count 9 and read offsets 0–8 in the loop. Variant 7
loads the first element before the loop, advances the pointer, then processes
the remaining **8** elements. Advance the pointer by one byte per loop iteration.
The final one-past-end pointer must never be dereferenced. Every branch path
must reach the pointer advance and counter decrement exactly once.

## Variants

Use zero as neither positive nor negative. Initialize sums and counts to zero.
Calculate the sums and counts during one traversal, then calculate `result`
after the loop. Keep `result` in R3 and the count in R4. R3 may hold the running
sum until the final calculation; note that sum in your report before replacing
it with `result`. Use R5–R7 for temporary values as needed.

Multiplication by 2, 4, or 8 must use `LSL #1`, `LSL #2`, or `LSL #3`.
Prepare negative bounds in a register before the loop, for example by loading
10 and using `RSB` to obtain -10. All arithmetic results stay in 32-bit registers;
only the array elements in variants 4 and 6 are stored as bytes.

### Variant 1 — Positive sum and negative count

Add up the positive values. Count the negative values. Skip zero.
Keep the array unchanged.

Calculate:

```text
positive_sum   = sum of values > 0
negative_count = number of values < 0
```

Then:

```text
result = positive_sum + negative_count * 4
```

Use a shift for multiplication by 4. Keep `negative_count` in R4.

### Variant 2 — Negative sum and positive count

Add up the negative values, keeping their signs. Count the positive values.
Skip zero and keep the array unchanged.

Calculate:

```text
negative_sum   = sum of values < 0
positive_count = number of values > 0
```

Then:

```text
result = negative_sum + positive_count * 8
```

Use a shift for multiplication by 8. Keep `positive_count` in R4.

### Variant 3 — High values and low values

Use **T = 10**. Add values greater than T to the sum. Count values less than
-T. Values equal to either bound do not contribute. Keep the array unchanged.

Calculate:

```text
sum_high  = sum of values > T
count_low = number of values < -T
```

Then:

```text
result = sum_high - count_low * 4
```

Use signed comparisons with both T and -T, and a shift for multiplication by 4.
Keep `count_low` in R4.

### Variant 4 — Transform negative and non-negative values

Make negative values positive. Double all other values, including zero.
Count how many values were originally negative.

For every element:

```text
if value < 0:
    value = -value
    changed_count += 1
else:
    value = value * 2

store value back to the same array element
```

Then:

```text
result = changed_count * 4
```

Use `RSB` or `NEG` for negation, `LSL #1` for doubling, and `STRB` to store
**every** transformed element. Use `LSL #2` for the final result. Keep
`changed_count` in R4. All transformed values in the supplied array fit in a
signed byte; no byte overflow occurs.

### Variant 5 — Even value sum and odd count

Add up the even values, keeping their signs. Count the odd values.
Keep the array unchanged.

For every element:

```text
if value is even:
    even_sum += value
else:
    odd_count += 1
```

Then:

```text
result = even_sum + odd_count * 2
```

Use `TST` with bit 0: a zero bit means even, a one bit means odd. This also
works for negative two's-complement values: -10 is even and -9 is odd.
Zero is even and adds zero to the sum. Use a shift for multiplication by 2.
Keep `odd_count` in R4.

### Variant 6 — Clamp values to a range

Use **LOW = -10** and **HIGH = 13**. Replace values outside this range with
the nearest bound. Count the replacements and sum the resulting values.

For every element:

```text
if value < LOW:
    value = LOW
    changed_count += 1
else if value > HIGH:
    value = HIGH
    changed_count += 1
else:
    keep value unchanged

store value back to the same array element
clamped_sum += value
```

Then:

```text
result = clamped_sum + changed_count * 4
```

Use signed comparisons and `STRB`. A value equal to LOW or HIGH is unchanged
and does not increase the count. Use a shift for multiplication by 4.
Keep `changed_count` in R4.

### Variant 7 — Adjacent increases

Compare each value with the value directly before it. If it is greater, add
the increase to the sum and count that pair. Keep the array unchanged.

Load the first byte into `previous` before the loop. Process the remaining
eight elements:

```text
if value > previous:
    increase_sum += value - previous
    increase_count += 1

previous = value
```

Always update `previous`, even when the value is equal or smaller.

Then:

```text
result = increase_sum + increase_count * 2
```

Use a signed comparison, `SUB` for the difference, and a shift for
multiplication by 2. Keep `increase_count` in R4. Compare only adjacent pairs;
do not compare the last element to the first.

## Manual trace and debugging

Trace the algorithm manually in your own format. For variant 7, include the
previous value and adjacent difference. Record the sum (where needed), the
count, and the final expression. Write the final nine bytes in hexadecimal,
in increasing address order.

Build from the repository root:

```bash
make PROJECT=labs/lab04_signed_array_processing
```

Press **F5**, select `labs/lab04_signed_array_processing`, and pause at `main`.
The starter builds but contains no solution; its registers are not lab results.
After loading the address into R0, open a Memory View at that address covering
nine bytes. Set breakpoints before the final expression and on the `nop` at
`stop`. Step through at least one taken and one untaken decision. Inspect the
sum (where needed) and count before the final expression, then continue to
`stop` to check `result`. Capture the final registers and the entire array.
You can inspect memory from the Debug Console:

```text
-exec p/x &values
-exec x/9db &values
-exec x/9bx &values
```

`x/9db` displays signed decimal bytes; `x/9bx` displays their hexadecimal encoding.
Variants 1–3, 5, and 7 must show that the original bytes are unchanged.

| Register | Meaning | Expected value | Debugger value |
|---|---|---|---|
| R0 | One byte past the array (record actual address) | values + 9 | |
| R1 | Remaining count | 0 | |
| R2 | Last current/transformed value in your implementation | | |
| R3 | Variant result (decimal and 32-bit hex) | | |
| R4 | Variant event count | | |

Answer briefly in your report:

1. What does loading byte `0xF6` produce with `LDRSB` and with `LDRB`?
2. For variants using `CMP`, why does your signed branch match its operand
   order? What could go wrong with an unsigned branch? For Variant 5, explain
   why testing bit 0 works for both positive and negative values.
3. Which instruction sets the flags for each decision branch and for `BNE`?
4. Why is the pointer increment 1? Which offsets are read, and how many times
   does the loop execute? Explain the special initialization for variant 7.
5. Explain your variant's sum or transformation, count, and final expression.
   Include what happens at zero, equality, and any bounds. Which shift
   implements the multiplication in your expression?

## Debugging and submission

Submit commented `main.s` and append a **Student report** to this README with
your name, GitHub username, variant, pseudocode, manual trace, final array in
decimal and hex, intermediate sum/count, final expression, expected and
observed register values, guided-example observations, answers, and a
2–3 sentence conclusion. Preserve the instructions.
Create `screenshots/` inside this lab directory. Include and reference
`screenshots/debug_registers.png` and `screenshots/debug_memory.png` from your
report. Both screenshots must show your completed variant paused at `stop`.

Open a PR from `lab04` to `master` **in your own fork** and send the instructor
its URL. If a classroom platform or LMS is used, submit the same PR URL there.
Address feedback on `lab04` and merge only after `@ant112342` approves the current
work, following the student workflow. A push or merge alone does not count as
lab acceptance. Do not commit `build/` or generated `.o`, `.elf`, `.bin`, or
`.map` files.

---

## Student report

### Name: Illia Holub

### GitHub Username: IllyaGolub0

### Variant 4 — Transform negative and non-negative values

| Index | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Initial `values` (dec) | 13 | -10 | 0 | 14 | -18 | -9 | 12 | -19 | 16 |
| Initial `values` (hex) | `0x0D` | `0xF6` | `0x00` | `0x0E` | `0xEE` | `0xF7` | `0x0C` | `0xED` | `0x10` |

---

## 1. Guided examples observations

**Example 1 (`find_unsigned_max`):** Expected and observed: `R0 = 0`, `R1 = 0xF0000000` (`4026531840` unsigned), `R2 = 0x20000014` (`array + 20`), `R3 = 99` (`0x63`). `CMP r1, r3` followed by unsigned `BHS` keeps the larger unsigned word while `R2` advances by 4 bytes per `.word` element.

**Example 2 (`shift_multiply`):** Expected and observed: `R0 = 17` (`0x11`), `R1 = 34` (`0x22`), `R2 = 68` (`0x44`). **Effect of a shift:** each `LSL #1` shifts all bits left by one position and inserts `0` at bit 0, multiplying by 2 (`17 << 1 = 34`, then `34 << 1 = 68`, equivalent to `17 × 4`).

**Example 3 (`sum_signed_bytes`):** Expected and observed: `R0 = 0x20000009` (`SIGN_DATA + 9`), `R1 = 0`, `R2 = 16` (`0x10`), `R3 = 8` (`0x08`). **Negative load:** when loading the second byte `-10` (`0xF6`), `LDRSB` copies sign bit 7 (`1`) into bits 31–8 to produce `0xFFFFFFF6` (`-10` in 32-bit two's complement), whereas `LDRB` would zero-extend it to `0x000000F6` (`+246`).

**Example 4 (`arithmetic_expression`):** Expected and observed: `R0 = 210` (`0xD2`), `R1 = 7`, `R2 = 99` (`0x63`). Stepping through `R0` produces `25 -> 177 -> 870 -> 843 -> 210`; `LSL #3` computes `8B`, `MLA` adds `7C`, and `ASR #2` divides the positive numerator by 4 (discarding remainder 3).

**Example 5 (`find_signed_min`):** Expected and observed: `R0 = 0x20000009` (`SIGN_DATA + 9`), `R1 = 0`, `R2 = 16` (`0x10`), `R3 = -19` (`0xFFFFFFED`). **Taken and untaken signed branches:** starting from `R3 = 13`, on element 1 (`R2 = -10`), `CMP r2, r3` yields `-10 - 13 = -23` (`N = 1, V = 0`, so `N != V`), so `BGE next_element` is **not taken** and `R3` becomes `-10`. On element 2 (`R2 = 9`), `CMP r2, r3` yields `9 - (-10) = 19` (`N = 0, V = 0`, so `N == V`), so `BGE next_element` **is taken** and `R3` remains `-10`.

**Example 6 (`division_repeated_subtraction`):** Expected and observed: `R0 = 0` (remainder), `R1 = 10` (divisor), `R2 = 6` (quotient). `BLO stop` exits only when `R0 < R1` unsigned (`0 < 10`); when `R0 == 10`, the branch is not taken and one final subtraction runs.

---

## 2. Pseudocode and manual trace

### Pseudocode

```text
ptr           = &values
count         = 9
result        = 0
changed_count = 0

while count > 0:
    value = sign_extend_byte(*ptr)
    if value < 0:
        value = -value
        changed_count = changed_count + 1
    else:
        value = value * 2
    *ptr = low_byte(value)
    ptr = ptr + 1
    count = count - 1

result = changed_count * 4
```

### Manual trace

| Iter | Offset | Address | Loaded byte | `LDRSB` `R2` (dec / 32-bit hex) | `CMP R2, #0` -> `BGE` | Operation | Transformed `R2` (dec / 32-bit hex) | Stored byte | `R4` (`changed_count`) | `R0` after `+1` | `R1` after `SUBS` |
|---:|---:|---|---|---|---|---|---|---|---:|---|---:|
| 1 | 0 | `0x20000000` | `0x0D` | `13` (`0x0000000D`) | Taken (`13 >= 0`) | `LSL #1` | `26` (`0x0000001A`) | `0x1A` | 0 | `0x20000001` | 8 |
| 2 | 1 | `0x20000001` | `0xF6` | `-10` (`0xFFFFFFF6`) | Not taken (`-10 < 0`) | `RSB #0`, `R4++` | `10` (`0x0000000A`) | `0x0A` | 1 | `0x20000002` | 7 |
| 3 | 2 | `0x20000002` | `0x00` | `0` (`0x00000000`) | Taken (`0 >= 0`) | `LSL #1` | `0` (`0x00000000`) | `0x00` | 1 | `0x20000003` | 6 |
| 4 | 3 | `0x20000003` | `0x0E` | `14` (`0x0000000E`) | Taken (`14 >= 0`) | `LSL #1` | `28` (`0x0000001C`) | `0x1C` | 1 | `0x20000004` | 5 |
| 5 | 4 | `0x20000004` | `0xEE` | `-18` (`0xFFFFFFEE`) | Not taken (`-18 < 0`) | `RSB #0`, `R4++` | `18` (`0x00000012`) | `0x12` | 2 | `0x20000005` | 4 |
| 6 | 5 | `0x20000005` | `0xF7` | `-9` (`0xFFFFFFF7`) | Not taken (`-9 < 0`) | `RSB #0`, `R4++` | `9` (`0x00000009`) | `0x09` | 3 | `0x20000006` | 3 |
| 7 | 6 | `0x20000006` | `0x0C` | `12` (`0x0000000C`) | Taken (`12 >= 0`) | `LSL #1` | `24` (`0x00000018`) | `0x18` | 3 | `0x20000007` | 2 |
| 8 | 7 | `0x20000007` | `0xED` | `-19` (`0xFFFFFFED`) | Not taken (`-19 < 0`) | `RSB #0`, `R4++` | `19` (`0x00000013`) | `0x13` | 4 | `0x20000008` | 1 |
| 9 | 8 | `0x20000008` | `0x10` | `16` (`0x00000010`) | Taken (`16 >= 0`) | `LSL #1` | `32` (`0x00000020`) | `0x20` | 4 | `0x20000009` | 0 |

### Predictions

* **Intermediate count before final expression:** `changed_count` (`R4`) = `4` (`0x00000004`) — the four originally negative values are `-10`, `-18`, `-9`, and `-19`. (Variant 4 does not compute a running sum.)
* **Final expression:** `result = changed_count * 4 = 4 << 2 = 16` decimal = `0x00000010` hex (`R3`).
* **Final array (decimal):** `[26, 10, 0, 28, 18, 9, 24, 19, 32]`
* **Final array (hex, increasing address order `0x20000000`–`0x20000008`):** `1A 0A 00 1C 12 09 18 13 20`

---

## 3. ARM Assembly source code

The source code is located in the `main.s` file.

---

## 4. Debugging

### Register values at `stop`

| Register | Meaning | Expected value | Debugger value |
|---|---|---|---|
| `R0` | One byte past the array (`values + 9`) | `0x20000009` | `0x20000009` |
| `R1` | Remaining count | `0` (`0x00000000`) | `0x00000000` |
| `R2` | Last transformed value (`16 * 2`) | `32` (`0x00000020`) | `0x00000020` |
| `R3` | Variant result (`changed_count * 4`) | `16` (`0x00000010`) | `0x00000010` |
| `R4` | Variant event count (`changed_count`) | `4` (`0x00000004`) | `0x00000004` |

### Array contents at `stop` (`&values = 0x20000000`)

| Format | Initial `values` | Expected final `values` | Observed final `values` |
|---|---|---|---|
| Signed decimal (`x/9db &values`) | `13, -10, 0, 14, -18, -9, 12, -19, 16` | `26, 10, 0, 28, 18, 9, 24, 19, 32` | `26, 10, 0, 28, 18, 9, 24, 19, 32` |
| Hexadecimal (`x/9bx &values`) | `0D F6 00 0E EE F7 0C ED 10` | `1A 0A 00 1C 12 09 18 13 20` | `1A 0A 00 1C 12 09 18 13 20` |

### Screenshots

![Register values at stop](screenshots/debug_registers.png)

![Memory contents at stop](screenshots/debug_memory.png)

---

## 5. Theoretical Questions

1. **What does loading byte `0xF6` produce with `LDRSB` and with `LDRB`?**
   `LDRSB` sign-extends bit 7 (`1`) across bits 31–8, producing `0xFFFFFFF6` (`-10` in 32-bit two's complement). `LDRB` zero-extends the byte, producing `0x000000F6` (`+246`).
2. **Why does the signed branch match `CMP`'s operand order, and what could go wrong with an unsigned branch?**
   `CMP r2, #0` computes `R2 - 0` and sets the condition flags. `BGE non_negative` branches when `N == V`, meaning signed `R2 >= 0` (first operand >= second operand), so non-negative values (including `0`) jump to `non_negative` while negative values (`R2 < 0`, `N != V`) fall through to `RSB` and increment `R4`. Using an unsigned branch such as `BHS` instead would treat `0xFFFFFFF6` (`-10`) as the large unsigned value `4294967286 >= 0` (`C = 1`, no borrow), so the branch would always be taken, negative values would never be negated, and `changed_count` would remain `0`.
3. **Which instruction sets the flags for each decision branch and for `BNE`?**
   `CMP r2, #0` sets the APSR flags (`N, Z, C, V`) used by `BGE non_negative`. `SUBS r1, r1, #1` decrements the loop counter and updates the flags (`Z = 1` when `R1` reaches `0`), which control `BNE loop`.
4. **Why is the pointer increment 1? Which offsets are read, and how many times does the loop execute? Explain the special initialization for Variant 7.**
   Each element in `values` is a `.byte` (1 byte in byte-addressed memory), so `add r0, r0, #1` advances to the next element. The loop runs **9** times, reading and writing offsets **0 through 8** (`0x20000000`–`0x20000008`), and stops with `R0 = values + 9` (`0x20000009`) without ever dereferencing that address. Variant 7 compares each element with the previous element, so it must preload `values[0]` into `previous` and advance the pointer before the loop, leaving **8** iterations (offsets 1 through 8) to avoid comparing out of bounds.
5. **Explain Variant 4's transformation, count, and final expression (including zero, equality, and shift):**
   For every signed byte loaded with `LDRSB`, strictly negative elements (`R2 < 0`: `-10, -18, -9, -19`) are negated in place with `RSB r2, r2, #0` and increment `changed_count` (`R4`) by `1`. Non-negative elements — including **zero** (`0 == 0` satisfies `R2 >= 0`, so `BGE` is taken) — are doubled using `LSL r2, r2, #1` (`0` remains `0`, and `13, 14, 12, 16` become `26, 28, 24, 32`) without incrementing `changed_count`. Every transformed byte is stored back in place with `STRB r2, [r0]`. After the loop ends with `R4 = 4`, the final expression `result = changed_count * 4` is calculated with `LSL r3, r4, #2` (left shift by 2 multiplies by `2^2 = 4`), producing `R3 = 16` (`0x00000010`).

---

## 6. Short Conclusion

All final register values and modified memory bytes matched the manual trace for Variant 4: the four negative values (`-10, -18, -9, -19`) were negated and counted (`R4 = 4`), the five non-negative values (including `0`) were doubled in place, and the array at `0x20000000` became `[26, 10, 0, 28, 18, 9, 24, 19, 32]` (`1A 0A 00 1C 12 09 18 13 20`). The final left shift `LSL #2` produced `R3 = 16` (`0x00000010`) with `R0 = 0x20000009` and `R1 = 0`, confirming that the ARM Assembly program works correctly.

---
