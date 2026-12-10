module btn_debounce #(
    parameter DEBOUNCE_CYCLES = 2500000, // 20 ms at 125 MHz
    parameter CNT_WIDTH       = 22
) (
    input  wire clk,
    input  wire btn_in,
    output reg  debounced,
    output reg  posedge_pulse
);
    reg                 sync_0;
    reg                 sync_1;
    reg [CNT_WIDTH-1:0] cnt;

    initial begin
        sync_0        = 1'b0;
        sync_1        = 1'b0;
        debounced     = 1'b0;
        posedge_pulse = 1'b0;
        cnt           = {CNT_WIDTH{1'b0}};
    end

    always @(posedge clk) begin
        sync_0        <= btn_in;
        sync_1        <= sync_0;
        posedge_pulse <= 1'b0;

        if (sync_1 == debounced) begin
            cnt <= {CNT_WIDTH{1'b0}};
        end else if (cnt == DEBOUNCE_CYCLES - 1) begin
            debounced     <= sync_1;
            posedge_pulse <= sync_1 & ~debounced;
            cnt           <= {CNT_WIDTH{1'b0}};
        end else begin
            cnt <= cnt + {{(CNT_WIDTH-1){1'b0}}, 1'b1};
        end
    end
endmodule
