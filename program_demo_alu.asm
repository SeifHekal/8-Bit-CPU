// @EXPECT acc 255
// @EXPECT ram 31 255
// ============================================================================
// Program: ALU Max-Value Demo (program_demo_alu.asm)
// Reaches the maximum unsigned 8-bit value (255 = 0xFF) using 4-bit immediate
// ALU operations (max immediate = 15), then verifies a RAM[31] round-trip.
// Calculation: 15 * 15 + 15 + 15 = 225 + 30 = 255.
// ============================================================================

LOAD  15      // [00] ACC = 15 (largest 4-bit ALU immediate)
MUL   15      // [01] ACC = 15 * 15 = 225
ADD   15      // [02] ACC = 225 + 15 = 240
ADD   15      // [03] ACC = 240 + 15 = 255 (max unsigned 8-bit value)
STORE 31      // [04] RAM[31] = 255 (highest 5-bit Data RAM address)
LOADM 31      // [05] Reload RAM[31] (255) back into ACC
HALT          // [06] Stop: ACC = 255, RAM[31] = 255
