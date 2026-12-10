module finite_state_machine (
    input  wire       clk,
    input  wire       rst,
    input  wire       clk_en,
    input  wire [2:0] opcode,
    input  wire       zero_flag,
    output reg        acc_en,
    output reg        pc_en,
    output reg        pc_load,
    output reg        ram_ew,
    output reg  [1:0] current_state
);
    localparam S_FETCH = 2'b00,
               S_EXEC  = 2'b01,
               S_HALT  = 2'b10,
               STORE   = 3'b101,
               JZ      = 3'b110,
               HALT    = 3'b111;

    reg [1:0] next_state;

    always @(posedge clk) begin
        if (rst)
            current_state <= S_FETCH;
        else if (clk_en)
            current_state <= next_state;
    end

    always @(*) begin
        acc_en     = 1'b0;
        pc_en      = 1'b0;
        pc_load    = 1'b0;
        ram_ew     = 1'b0;
        next_state = S_FETCH;

        case (current_state)
            S_FETCH: begin
                if (opcode == HALT)
                    next_state = S_HALT;
                else
                    next_state = S_EXEC;
            end

            S_EXEC: begin
                if (opcode == STORE) begin
                    ram_ew = 1'b1;
                    pc_en  = 1'b1;
                end else if (opcode == JZ) begin
                    if (zero_flag)
                        pc_load = 1'b1;
                    else
                        pc_en = 1'b1;
                end else begin
                    acc_en = 1'b1;
                    pc_en  = 1'b1;
                end
            end

            S_HALT:
                next_state = S_HALT;

            default:
                next_state = S_FETCH;
        endcase
    end
endmodule
