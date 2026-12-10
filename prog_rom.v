module prog_rom #(
    parameter INIT_FILE = ""
) (
    input  wire [4:0] address,
    output wire [7:0] instruction
);
    reg [7:0] rom [0:31];
    integer i;

    initial begin
        // Pre-fill all 32 slots with HALT for safe termination.
        for (i = 0; i < 32; i = i + 1)
            rom[i] = 8'b111_00000;
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, rom);
    end

    assign instruction = rom[address];
endmodule
