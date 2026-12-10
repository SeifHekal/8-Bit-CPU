// @EXPECT acc 255
// @EXPECT ram 31 255
// Reach the maximum unsigned 8-bit value using supported operations.
// Calculation: 15 * 15 + 15 + 15 = 255.
LOAD 15       // ACC = 15.
MUL 15        // ACC = 15 * 15 = 225.
ADD 15        // ACC = 225 + 15 = 240.
ADD 15        // ACC = 240 + 15 = 255.
STORE 31      // RAM[31] = 255.
LOADM 31      // Reload 255 into the accumulator.
HALT          // Stop with ACC=255 and RAM[31]=255.
