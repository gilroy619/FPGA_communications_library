# Button Controlled LED
Blink an LED based on button inputs and combinational logic.

Purpose
--------
Demonstrates:
- FPGA input pins
- Internal pull-up resistors
- Simple combinational logic
- LED output

Hardware
--------
TinyFPGA BX

Connections
-----------
| TinyFPGA BX Pin | Connected To |
|-----------------|--------------|
| A2              | Push Button 1 |
| A1              | Push Button 2 |
| A7              | External LED via resistor |

Operation
---------
The external LED turns on only when both buttons are pressed.

Explanation
-----------
Both inputs use the FPGA's internal pull-up resistors.

Because the buttons connect the input to ground when pressed, the inputs become active-low.

Therefore, the logic is:

external_led = ~btn_1 & ~btn_2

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
