`timescale 1ns/1ps

module TheTestbench;
    reg clk = 0;
    reg rst = 1;

    always #5 clk = ~clk; // 100 MHz clock (10 ns period)

    RISCVCORE dut (
        .clk(clk),
        .rst(rst)
    );

    integer i;
    reg [31:0] result;

    initial begin
        // Updated path: imemconnect is now directly inside RISCVCORE (no if0 wrapper)
        $readmemh("program.hex", dut.imemconnect.mem);

        $dumpfile("tb_pipelined_core.vcd");
        $dumpvars(0, TheTestbench);

        // Hold reset for 2 clock cycles
        repeat(2) @(posedge clk);
        rst = 0;

        // Run for 30 clock cycles (more than enough for the 9-instruction NOP test)
        repeat(60) @(posedge clk);
        #1;

        // Check if memory address 0 holds 15
        result = {dut.dmem0.mem[3], dut.dmem0.mem[2],
                  dut.dmem0.mem[1], dut.dmem0.mem[0]};

        if (result === 32'd15)
            $display("PASS: sum(1..5) = %0d stored at mem[0]", result);
        else
            $display("FAIL: mem[0] = %0d (expected 15)", result);

        // Print first 8 registers
        $display("--- Register File Snapshot ---");
        for (i = 0; i < 8; i = i + 1)
            $display("  x%0d = %0d", i, dut.rf.regs[i]);

        $finish;
    end
endmodule