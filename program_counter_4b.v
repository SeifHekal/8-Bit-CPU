module program_counter_4b(
input wire clk,
input wire pc_en,
input wire rst,
output reg [3:0]pc);
always@(posedge clk) begin
if(rst) pc <= 4'b0;
else if(pc_en)
	pc <= pc + 4'b0001;
else
	pc <= pc;
end
endmodule
	
