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

    // Instantiate the Device Under Test (DUT)
    cpu_8b dut (
        .clk       (clk),
        .rst       (rst),
        .acc_out   (acc_out),
        .pc_out    (pc_out),
        .state_out (state_out)
    );

    // 10 ns clock period (rising edges at 5, 15, 25, ... ns)
    initial clk = 0;
    always #5 clk = ~clk;

    // Task to parse an assembly file and load machine code into dut.u_rom.rom
    task load_assembly_file;
        input [8*128-1:0] filename;
        integer        fd;
        integer        status;
        integer        addr;
        integer        source_line;
        reg [8*16-1:0] mnemonic;
        reg [8*16-1:0] extra;
        integer        operand;
        reg [8*128-1:0] line;
        begin
            fd = $fopen(filename, "r");
            if (fd == 0) begin
                $fatal(1, "Could not open assembly file %0s", filename);
            end

            addr = 0;
            source_line = 0;
            while (!$feof(fd)) begin
                status = $fgets(line, fd);
                if (status != 0) begin
                    source_line = source_line + 1;
                    status = $sscanf(line, "%s", mnemonic);
                    if (status == 1 && mnemonic != "//") begin
                        if (addr >= 32)
                            $fatal(1, "Program exceeds 32 instructions at source line %0d", source_line);

                        if (mnemonic == "HALT") begin
                            status = $sscanf(line, "%s %s", mnemonic, extra);
                            if (status == 2 && extra != "//")
                                $fatal(1, "HALT does not take an operand at source line %0d", source_line);
                            dut.u_rom.rom[addr] = {3'b111, 5'd0};
                            $display("ROM[%0d] <= HALT", addr);
                            addr = addr + 1;
                        end else begin
                            status = $sscanf(line, "%s %d", mnemonic, operand);
                            if (status != 2)
                                $fatal(1, "Expected an integer operand for '%0s' at source line %0d", mnemonic, source_line);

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
        program_file = "program.asm";
        timeout_ns = 10000;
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

        #11;      // Hold reset across the first rising clock edge (5 ns)
        rst = 0;  // Release reset to start executing program.asm

        fork
            begin
                wait (state_out == 2'b10);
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
