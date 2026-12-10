`timescale 1ns / 1ps

module tb_data_ram;
    reg        clk;
    reg        ram_ew;
    reg  [4:0] addr;
    reg  [7:0] data_in;
    wire [7:0] data_out;
    reg  [4:0] dbg_addr;
    wire [7:0] dbg_data_out;

    data_ram dut (
        .clk          (clk),
        .ram_ew       (ram_ew),
        .addr         (addr),
        .data_in      (data_in),
        .data_out     (data_out),
        .dbg_addr     (dbg_addr),
        .dbg_data_out (dbg_data_out)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        ram_ew   = 0;
        addr     = 5'd0;
        data_in  = 8'd0;
        dbg_addr = 5'd0;

        // 1. Synchronous writes when ram_ew = 1
        ram_ew  = 1;
        addr    = 5'd0;
        data_in = 8'd11;
        @(posedge clk);
        #1;
        if (data_out !== 8'd11)
            $fatal(1, "RAM write to addr 0 failed: got %0d", data_out);

        addr    = 5'd15;
        data_in = 8'd155;
        @(posedge clk);
        #1;
        if (data_out !== 8'd155)
            $fatal(1, "RAM write to addr 15 failed: got %0d", data_out);

        addr    = 5'd31;
        data_in = 8'd255;
        @(posedge clk);
        #1;
        if (data_out !== 8'd255)
            $fatal(1, "RAM write to addr 31 failed: got %0d", data_out);

        // 2. Write disabled when ram_ew = 0
        ram_ew  = 0;
        addr    = 5'd15;
        data_in = 8'd42;
        @(posedge clk);
        #1;
        if (data_out !== 8'd155)
            $fatal(1, "RAM wrote while ram_ew=0: got %0d", data_out);

        // 3. Combinational readback across addresses without a clock edge
        addr = 5'd0;
        #1;
        if (data_out !== 8'd11)
            $fatal(1, "RAM combinational read addr 0 failed: got %0d", data_out);

        addr = 5'd31;
        #1;
        if (data_out !== 8'd255)
            $fatal(1, "RAM combinational read addr 31 failed: got %0d", data_out);

        // Independent debug read while addr remains 31
        dbg_addr = 5'd15;
        #1;
        if (dbg_data_out !== 8'd155)
            $fatal(1, "RAM debug read addr 15 failed: got %0d", dbg_data_out);

        // 4. Overwrite an existing address
        ram_ew  = 1;
        addr    = 5'd0;
        data_in = 8'd99;
        @(posedge clk);
        #1;
        if (data_out !== 8'd99)
            $fatal(1, "RAM overwrite addr 0 failed: got %0d", data_out);

        $display("PASS: Data RAM synchronous write, write-protect, combinational read, and overwrite verified");
        $finish;
    end
endmodule
