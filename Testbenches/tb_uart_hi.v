`timescale 1ns/1ps

module tb_uart_hi;
    reg  clk = 0;
    reg  rst = 1;
    wire uart_txd;

    // 100 MHz system clock (10 ns period)
    always #5 clk = ~clk;

    // Instantiate your pipelined RISC-V core
    RISCVCORE dut (
        .clk      (clk),
        .rst      (rst),
        .uart_txd (uart_txd)
    );

    localparam CLKS_PER_BIT = 868; // 100_000_000 / 115_200

    // Task to decode one 8-N-1 UART byte from uart_txd
    task receive_uart_byte(output [7:0] rx_byte);
        integer bit_i;
        begin
            @(negedge uart_txd);                       // Wait for Start bit falling edge
            repeat (CLKS_PER_BIT / 2) @(posedge clk);  // Move to middle of Start bit
            for (bit_i = 0; bit_i < 8; bit_i = bit_i + 1) begin
                repeat (CLKS_PER_BIT) @(posedge clk);  // Sample center of each data bit (LSB first)
                rx_byte[bit_i] = uart_txd;
            end
            repeat (CLKS_PER_BIT) @(posedge clk);      // Move to middle of Stop bit
        end
    endtask

    reg [7:0] c0, c1, c2;

    initial begin
        // Hold reset for 5 cycles
        repeat (5) @(posedge clk);
        rst = 0;

        // Capture the 3 transmitted ASCII characters
        receive_uart_byte(c0);
        $display("[%0t ns] UART Received: '%c' (0x%02h)", $time, c0, c0);

        receive_uart_byte(c1);
        $display("[%0t ns] UART Received: '%c' (0x%02h)", $time, c1, c1);

        receive_uart_byte(c2);
        $display("[%0t ns] UART Received: '%c' (0x%02h)", $time, c2, c2);

        $display("Full Message: %c%c%c", c0, c1, c2);
        $finish;
    end

    // Safety timeout in case uart_txd never toggles
    initial begin
        #400_000; // 400 us (> 34,000 clock cycles)
        $display("TIMEOUT: UART did not transmit 3 bytes within 400 us.");
        $finish;
    end
endmodule