module finite_state_machine (
    input  wire       clk,           // System clock (drives state transitions)
    input  wire       rst,           // Synchronous reset (returns CPU to start)
    input  wire [2:0] opcode,        // Current instruction opcode from ROM
    output reg        acc_en,        // 1 = allow Accumulator to save ALU result
    output reg        pc_en,         // 1 = allow Program Counter to increment
    output reg  [1:0] current_state  // Exposes active state for debugging/waveforms
);

    // Readable names for the 3 FSM states and the HALT instruction
    localparam S_FETCH = 2'b00,      // Step 1: Read instruction & let ALU settle
               S_EXEC  = 2'b01,      // Step 2: Save result & move to next instruction
               S_HALT  = 2'b10,      // Step 3: Stop CPU permanently until reset
               HALT    = 3'b111;     // Opcode that tells the CPU to stop

    // Internal wire holding the state we will move to on the next clock edge
    reg [1:0] next_state;

    // -------------------------------------------------------------------------
    // BLOCK 1: State Memory (Sequential Flip-Flops)
    // Updates the current state strictly on the rising edge of the clock.
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst)
            current_state <= S_FETCH;    // Start at FETCH when reset is pressed
        else
            current_state <= next_state; // Otherwise, move to the decided next state
    end

    // -------------------------------------------------------------------------
    // BLOCK 2: Next-State & Output Logic (Combinational Brain)
    // Decides what control signals to turn on and which state comes next.
    // -------------------------------------------------------------------------
    always @(*) begin
        // Default values: keep registers frozen unless a state turns them on
        acc_en     = 1'b0;
        pc_en      = 1'b0;
        next_state = S_FETCH;

        case (current_state)
            // 1. FETCH: Wait 1 cycle for ROM and ALU signals to stabilize
            S_FETCH: begin
                if (opcode == HALT)
                    next_state = S_HALT; // Stop if we fetched a HALT instruction
                else
                    next_state = S_EXEC; // Otherwise, move on to execute it
            end

            // 2. EXECUTE: Commit the math result and advance the Program Counter
            S_EXEC: begin
                acc_en     = 1'b1;       // Save ALU output into Accumulator
                pc_en      = 1'b1;       // Increment PC to point to next instruction
                next_state = S_FETCH;    // Go back to fetch the next instruction
            end

            // 3. HALT: Program finished; freeze everything until reset
            S_HALT: begin
                acc_en     = 1'b0;       // Lock Accumulator
                pc_en      = 1'b0;       // Lock Program Counter
                next_state = S_HALT;     // Loop here forever until rst = 1
            end

            // Safety net: recover cleanly if an invalid state ever occurs
            default: begin
                next_state = S_FETCH;
            end
        endcase
    end
endmodule
