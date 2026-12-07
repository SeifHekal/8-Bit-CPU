module data_ram (
    input  wire       clk,
    input  wire       ram_ew,
    input  wire [4:0] addr,
    input  wire [7:0] data_in,
    output wire [7:0] data_out
);

    reg [7:0] mem [0:31];

    always @(posedge clk) begin
        if (ram_ew)
            mem[addr] <= data_in;
    end

    assign data_out = mem[addr];
endmodule
