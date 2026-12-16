// @EXPECT acc 7
// @EXPECT ram 10 7
// ============================================================================
// Test: 5-Bit Program Counter Wraparound (test_pc_wrap.asm)
// Verifies end-to-end PC wraparound from address 31 back to address 0:
//   1) At [00], ACC = 0 after reset, so JZ 30 jumps to the top of ROM ([30]).
//   2) [30] loads ACC = 7; [31] stores 7 to RAM[10] and increments PC (31 -> 0).
//   3) Back at [00], ACC = 7 (nonzero), so JZ 30 is NOT taken -> falls through.
//   4) [01] HALT stops the CPU with ACC = 7 and RAM[10] = 7.
// ============================================================================

JZ    30      // [00] Pass 1 (ACC==0): jump to [30]. Pass 2 (ACC==7): fall through
HALT          // [01] Pass 2 stop point after PC wraps 31 -> 0 (ACC = 7, RAM[10] = 7)
HALT          // [02] ROM padding (addresses [02]..[29])
HALT          // [03] ROM padding
HALT          // [04] ROM padding
HALT          // [05] ROM padding
HALT          // [06] ROM padding
HALT          // [07] ROM padding
HALT          // [08] ROM padding
HALT          // [09] ROM padding
HALT          // [10] ROM padding
HALT          // [11] ROM padding
HALT          // [12] ROM padding
HALT          // [13] ROM padding
HALT          // [14] ROM padding
HALT          // [15] ROM padding
HALT          // [16] ROM padding
HALT          // [17] ROM padding
HALT          // [18] ROM padding
HALT          // [19] ROM padding
HALT          // [20] ROM padding
HALT          // [21] ROM padding
HALT          // [22] ROM padding
HALT          // [23] ROM padding
HALT          // [24] ROM padding
HALT          // [25] ROM padding
HALT          // [26] ROM padding
HALT          // [27] ROM padding
HALT          // [28] ROM padding
HALT          // [29] ROM padding
LOAD  7       // [30] Top of ROM: ACC = 7 (nonzero, clears zero_flag)
STORE 10      // [31] RAM[10] = 7; pc_en increments 5-bit PC: 31 + 1 -> wraps to [00]
