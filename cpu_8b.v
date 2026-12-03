module cpu_8b (
    input  wire       clk,       // System clock
    input  wire       rst,       // Synchronous reset
    output wire [7:0] acc_out,   // Current Accumulator value
    output wire [3:0] pc_out,    // Current Program Counter address
    output wire [1:0] state_out  // Current FSM state (00=FETCH, 01=EXEC, 10=HALT)
);

    // -------------------------------------------------------------------------
    // Internal Datapath & Control Wires
    // -------------------------------------------------------------------------
    wire [7:0] instr;            // 8-bit instruction fetched from ROM
    wire [2:0] opcode;           // Upper 3 bits of instruction (action)
    wire [4:0] imm;              // Lower 5 bits of instruction (0?31 operand)
    wire       acc_en;           // Enable signal for Accumulator
    wire       pc_en;            // Enable signal for Program Counter
    wire [7:0] alu_a;            // ALU input A (0 for LOAD, else acc_out)
    wire [7:0] alu_b;            // ALU input B (zero-extended immediate)
    wire [7:0] alu_y;            // ALU calculation result

    // -------------------------------------------------------------------------
    // Combinational Instruction Slicing & MUX Logic
    // -------------------------------------------------------------------------
    assign opcode = instr[7:5];
    assign imm    = instr[4:0];
    assign alu_b  = {3'b000, imm};                        // Zero-extend 5-bit imm to 8 bits
    assign alu_a  = (opcode == 3'b000) ? 8'd0 : acc_out;  // Select 0 for LOAD, else ACC

    // -------------------------------------------------------------------------
    // Sub-Module Instantiations
    // -------------------------------------------------------------------------
    // 1. 4-Bit Program Counter
    program_counter_4b u_pc (
        .clk   (clk),
        .pc_en (pc_en),
        .rst   (rst),
        .pc    (pc_out)
    );

    // 2. 16x8-Bit Program ROM (Hardcoded instructions)
    prog_rom u_rom (
        .address     (pc_out),
        .instruction (instr)
    );

    // 3. Moore Control FSM
    finite_state_machine u_fsm (
        .clk           (clk),
        .rst           (rst),
        .opcode        (opcode),
        .acc_en        (acc_en),
        .pc_en         (pc_en),
        .current_state (state_out)
    );

    // 4. Combinational 8-Bit ALU
    alu u_alu (
        .a (alu_a),
        .b (alu_b),
        .s (opcode),
        .y (alu_y)
    );

    // 5. 8-Bit Accumulator Register
    accumulator_8b u_acc (
        .clk     (clk),
        .acc_en  (acc_en),
        .rst     (rst),
        .acc_in  (alu_y),
        .acc_out (acc_out)
    );

endmodule
