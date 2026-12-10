// @EXPECT acc 120
// @EXPECT ram 0 0
// @EXPECT ram 1 120
// Address 1 is for the sum; Address 0 is for the counter.
LOAD  1       // Initialize the accumulator with 1.
STORE 1       // RAM[1] = 1 (the running sum).
LOAD  5       // Initialize the accumulator with 5.
STORE 0       // RAM[0] = 5 (the counter).
LOADM 0       // Load the counter from RAM[0].
JZ    14      // If the counter is zero, load and keep the final sum.
LOADM 1       // Load the running sum from RAM[1].
MULM  0       // Multiply the sum by RAM[0] (the current counter).
STORE 1       // Save the updated sum back to RAM[1].
LOADM 0       // Load the counter from RAM[0].
SUB   1       // Decrement the accumulator.
STORE 0       // Save the decremented counter to RAM[0].
LOAD  0       // Set the accumulator to zero.
JZ    4       // Loop back to address 4 while the counter is being checked.
LOADM 1       // Counter is nonzero: reload the sum.
HALT          // Stop with the result in RAM[1].
