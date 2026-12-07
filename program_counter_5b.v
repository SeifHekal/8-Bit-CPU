module program_counter_5b (
    input  wire       clk,
    input  wire       pc_en,
    input  wire       rst,
    input  wire       pc_load,
    input  wire [4:0] target_addr,
    output reg  [4:0] pc
);
    always @(posedge clk) begin
        if (rst)
            pc <= 5'b0;
        else if (pc_load)
            pc <= target_addr;
        else if (pc_en)
            pc <= pc + 5'b00001;
    end
endmodule
