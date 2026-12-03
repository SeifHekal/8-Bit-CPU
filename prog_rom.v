module prog_rom (
    input  wire [3:0] address,
    output reg  [7:0] instruction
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

    always @(*) begin
        case (address)
            4'd0:    instruction = {LOAD, 5'd10}; // ACC = 10
            4'd1:    instruction = {ADD,  5'd5};  // ACC = 10 + 5 = 15
            4'd2:    instruction = {SUB,  5'd3};  // ACC = 15 - 3 = 12
            4'd3:    instruction = {MUL,  5'd2};  // ACC = 12 * 2 = 24
            4'd4:    instruction = {XOR,  5'd6};  // ACC = 24 ^ 6 = 30
            4'd5:    instruction = {HALT, 5'd0};  // Stop execution
            default: instruction = {HALT, 5'd0};  // Safe halt for addresses 6?15
        endcase
    end
endmodule
