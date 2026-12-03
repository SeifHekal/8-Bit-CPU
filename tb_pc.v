`timescale 1ns / 1ps

module tb_pc;
    reg        clk;
    reg        pc_en;
    reg        rst;
    wire [3:0] pc;

    // Instantiate the program counter
    program_counter_4b dut (
        .clk   (clk),
        .pc_en (pc_en),
        .rst   (rst),
        .pc    (pc)
    );

    // 10 ns clock period (100 MHz)
    initial clk = 0;
    always #5 clk = ~clk;

    // Print signal changes in Transcript
    initial begin
        $monitor("Time=%0t ns | rst=%b pc_en=%b | pc=%0d (4'b%b)",
                 $time, rst, pc_en, pc, pc);
    end

    // Stimulus
    initial begin
        // 1. Reset test
        rst   = 1;
        pc_en = 0;
        #12; // Wait past first posedge clk at 5 ns

        // 2. Count up while pc_en = 1
        rst   = 0;
        pc_en = 1;
        #30; // Captures 3 rising clock edges (15, 25, 35 ns) -> counts 1, 2, 3

        // 3. Hold test while pc_en = 0
        pc_en = 0;
        #20; // Passes 2 rising clock edges (45, 55 ns) -> stays at 3

        // 4. Resume counting while pc_en = 1
        pc_en = 1;
        #10; // Rising clock edge at 65 ns -> increments to 4

        // 5. Synchronous reset override while pc_en = 1
        rst   = 1;
        #10; // Rising clock edge at 75 ns -> clears back to 0

        $stop;
    end
endmodule
