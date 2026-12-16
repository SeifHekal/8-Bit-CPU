// @EXPECT acc 120
// @EXPECT ram 0 0
// @EXPECT ram 1 120
// ============================================================================
// Program: JZ Branch Demo (program_demo_jz.asm)
// Demonstrates both taken and not-taken JZ (Jump if Zero) branches.
//   1) First JZ at [01] is TAKEN (ACC == 0), skipping [02]..[05].
//   2) Second JZ at [07] is NOT TAKEN (ACC == 15), falling through to MUL 8.
// Expected result: ACC = 120, RAM[0] = 0, RAM[1] = 120.
// ============================================================================

LOAD  0       // [00] ACC = 0 (sets zero_flag = 1)
JZ    6       // [01] Taken (ACC == 0): jump to [06], skipping [02]..[05]
LOAD  31      // [02] Skipped by taken JZ at [01]
STORE 0       // [03] Skipped (would write 31 to RAM[0] if JZ failed)
LOAD  9       // [04] Skipped by taken JZ at [01]
STORE 0       // [05] Skipped (would write 9 to RAM[0] if JZ failed)

LOAD  15      // [06] Jump target: load nonzero value (ACC = 15, Z = 0)
JZ    12      // [07] Not taken (ACC != 0): fall through to [08]
MUL   8       // [08] ACC = 15 * 8 = 120
STORE 1       // [09] RAM[1] = 120 (save product)
LOAD  0       // [10] Clear ACC = 0
STORE 0       // [11] RAM[0] = 0
LOADM 1       // [12] Reload saved result (120) from RAM[1] into ACC
HALT          // [13] Stop: ACC = 120, RAM[0] = 0, RAM[1] = 120
