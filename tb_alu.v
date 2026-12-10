`timescale 1ns / 1ps

module tb_alu;
    reg  [7:0] a;
    reg  [7:0] b;
    reg  [2:0] s;
    wire [7:0] y;

    alu dut (
        .a (a),
        .b (b),
        .s (s),
        .y (y)
    );

    task check_alu;
        input [2:0] op;
        input [7:0] in_a;
        input [7:0] in_b;
        input [7:0] expected;
        begin
            s = op;
            a = in_a;
            b = in_b;
            #1;
            if (y !== expected)
                $fatal(1, "ALU mismatch op=%b a=%0d b=%0d: got %0d, expected %0d",
                       op, in_a, in_b, y, expected);
        end
    endtask

    initial begin
        // LOAD (0 + imm)
        check_alu(3'b000, 8'd0,   8'd31,  8'd31);
        // ADD (normal and 8-bit wrap)
        check_alu(3'b001, 8'd200, 8'd55,  8'd255);
        check_alu(3'b001, 8'd255, 8'd1,   8'd0);
        // SUB (normal and 8-bit underflow wrap)
        check_alu(3'b010, 8'd10,  8'd3,   8'd7);
        check_alu(3'b010, 8'd0,   8'd1,   8'd255);
        // MUL (normal and 8-bit truncation)
        check_alu(3'b011, 8'd12,  8'd10,  8'd120);
        check_alu(3'b011, 8'd20,  8'd20,  8'd144);
        // Bitwise ops retained on LOADM/STORE/JZ opcodes
        check_alu(3'b100, 8'hF0,  8'h3C,  8'h30);
        check_alu(3'b101, 8'hF0,  8'h0F,  8'hFF);
        check_alu(3'b110, 8'hAA,  8'hFF,  8'h55);
        // HALT (holds a)
        check_alu(3'b111, 8'd123, 8'd45,  8'd123);

        $display("PASS: ALU operations and 8-bit wraparound verified");
        $finish;
    end
endmodule
