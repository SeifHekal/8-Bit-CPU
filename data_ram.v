module data_ram (
    input  wire       clk,
    input  wire       ram_ew,
    input  wire [4:0] addr,
    input  wire [7:0] data_in,
    output wire [7:0] data_out,
    input  wire [4:0] dbg_addr,
    output wire [7:0] dbg_data_out
);

    reg [7:0] mem [0:31];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1)
            mem[i] = 8'd0;
    end

    always @(posedge clk) begin
        if (ram_ew)
            mem[addr] <= data_in;
    end

    assign data_out     = mem[addr];
    assign dbg_data_out = mem[dbg_addr];
endmodule
