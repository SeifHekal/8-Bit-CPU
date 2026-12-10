`timescale 1ns / 1ps

module tb_cpu_8b;
    // Top-level CPU ports (the only signals shown in ModelSim Objects/Wave)
    reg        clk;
    reg        rst;
    wire [7:0] acc_out;
    wire [4:0] pc_out;
    wire [1:0] state_out;
    reg [8*128-1:0] program_file;
    integer timeout_ns;
    reg        has_expect_acc;
    reg  [7:0] expect_acc;
    reg [31:0] has_expect_ram;
    reg  [7:0] expect_ram [0:31];
    integer    expect_int;
    integer    idx;

    // Instantiate the Device Under Test (DUT)
    cpu_8b dut (
        .clk          (clk),
        .rst          (rst),
        .clk_en       (1'b1),
        .acc_out      (acc_out),
        .pc_out       (pc_out),
        .state_out    (state_out),
        .dbg_ram_addr (5'd0),
        .dbg_ram_data ()
    );

    // 10 ns clock period (rising edges at 5, 15, 25, ... ns)
    initial clk = 0;
    always #5 clk = ~clk;

    // Strip // comments from a line regardless of surrounding whitespace
    task strip_comment;
        inout [8*128-1:0] line_buf;
        integer k;
        integer j;
        reg     found;
        begin
            found = 1'b0;
            for (k = 127; k >= 1; k = k - 1) begin
                if (!found &&
                    line_buf[k*8 +: 8] == "/" &&
                    line_buf[(k-1)*8 +: 8] == "/") begin
                    for (j = k; j >= 0; j = j - 1)
                        line_buf[j*8 +: 8] = 8'h20;
                    found = 1'b1;
                end
            end
        end
    endtask

    // Parse optional // @EXPECT directives before comments are stripped
    task parse_expect_directive;
        input [8*128-1:0] raw_line;
        input integer     source_line;
        integer           status;
        integer           exp_toks;
        integer           val1;
        integer           val2;
        reg [8*16-1:0]    tok1;
        reg [8*16-1:0]    tok2;
        reg [8*16-1:0]    tok3;
        reg [8*16-1:0]    tok4;
        reg [8*16-1:0]    tok5;
        reg [8*16-1:0]    exp_target;
        reg [8*16-1:0]    exp_arg1;
        reg [8*16-1:0]    exp_arg2;
        reg [8*16-1:0]    trailing;
        reg               is_expect;
        begin
            is_expect = 1'b0;
            exp_toks  = 0;
            status = $sscanf(raw_line, "%s %s %s %s %s", tok1, tok2, tok3, tok4, tok5);
            if (status >= 2 && tok1 == "//" && tok2 == "@EXPECT") begin
                is_expect  = 1'b1;
                exp_target = tok3;
                exp_arg1   = tok4;
                exp_arg2   = tok5;
                exp_toks   = status - 2;
            end else if (status >= 1 && tok1 == "//@EXPECT") begin
                is_expect  = 1'b1;
                exp_target = tok2;
                exp_arg1   = tok3;
                exp_arg2   = tok4;
                exp_toks   = status - 1;
            end

            if (is_expect) begin
                if (exp_target == "acc") begin
                    if (exp_toks != 2 || $sscanf(exp_arg1, "%d%s", val1, trailing) != 1)
                        $fatal(1, "Malformed @EXPECT acc directive at source line %0d", source_line);
                    if (val1 < 0 || val1 > 255)
                        $fatal(1, "@EXPECT acc value %0d outside 0..255 at source line %0d", val1, source_line);
                    has_expect_acc = 1'b1;
                    expect_acc     = val1[7:0];
                end else if (exp_target == "ram") begin
                    if (exp_toks != 3 ||
                        $sscanf(exp_arg1, "%d%s", val1, trailing) != 1 ||
                        $sscanf(exp_arg2, "%d%s", val2, trailing) != 1)
                        $fatal(1, "Malformed @EXPECT ram directive at source line %0d", source_line);
                    if (val1 < 0 || val1 > 31 || val2 < 0 || val2 > 255)
                        $fatal(1, "@EXPECT ram(%0d)=%0d outside valid range at source line %0d",
                               val1, val2, source_line);
                    has_expect_ram[val1] = 1'b1;
                    expect_ram[val1]     = val2[7:0];
                end else begin
                    $fatal(1, "Unknown @EXPECT target '%0s' at source line %0d", exp_target, source_line);
                end
            end
        end
    endtask

    // Two-pass task to parse an assembly file (with labels and @EXPECT) and load dut.u_rom.rom
    task load_assembly_file;
        input [8*128-1:0] filename;
        integer        fd;
        integer        status;
        integer        addr;
        integer        source_line;
        integer        label_count;
        integer        j;
        integer        tok_count;
        reg            label_found;
        reg [8*16-1:0] label_names [0:31];
        integer        label_addrs [0:31];
        reg [8*16-1:0] lbl;
        reg [8*16-1:0] tok1;
        reg [8*16-1:0] tok2;
        reg [8*16-1:0] tok3;
        reg [8*16-1:0] tok4;
        reg [8*16-1:0] mnemonic;
        reg [8*16-1:0] op_tok;
        reg [8*16-1:0] extra;
        reg [8*16-1:0] trailing;
        integer        operand;
        reg [8*128-1:0] line;
        begin
            // Pre-fill ROM with HALT before loading
            for (j = 0; j < 32; j = j + 1)
                dut.u_rom.rom[j] = {3'b111, 5'd0};

            // Pass 1: parse @EXPECT directives and collect symbolic labels
            fd = $fopen(filename, "r");
            if (fd == 0)
                $fatal(1, "Could not open assembly file %0s", filename);

            addr        = 0;
            source_line = 0;
            label_count = 0;
            while (!$feof(fd)) begin
                line   = {128{8'h00}};
                status = $fgets(line, fd);
                if (status != 0) begin
                    source_line = source_line + 1;
                    parse_expect_directive(line, source_line);
                    strip_comment(line);
                    status = $sscanf(line, "%s %s", tok1, tok2);
                    if (status >= 1) begin
                        if (tok1[7:0] == ":") begin
                            lbl = tok1 >> 8;
                            if (lbl == 0)
                                $fatal(1, "Empty label at source line %0d", source_line);
                            for (j = 0; j < label_count; j = j + 1) begin
                                if (label_names[j] == lbl)
                                    $fatal(1, "Duplicate label '%0s' at source line %0d", lbl, source_line);
                            end
                            if (label_count >= 32)
                                $fatal(1, "Too many labels at source line %0d", source_line);
                            label_names[label_count] = lbl;
                            label_addrs[label_count] = addr;
                            label_count = label_count + 1;
                            if (status == 2)
                                addr = addr + 1;
                        end else begin
                            addr = addr + 1;
                        end
                    end
                end
            end
            $fclose(fd);

            // Pass 2: assemble instructions into ROM
            fd = $fopen(filename, "r");
            if (fd == 0)
                $fatal(1, "Could not open assembly file %0s", filename);

            addr        = 0;
            source_line = 0;
            while (!$feof(fd)) begin
                line   = {128{8'h00}};
                status = $fgets(line, fd);
                if (status != 0) begin
                    source_line = source_line + 1;
                    strip_comment(line);
                    status = $sscanf(line, "%s %s %s %s", tok1, tok2, tok3, tok4);
                    if (status >= 1) begin
                        if (tok1[7:0] == ":") begin
                            mnemonic  = tok2;
                            op_tok    = tok3;
                            extra     = tok4;
                            tok_count = status - 1;
                        end else begin
                            mnemonic  = tok1;
                            op_tok    = tok2;
                            extra     = tok3;
                            tok_count = status;
                        end

                        if (tok_count >= 1) begin
                            if (addr >= 32)
                                $fatal(1, "Program exceeds 32 instructions at source line %0d", source_line);

                            if (mnemonic == "HALT") begin
                                if (tok_count > 1)
                                    $fatal(1, "HALT does not take an operand at source line %0d", source_line);
                                dut.u_rom.rom[addr] = {3'b111, 5'd0};
                                $display("ROM[%0d] <= HALT", addr);
                                addr = addr + 1;
                            end else begin
                                if (tok_count < 2)
                                    $fatal(1, "Expected an operand for '%0s' at source line %0d", mnemonic, source_line);
                                if (tok_count > 2)
                                    $fatal(1, "Unexpected extra token '%0s' for '%0s' at source line %0d",
                                           extra, mnemonic, source_line);

                                label_found = 1'b0;
                                if (mnemonic == "JZ") begin
                                    for (j = 0; j < label_count; j = j + 1) begin
                                        if (label_names[j] == op_tok) begin
                                            operand     = label_addrs[j];
                                            label_found = 1'b1;
                                        end
                                    end
                                end

                                if (!label_found) begin
                                    if ($sscanf(op_tok, "%d%s", operand, trailing) != 1)
                                        $fatal(1, "Expected an integer operand or label for '%0s' at source line %0d",
                                               mnemonic, source_line);
                                end

                                case (mnemonic)
                                    "LOAD", "LOADM", "STORE", "JZ": begin
                                        if (operand < 0 || operand > 31)
                                            $fatal(1, "Operand %0d for '%0s' is outside 0..31 at source line %0d",
                                                   operand, mnemonic, source_line);
                                    end
                                    "ADD", "SUB", "MUL", "ADDM", "SUBM", "MULM": begin
                                        if (operand < 0 || operand > 15)
                                            $fatal(1, "Operand %0d for '%0s' is outside 0..15 at source line %0d",
                                                   operand, mnemonic, source_line);
                                    end
                                    default:
                                        $fatal(1, "Unknown instruction '%0s' at source line %0d", mnemonic, source_line);
                                endcase

                                case (mnemonic)
                                    "LOAD":  dut.u_rom.rom[addr] = {3'b000, operand[4:0]};
                                    "ADD":   dut.u_rom.rom[addr] = {3'b001, 1'b0, operand[3:0]};
                                    "SUB":   dut.u_rom.rom[addr] = {3'b010, 1'b0, operand[3:0]};
                                    "MUL":   dut.u_rom.rom[addr] = {3'b011, 1'b0, operand[3:0]};
                                    "LOADM": dut.u_rom.rom[addr] = {3'b100, operand[4:0]};
                                    "STORE": dut.u_rom.rom[addr] = {3'b101, operand[4:0]};
                                    "JZ":    dut.u_rom.rom[addr] = {3'b110, operand[4:0]};
                                    "ADDM":  dut.u_rom.rom[addr] = {3'b001, 1'b1, operand[3:0]};
                                    "SUBM":  dut.u_rom.rom[addr] = {3'b010, 1'b1, operand[3:0]};
                                    "MULM":  dut.u_rom.rom[addr] = {3'b011, 1'b1, operand[3:0]};
                                endcase
                                $display("ROM[%0d] <= %0s %0d (8'b%b)", addr, mnemonic, operand, dut.u_rom.rom[addr]);
                                addr = addr + 1;
                            end
                        end
                    end
                end
            end
            $fclose(fd);
        end
    endtask

    // Live Transcript monitor
    initial begin
        $monitor("Time=%0t ns | state=%b | pc=%0d | acc=%0d | Z=%b | pc_load=%b ram_ew=%b mem_mode=%b",
                 $time, state_out, pc_out, acc_out, dut.zero_flag, dut.pc_load, dut.ram_ew, dut.mem_mode);
    end

    // Main simulation sequence
    initial begin
        program_file   = "program.asm";
        timeout_ns     = 10000;
        has_expect_acc = 1'b0;
        expect_acc     = 8'd0;
        has_expect_ram = 32'b0;
        for (idx = 0; idx < 32; idx = idx + 1)
            expect_ram[idx] = 8'd0;

        if ($value$plusargs("PROGRAM=%s", program_file))
            $display("Loading program file: %0s", program_file);
        else
            $display("No PROGRAM specified; using %0s", program_file);
        if ($value$plusargs("TIMEOUT=%d", timeout_ns))
            $display("Simulation timeout: %0d ns", timeout_ns);
        if (timeout_ns <= 0)
            $fatal(1, "TIMEOUT must be a positive number of nanoseconds");

        rst = 1;
        #1; // Wait 1 ns so prog_rom's t=0 initial HALT pre-fill completes first
        load_assembly_file(program_file);

        if ($value$plusargs("EXPECT_ACC=%d", expect_int)) begin
            if (expect_int < 0 || expect_int > 255)
                $fatal(1, "EXPECT_ACC value %0d is outside 0..255", expect_int);
            has_expect_acc = 1'b1;
            expect_acc     = expect_int[7:0];
        end

        #11;      // Hold reset across the first rising clock edge (5 ns)
        rst = 0;  // Release reset to start executing program

        fork
            begin
                wait (state_out == 2'b10);
                if (has_expect_acc && (acc_out !== expect_acc))
                    $fatal(1, "FAIL: acc_out=%0d, expected %0d", acc_out, expect_acc);
                for (idx = 0; idx < 32; idx = idx + 1) begin
                    if (has_expect_ram[idx] && (dut.u_ram.mem[idx] !== expect_ram[idx]))
                        $fatal(1, "FAIL: RAM[%0d]=%0d, expected %0d",
                               idx, dut.u_ram.mem[idx], expect_ram[idx]);
                end
                if (has_expect_acc || (has_expect_ram != 32'b0))
                    $display("PASS: Program halted with acc_out=%0d pc=%0d", acc_out, pc_out);
                else
                    $display("Program halted: acc_out=%0d pc=%0d", acc_out, pc_out);
                $finish;
            end
            begin
                #(timeout_ns);
                if (state_out !== 2'b10)
                    $fatal(1, "Program did not halt within %0d ns; state=%b pc=%0d",
                           timeout_ns, state_out, pc_out);
            end
        join
    end
endmodule
