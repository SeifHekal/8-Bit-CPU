module alu (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire [2:0] s,
    output reg  [7:0] y
);
    // Standardized UPPER_CASE opcode constants
    localparam LOAD = 3'b000,
               ADD  = 3'b001,
               SUB  = 3'b010,
               MUL  = 3'b011,
               AND  = 3'b100,
               OR   = 3'b101,
               XOR  = 3'b110,
               HALT = 3'b111;

    // Purely combinational datapath logic
    always @(*) begin
        case (s)
            LOAD:    y = a + b; // Computes 0 + imm when MUX selects 8'd0
            ADD:     y = a + b; // Computes acc_out + imm
            SUB:     y = a - b;
            MUL:     y = a * b;
            AND:     y = a & b;
            OR:      y = a | b;
            XOR:     y = a ^ b;
            HALT:    y = a;     // Hold value safely
            default: y = 8'd0;  // Prevents latch inference
        endcase
    end
endmodule
