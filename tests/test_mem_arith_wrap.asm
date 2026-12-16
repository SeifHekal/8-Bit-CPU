// @EXPECT acc 44
// @EXPECT ram 2 15
// @EXPECT ram 3 25
// @EXPECT ram 4 150
// @EXPECT ram 5 255
// @EXPECT ram 6 44
// ============================================================================
// Test: Memory-Mode Arithmetic, 8-Bit Wraparound & Labels (test_mem_arith_wrap.asm)
// Verifies:
//   - No-space comment stripping (full-line and inline)
//   - Memory-mode ALU operations: ADDM, SUBM, MULM
//   - 8-bit unsigned underflow (0 - 1 = 255) and overflow (255 + 1 = 0, 150 * 2 = 44)
//   - Symbolic label branch target (JZ DONE)
// ============================================================================
//comment-without-space
LOAD  15//inline-no-space (ACC = 15; also tests inline comment without space)
STORE 2       // [01] RAM[2] = 15
LOAD  10      // [02] ACC = 10
ADDM  2       // [03] Memory-mode add: ACC = 10 + RAM[2] (15) = 25
STORE 3       // [04] RAM[3] = 25
SUBM  2       // [05] Memory-mode sub: ACC = 25 - RAM[2] (15) = 10
MULM  2       // [06] Memory-mode mul: ACC = 10 * RAM[2] (15) = 150
STORE 4       // [07] RAM[4] = 150

LOAD  0       // [08] ACC = 0
SUB   1       // [09] 8-bit unsigned underflow: ACC = (0 - 1) mod 256 = 255
STORE 5       // [10] RAM[5] = 255
ADD   1       // [11] 8-bit unsigned overflow: ACC = (255 + 1) mod 256 = 0
JZ    DONE    // [12] Taken (ACC == 0): jump to symbolic label DONE ([15])
LOAD  31      // [13] Skipped by JZ DONE
STORE 5       // [14] Skipped (would overwrite RAM[5] if JZ failed)

DONE:
LOADM 4       // [15] Reload RAM[4] (150) into ACC
MUL   2       // [16] 8-bit mul wraparound: ACC = (150 * 2) mod 256 = 44
STORE 6       // [17] RAM[6] = 44
HALT          // [18] Stop: ACC = 44, RAM[2..6] = [15, 25, 150, 255, 44]
