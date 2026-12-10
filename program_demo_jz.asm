// @EXPECT acc 120
// @EXPECT ram 0 0
// @EXPECT ram 1 120
// Demonstrate taken and not-taken JZ branches.
// The first JZ skips addresses 2-5; the second falls through to MUL.
// Result: ACC=120, RAM[0]=0, RAM[1]=120.
LOAD  0    // Set the accumulator to zero.
JZ    6    // Taken: jump to address 6.
LOAD  31   // Skipped by the first JZ.
STORE 0    // Skipped by the first JZ.
LOAD  9    // Skipped by the first JZ.
STORE 0    // Skipped by the first JZ.
LOAD  15   // Load a nonzero value before the second JZ.
JZ    12   // Not taken: the accumulator is nonzero, so continue at address 8.
MUL   8    // Multiply 15 by 8, producing 120.
STORE 1    // Save the result in RAM[1].
LOAD  0    // Clear the accumulator.
STORE 0    // Store 0 in RAM[0].
LOADM 1    // Read the saved result back into the accumulator.
HALT       // Stop with the result in ACC and RAM[1].
