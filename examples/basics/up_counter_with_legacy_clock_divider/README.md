# Up Counter with Legacy Clock Divider
Implements a 0 to 15 up counter using a clock divider module. 

**Note:** 
This example demonstrates a simple clock-divider approach that generates a new clock. While suitable for learning, generating derived clocks in FPGA fabric is generally discouraged for larger designs. 

A later example demonstrates the preferred clock-enable (tick) technique.

Purpose
--------
Demonstrates:
- FPGA input pins
- Internal pull-up resistors
- Creation and instantiation of separate modules to modularize logic
- Creation of 0.5 Hz (2 seconds) clock signal
- Using a divided clock signal to implement a 4-bit binary up counter
- LED outputs

Hardware
--------
TinyFPGA BX

Connections
-----------
| TinyFPGA BX Pin | Connected To |
|-----------------|--------------|
| A2              | Push Button|
| A7              | External LED 1 via resistor (LSB) |
| B6              | External LED 2 via resistor |
| A6              | External LED 3 via resistor |
| B3              | On-board LED (MSB) |

Operation
---------
The four LEDs display the current 4-bit binary count, allowing values from 0 to 15 to be observed.

Explanation
-----------
A clock divider module is created, that takes the 16 MHz built-in clock signal and divides it down to a 0.5 Hz clock signal.

This 0.5 Hz signal is used in the top module to count up to 15 using the 4-LED vector using the following logic:
```
always @(posedge clk_2s or posedge sig_areset) begin
  if (sig_areset) begin
    led_count <= 4'd0;
  end else begin
    led_count <= led_count + 1'b1;
  end
end
```

Build
-----
```
apio build
```

Upload
------
```
apio upload
```
