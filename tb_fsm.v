`timescale 1ns / 1ps

module tb_fsm;
    reg        clk;
    reg        rst;
    reg        clk_en;
    reg  [2:0] opcode;
    reg        zero_flag;
    wire       acc_en;
    wire       pc_en;
    wire       pc_load;
    wire       ram_ew;
    wire [1:0] current_state;

    localparam S_FETCH = 2'b00,
               S_EXEC  = 2'b01,
               S_HALT  = 2'b10;

    finite_state_machine dut (
        .clk           (clk),
        .rst           (rst),
        .clk_en        (clk_en),
        .opcode        (opcode),
        .zero_flag     (zero_flag),
        .acc_en        (acc_en),
        .pc_en         (pc_en),
        .pc_load       (pc_load),
        .ram_ew        (ram_ew),
        .current_state (current_state)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task check_outputs;
        input [1:0] exp_state;
        input       exp_acc_en;
        input       exp_pc_en;
        input       exp_pc_load;
        input       exp_ram_ew;
        begin
            #1;
            if (current_state !== exp_state ||
                acc_en !== exp_acc_en ||
                pc_en !== exp_pc_en ||
                pc_load !== exp_pc_load ||
                ram_ew !== exp_ram_ew) begin
                $fatal(1, "FSM mismatch: state=%b (exp %b), acc_en=%b (exp %b), pc_en=%b (exp %b), pc_load=%b (exp %b), ram_ew=%b (exp %b)",
                       current_state, exp_state,
                       acc_en, exp_acc_en,
                       pc_en, exp_pc_en,
                       pc_load, exp_pc_load,
                       ram_ew, exp_ram_ew);
            end
        end
    endtask

    initial begin
        rst       = 1;
        clk_en    = 1;
        opcode    = 3'b000;
        zero_flag = 0;

        @(posedge clk);
        check_outputs(S_FETCH, 1'b0, 1'b0, 1'b0, 1'b0);

        // 1. LOAD / ADD / LOADM -> S_EXEC with acc_en=1, pc_en=1
        rst    = 0;
        opcode = 3'b001; // ADD
        @(posedge clk);
        check_outputs(S_EXEC, 1'b1, 1'b1, 1'b0, 1'b0);

        // Hold state when clk_en = 0
        clk_en = 0;
        @(posedge clk);
        check_outputs(S_EXEC, 1'b1, 1'b1, 1'b0, 1'b0);

        clk_en = 1;
        @(posedge clk);
        check_outputs(S_FETCH, 1'b0, 1'b0, 1'b0, 1'b0);

        // 2. STORE -> S_EXEC with ram_ew=1, pc_en=1
        opcode = 3'b101;
        @(posedge clk);
        check_outputs(S_EXEC, 1'b0, 1'b1, 1'b0, 1'b1);

        @(posedge clk);
        check_outputs(S_FETCH, 1'b0, 1'b0, 1'b0, 1'b0);

        // 3. JZ with zero_flag=1 -> pc_load=1, pc_en=0
        opcode    = 3'b110;
        zero_flag = 1'b1;
        @(posedge clk);
        check_outputs(S_EXEC, 1'b0, 1'b0, 1'b1, 1'b0);

        @(posedge clk);
        check_outputs(S_FETCH, 1'b0, 1'b0, 1'b0, 1'b0);

        // 4. JZ with zero_flag=0 -> pc_en=1, pc_load=0
        zero_flag = 1'b0;
        @(posedge clk);
        check_outputs(S_EXEC, 1'b0, 1'b1, 1'b0, 1'b0);

        @(posedge clk);
        check_outputs(S_FETCH, 1'b0, 1'b0, 1'b0, 1'b0);

        // 5. HALT -> S_HALT and stays halted until rst
        opcode = 3'b111;
        @(posedge clk);
        check_outputs(S_HALT, 1'b0, 1'b0, 1'b0, 1'b0);

        opcode = 3'b000;
        @(posedge clk);
        check_outputs(S_HALT, 1'b0, 1'b0, 1'b0, 1'b0);

        // 6. Synchronous reset returns from S_HALT to S_FETCH even with clk_en = 0
        rst    = 1;
        clk_en = 0;
        @(posedge clk);
        check_outputs(S_FETCH, 1'b0, 1'b0, 1'b0, 1'b0);

        $display("PASS: FSM state transitions and control outputs verified");
        $finish;
    end
endmodule
