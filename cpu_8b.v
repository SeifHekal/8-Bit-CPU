module cpu_8b #(
    parameter INIT_FILE = ""
) (
    input  wire       clk,       // System clock
    input  wire       rst,       // Synchronous reset
    input  wire       clk_en,    // Clock enable (single-cycle / stepped execution)
    output wire [7:0] acc_out,   // Current Accumulator value
    output wire [4:0] pc_out,    // Current Program Counter address
    output wire [1:0] state_out, // Current FSM state (00=FETCH, 01=EXEC, 10=HALT)
    input  wire [4:0] dbg_ram_addr, // Optional debug read address for Data RAM
    output wire [7:0] dbg_ram_data  // Optional debug read data from Data RAM
);

    // -------------------------------------------------------------------------
    // Internal Datapath & Control Wires
    // -------------------------------------------------------------------------
    wire [7:0] instr;            // 8-bit instruction fetched from ROM
    wire [2:0] opcode;           // Upper 3 bits of instruction (action)
    wire [4:0] imm;              // Lower 5 bits of instruction (0-31 operand)
    wire       acc_en;           // Enable signal for Accumulator
    wire       pc_en;            // Enable signal for Program Counter
    wire [7:0] alu_a;            // ALU input A (0 for LOAD, else acc_out)
    wire [7:0] alu_b;            // ALU input B (zero-extended immediate)
    wire [7:0] alu_y;            // ALU calculation result
    wire       pc_load;
    wire       ram_ew;
    wire       zero_flag;
    wire [7:0] ram_data_out;
    wire [7:0] acc_next;

    // -------------------------------------------------------------------------
    // Combinational Instruction Slicing & MUX Logic
    // -------------------------------------------------------------------------
    wire       is_alu_op;
    wire       mem_mode;
    wire [4:0] ram_addr;

    assign opcode    = instr[7:5];
    assign imm       = instr[4:0];
    assign is_alu_op = (opcode == 3'b001) || (opcode == 3'b010) || (opcode == 3'b011);
    assign mem_mode  = is_alu_op & instr[4];
    assign ram_addr  = mem_mode ? {1'b0, instr[3:0]} : imm;

    assign alu_a     = (opcode == 3'b000) ? 8'd0 : acc_out;
    assign alu_b     = mem_mode  ? ram_data_out :
                       is_alu_op ? {4'b0000, instr[3:0]} :
                                   {3'b000, imm};
    assign zero_flag = (acc_out == 8'd0);
    assign acc_next  = (opcode == 3'b100) ? ram_data_out : alu_y;

    // -------------------------------------------------------------------------
    // Sub-Module Instantiations
    // -------------------------------------------------------------------------
    // 1. 5-Bit Program Counter
    program_counter_5b u_pc (
        .clk         (clk),
        .pc_en       (pc_en & clk_en),
        .rst         (rst),
        .pc          (pc_out),
        .pc_load     (pc_load & clk_en),
        .target_addr (imm)
    );

    // 2. 32x8-Bit Program ROM
    prog_rom #(
        .INIT_FILE (INIT_FILE)
    ) u_rom (
        .address     (pc_out),
        .instruction (instr)
    );

    // 3. Mealy Control FSM
    finite_state_machine u_fsm (
        .clk           (clk),
        .rst           (rst),
        .clk_en        (clk_en),
        .opcode        (opcode),
        .acc_en        (acc_en),
        .pc_en         (pc_en),
        .current_state (state_out),
        .zero_flag     (zero_flag),
        .pc_load       (pc_load),
        .ram_ew        (ram_ew)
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
        .acc_en  (acc_en & clk_en),
        .rst     (rst),
        .acc_in  (acc_next),
        .acc_out (acc_out)
    );

    data_ram u_ram (
        .clk          (clk),
        .addr         (ram_addr),
        .ram_ew       (ram_ew & clk_en),
        .data_in      (acc_out),
        .data_out     (ram_data_out),
        .dbg_addr     (dbg_ram_addr),
        .dbg_data_out (dbg_ram_data)
    );

endmodule
