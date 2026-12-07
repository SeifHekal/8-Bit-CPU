`timescale 1ns / 1ps

module tb_pc;
    reg        clk;
    reg        pc_en;
    reg        rst;
    reg        pc_load;
    reg  [4:0] target_addr;
    wire [4:0] pc;

    program_counter_5b dut (
        .clk         (clk),
        .pc_en       (pc_en),
        .rst         (rst),
        .pc_load     (pc_load),
        .target_addr (target_addr),
        .pc          (pc)
    );

    // 10 ns clock period (100 MHz)
    initial clk = 0;
    always #5 clk = ~clk;

    // Print signal changes in Transcript
    initial begin
        $monitor("Time=%0t ns | rst=%b pc_en=%b | pc=%0d (5'b%b)",
                 $time, rst, pc_en, pc, pc);
    end

    initial begin
        rst         = 1;
        pc_en       = 0;
        pc_load     = 0;
        target_addr = 5'b0;

        @(posedge clk);
        #1;
        if (pc !== 5'd0)
            $fatal(1, "PC reset failed: pc=%0d", pc);

        rst         = 0;
        pc_load     = 1;
        target_addr = 5'd31;
        @(posedge clk);
        #1;
        if (pc !== 5'd31)
            $fatal(1, "PC target load failed: pc=%0d", pc);

        pc_load = 0;
        @(posedge clk);
        #1;
        if (pc !== 5'd31)
            $fatal(1, "PC hold failed: pc=%0d", pc);

        pc_en = 1;
        @(posedge clk);
        #1;
        if (pc !== 5'd0)
            $fatal(1, "PC did not wrap from 31 to 0: pc=%0d", pc);

        $display("PASS: PC reset, target load, hold, and wraparound");
        $finish;
    end
endmodule
