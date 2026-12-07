`timescale 1ns / 1ps

module tb_accumulator_8b;
    reg        clk;
    reg        acc_en;
    reg        rst;
    reg  [7:0] acc_in;
    wire [7:0] acc_out;

    // Instantiate your accumulator_8b module
    accumulator_8b dut (
        .clk     (clk),
        .acc_en  (acc_en),
        .rst     (rst),
        .acc_in  (acc_in),
        .acc_out (acc_out)
    );

    // 10 ns clock period (100 MHz)
    initial clk = 0;
    always #5 clk = ~clk;

    // Print signal changes in Transcript
    initial begin
        $monitor("Time=%0t ns | rst=%b acc_en=%b acc_in=%0d | acc_out=%0d",
                 $time, rst, acc_en, acc_in, acc_out);
    end

    // Stimulus
    initial begin
        // 1. Reset test
        rst    = 1;
        acc_en = 0;
        acc_in = 8'd55;
        #12; // Wait past first posedge clk at 5 ns
        if (acc_out !== 8'd0)
            $fatal(1, "Accumulator reset failed: acc_out=%0d", acc_out);

        // 2. Load values while acc_en = 1
        rst    = 0;
        acc_en = 1;
        acc_in = 8'd10;
        #10; // Captures 10 at 15 ns
        if (acc_out !== 8'd10)
            $fatal(1, "Accumulator load failed: acc_out=%0d", acc_out);

        acc_in = 8'd25;
        #10; // Captures 25 at 25 ns
        if (acc_out !== 8'd25)
            $fatal(1, "Accumulator second load failed: acc_out=%0d", acc_out);

        // 3. Hold test: acc_en = 0 while acc_in changes
        acc_en = 0;
        acc_in = 8'd99;
        #20; // acc_out must stay 25
        if (acc_out !== 8'd25)
            $fatal(1, "Accumulator hold failed: acc_out=%0d", acc_out);

        // 4. Synchronous reset override while acc_en = 1
        rst    = 1;
        acc_en = 1;
        #10; // Clears back to 0 at 55 ns
        if (acc_out !== 8'd0)
            $fatal(1, "Reset did not override enable: acc_out=%0d", acc_out);

        $display("PASS: accumulator reset, load, hold, and reset priority");
        $finish;
    end
endmodule
