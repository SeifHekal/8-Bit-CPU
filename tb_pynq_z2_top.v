`timescale 1ns / 1ps

module tb_pynq_z2_top;
    reg        sysclk;
    reg  [3:0] btn;
    reg  [1:0] sw;
    wire [3:0] led;
    wire       rgb4_r;
    wire       rgb4_g;
    wire       rgb4_b;
    wire       rgb5_r;
    wire       rgb5_g;
    wire       rgb5_b;

    pynq_z2_top #(
        .INIT_FILE       ("program.mem"),
        .DEBOUNCE_CYCLES (4),
        .SLOW_DIV        (8)
    ) dut (
        .sysclk (sysclk),
        .btn    (btn),
        .sw     (sw),
        .led    (led),
        .rgb4_r (rgb4_r),
        .rgb4_g (rgb4_g),
        .rgb4_b (rgb4_b),
        .rgb5_r (rgb5_r),
        .rgb5_g (rgb5_g),
        .rgb5_b (rgb5_b)
    );

    // 8 ns clock period (125 MHz)
    initial sysclk = 0;
    always #4 sysclk = ~sysclk;

    task press_btn;
        input integer idx;
        begin
            btn[idx] = 1'b1;
            repeat (8) @(posedge sysclk);
            btn[idx] = 1'b0;
            repeat (8) @(posedge sysclk);
        end
    endtask

    task check_sw_led;
        input [1:0] sel;
        input [3:0] expected;
        begin
            sw = sel;
            repeat (3) @(posedge sysclk);
            #1;
            if (led !== expected)
                $fatal(1, "LED mismatch for sw=%b: got %b, expected %b", sel, led, expected);
        end
    endtask

    initial begin
        btn = 4'b0000;
        sw  = 2'b00;

        // 1. Reset via BTN[0] and verify RGB4 status LED
        btn[0] = 1'b1;
        repeat (8) @(posedge sysclk);
        #1;
        if (rgb4_r !== 1'b1)
            $fatal(1, "Expected rgb4_r=1 during reset, got %b", rgb4_r);
        btn[0] = 1'b0;
        repeat (8) @(posedge sysclk);
        #1;
        if (rgb4_r !== 1'b0 || rgb4_b !== 1'b1 || rgb4_g !== 1'b0)
            $fatal(1, "Unexpected RGB4 state after reset: r=%b g=%b b=%b", rgb4_r, rgb4_g, rgb4_b);

        // 2. Single-step first instruction (LOAD 1): 1 FETCH + 1 EXEC cycle
        press_btn(1);
        press_btn(1);
        check_sw_led(2'b10, 4'd1); // PC == 1
        check_sw_led(2'b00, 4'd1); // ACC == 1

        // 3. Enable auto-run (BTN[2]) and fast mode (BTN[3])
        press_btn(2);
        #1;
        if (rgb5_g !== 1'b1)
            $fatal(1, "Expected rgb5_g=1 when auto-run enabled");
        press_btn(3);

        // 4. Wait for CPU to reach S_HALT (rgb4_g == 1)
        fork
            begin
                wait (rgb4_g === 1'b1);
            end
            begin
                #10000;
                if (rgb4_g !== 1'b1)
                    $fatal(1, "PYNQ-Z2 top did not reach halt state within timeout");
            end
        join

        // 5. Verify 5! = 120 (0x78) on LEDs and S_HALT (2'b10) state
        check_sw_led(2'b00, 4'b1000); // acc_out[3:0] = 0x8
        check_sw_led(2'b01, 4'b0111); // acc_out[7:4] = 0x7
        check_sw_led(2'b11, 4'b0010); // state_out = 2'b10 (S_HALT)

        $display("PASS: PYNQ-Z2 top-level ROM boot, single-step, auto-run, and LED readout verified");
        $finish;
    end
endmodule
