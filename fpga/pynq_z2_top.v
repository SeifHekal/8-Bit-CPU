module pynq_z2_top #(
    parameter INIT_FILE       = "program.mem",
    parameter DEBOUNCE_CYCLES = 2500000,
    parameter SLOW_DIV        = 62500000
) (
    input  wire       sysclk,
    input  wire [3:0] btn,
    input  wire [1:0] sw,
    output reg  [3:0] led,
    output wire       rgb4_r,
    output wire       rgb4_g,
    output wire       rgb4_b,
    output wire       rgb5_r,
    output wire       rgb5_g,
    output wire       rgb5_b
);
    wire [3:0] btn_db;
    wire [3:0] btn_pulse;
    reg  [1:0] sw_sync0;
    reg  [1:0] sw_sync1;

    reg        run_mode;
    reg        fast_mode;
    reg [25:0] slow_cnt;
    reg        slow_tick;

    wire       cpu_rst;
    wire       cpu_clk_en;
    wire [7:0] acc_out;
    wire [4:0] pc_out;
    wire [1:0] state_out;
    wire [4:0] dbg_ram_addr;
    wire [7:0] dbg_ram_data;

    initial begin
        sw_sync0  = 2'b00;
        sw_sync1  = 2'b00;
        run_mode  = 1'b0;
        fast_mode = 1'b0;
        slow_cnt  = 26'd0;
        slow_tick = 1'b0;
    end

    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : gen_btn_db
            btn_debounce #(
                .DEBOUNCE_CYCLES (DEBOUNCE_CYCLES)
            ) u_btn_db (
                .clk           (sysclk),
                .btn_in        (btn[i]),
                .debounced     (btn_db[i]),
                .posedge_pulse (btn_pulse[i])
            );
        end
    endgenerate

    // Synchronize slide switches to sysclk domain
    always @(posedge sysclk) begin
        sw_sync0 <= sw;
        sw_sync1 <= sw_sync0;
    end

    assign cpu_rst = btn_db[0];

    // Run/pause and speed mode control
    always @(posedge sysclk) begin
        if (cpu_rst) begin
            run_mode  <= 1'b0;
            slow_cnt  <= 26'd0;
            slow_tick <= 1'b0;
        end else begin
            if (btn_pulse[2])
                run_mode <= ~run_mode;

            if (run_mode && !fast_mode) begin
                if (slow_cnt == SLOW_DIV - 1) begin
                    slow_cnt  <= 26'd0;
                    slow_tick <= 1'b1;
                end else begin
                    slow_cnt  <= slow_cnt + 26'd1;
                    slow_tick <= 1'b0;
                end
            end else begin
                slow_cnt  <= 26'd0;
                slow_tick <= 1'b0;
            end
        end

        if (btn_pulse[3])
            fast_mode <= ~fast_mode;
    end

    assign cpu_clk_en = run_mode ? (fast_mode ? 1'b1 : slow_tick) : btn_pulse[1];

    cpu_8b #(
        .INIT_FILE (INIT_FILE)
    ) u_cpu (
        .clk          (sysclk),
        .rst          (cpu_rst),
        .clk_en       (cpu_clk_en),
        .acc_out      (acc_out),
        .pc_out       (pc_out),
        .state_out    (state_out),
        .dbg_ram_addr (dbg_ram_addr),
        .dbg_ram_data (dbg_ram_data)
    );

`ifdef ENABLE_VIO
    vio_cpu_dbg u_vio (
        .clk        (sysclk),
        .probe_in0  (acc_out),
        .probe_in1  (pc_out),
        .probe_in2  (state_out),
        .probe_in3  (dbg_ram_data),
        .probe_out0 (dbg_ram_addr)
    );
`else
    assign dbg_ram_addr = 5'd0;
`endif

    // 4-bit LED readout multiplexer controlled by SW[1:0]
    always @(*) begin
        case (sw_sync1)
            2'b00:   led = acc_out[3:0];
            2'b01:   led = acc_out[7:4];
            2'b10:   led = pc_out[3:0];
            2'b11:   led = {2'b00, state_out};
            default: led = 4'b0000;
        endcase
    end

    // LD4: Red = Reset, Green = Halted (S_HALT), Blue = Running/Ready
    assign rgb4_r = cpu_rst;
    assign rgb4_g = (~cpu_rst) & (state_out == 2'b10);
    assign rgb4_b = (~cpu_rst) & (state_out != 2'b10);

    // LD5: Green = Auto-Run active, Blue = PC[4]
    assign rgb5_r = 1'b0;
    assign rgb5_g = run_mode;
    assign rgb5_b = pc_out[4];
endmodule
