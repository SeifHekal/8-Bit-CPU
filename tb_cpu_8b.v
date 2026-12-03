`timescale 1ns / 1ps

module tb_cpu_8b;
    reg        clk;
    reg        rst;
    wire [7:0] acc_out;
    wire [3:0] pc_out;
    wire [1:0] state_out;

    // Instantiate the complete 8-bit CPU
    cpu_8b dut (
        .clk       (clk),
        .rst       (rst),
        .acc_out   (acc_out),
        .pc_out    (pc_out),
        .state_out (state_out)
    );

    // 10 ns clock period (rising edges at 5, 15, 25, 35... ns)
    initial clk = 0;
    always #5 clk = ~clk;

    // Print signal values simultaneously in Transcript
    initial begin
        $monitor("Time=%0t ns | rst=%b | state=%b | pc=%0d | acc_out=%0d",
                 $time, rst, state_out, pc_out, acc_out);
    end

    // Stimulus
    initial begin
        // 1. Apply synchronous reset for the first clock edge (5 ns)
        rst = 1;
        #12;

        // 2. Release reset at 12 ns and run all 5 instructions + HALT
        rst = 0;
        #130; // Runs through 145 ns (ample time to reach and hold S_HALT)

        $stop;
    end
endmodule
