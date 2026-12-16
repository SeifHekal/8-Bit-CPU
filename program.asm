// @EXPECT acc 120
// @EXPECT ram 0 0
// @EXPECT ram 1 120
// ============================================================================
// Program: 5! Factorial Loop (program.asm)
// Computes 5! = 5 * 4 * 3 * 2 * 1 = 120 using memory-mode multiplication.
// Memory map:
//   RAM[0] = loop counter (starts at 5, decrements to 0)
//   RAM[1] = running product (starts at 1, ends at 120)
// ============================================================================

LOAD  1       // [00] ACC = 1 (initial product)
STORE 1       // [01] RAM[1] = 1 (running product)
LOAD  5       // [02] ACC = 5 (factorial input N = 5)
STORE 0       // [03] RAM[0] = 5 (loop counter)

LOADM 0       // [04] Loop start: load counter from RAM[0]
JZ    14      // [05] If counter == 0, exit loop -> jump to [14]
LOADM 1       // [06] Load running product from RAM[1]
MULM  0       // [07] ACC = product * RAM[0] (current counter)
STORE 1       // [08] Save updated product back to RAM[1]
LOADM 0       // [09] Reload counter from RAM[0]
SUB   1       // [10] Decrement counter: ACC = counter - 1
STORE 0       // [11] Save decremented counter to RAM[0]
LOAD  0       // [12] Set ACC = 0 (forces zero_flag = 1)
JZ    4       // [13] Unconditional jump back to loop start [04]

LOADM 1       // [14] Loop done (counter == 0): reload final 5! = 120
HALT          // [15] Stop: ACC = 120, RAM[0] = 0, RAM[1] = 120
