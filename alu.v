module alu (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire [2:0] s,
    output reg  [7:0] y
);
    // Opcodes match the CPU instruction encoding; bitwise results are retained
    // for these opcodes, though the CPU does not commit them to the accumulator.
    localparam LOAD = 3'b000,
               ADD  = 3'b001,
               SUB  = 3'b010,
               MUL  = 3'b011,
               LOADM = 3'b100,
               STORE = 3'b101,
               JZ    = 3'b110,
               HALT = 3'b111;

    // Purely combinational datapath logic
    always @(*) begin
        case (s)
            LOAD:    y = a + b; // Computes 0 + imm when MUX selects 8'd0
            ADD:     y = a + b; // Computes acc_out + imm
            SUB:     y = a - b;
            MUL:     y = a * b;
            LOADM:   y = a & b;
            STORE:   y = a | b;
            JZ:      y = a ^ b;
            HALT:    y = a;     // Hold value safely
            default: y = 8'd0;  // Prevents latch inference
        endcase
    end
endmodule
