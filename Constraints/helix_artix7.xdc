## Helix Artix-7 (XC7A35TFTG256-1) Constraints
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

## 100 MHz System Clock (Pin P10)
set_property -dict { PACKAGE_PIN P10 IOSTANDARD LVCMOS33 } [get_ports { clk100 }];
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports { clk100 }];

## 50 MHz Divided Clock (propagates through u_clk_bufg)
create_generated_clock -name clk_50mhz -source [get_pins clk_div_reg/C] -divide_by 2 [get_pins clk_div_reg/Q];

## Slide Switch 0 as Reset (Pin F4: UP = Reset, DOWN = Run)
set_property -dict { PACKAGE_PIN F4 IOSTANDARD LVCMOS33 } [get_ports { rst }];

## USB-UART TXD to Laptop (Pin T12)
set_property -dict { PACKAGE_PIN T12 IOSTANDARD LVCMOS33 } [get_ports { uart_txd }];

## Asynchronous I/O (human slide switch and 115200-baud UART TX)
set_false_path -from [get_ports { rst }]
set_false_path -to [get_ports { uart_txd }]
