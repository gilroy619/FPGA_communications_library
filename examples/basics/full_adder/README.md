# Full Adder
Implements full adder combinational circuit using buttons and LEDs.

Purpose
--------
Demonstrates:
- FPGA input pins
- Internal pull-up resistors
- Active-low to active-high signal conversion
- Recommended naming convention for raw and processed signals
- Full adder combinational logic
- LED outputs

Hardware
--------
TinyFPGA BX

Connections
-----------
| TinyFPGA BX Pin | Connected To |
|-----------------|--------------|
| A2              | Push Button 1 (A) |
| A1              | Push Button 2 (B) |
| B1              | Push Button 3 (Carry-in) |
| A7              | External LED 1 via resistor (Carry-out) |
| B6              | External LED 2 via resistor (Sum) |

Operation
---------
The LEDs indicate the Sum and Carry-out outputs according to the standard full adder truth table.

|  A  |  B  |  Cin  |  S  |  Cout  |
|-----|-----|-------|-----|--------|
|  0  |  0  |   0   |  0  |   0    |
|  0  |  0  |   1   |  1  |   0    |
|  0  |  1  |   0   |  1  |   0    |
|  0  |  1  |   1   |  0  |   1    |
|  1  |  0  |   0   |  1  |   0    |
|  1  |  0  |   1   |  0  |   1    |
|  1  |  1  |   0   |  0  |   1    |
|  1  |  1  |   1   |  1  |   1    |

Explanation
-----------
All buttons are configured using SB_IO as active-low (pull-up enabled). 

We use raw signal wires to take these values, and invert them, so that the output logic follows standard full-adder notation, as shown below:
```
assign led_sum = sig_a ^ sig_b ^ sig_cin;
assign led_cout = (sig_a & sig_b) | ((sig_a ^ sig_b) & sig_cin);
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
