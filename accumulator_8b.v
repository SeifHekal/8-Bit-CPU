module accumulator_8b (
    input  wire       clk,
    input  wire       acc_en,
    input  wire       rst,
    input  wire [7:0] acc_in,
    output reg  [7:0] acc_out
);
    always @(posedge clk) begin
        if (rst)
            acc_out <= 8'b0;
        else if (acc_en)
            acc_out <= acc_in;
    end
endmodule
