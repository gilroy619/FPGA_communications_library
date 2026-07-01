# Gate Vectors
Demonstrates the use of vector signals by implementing simple AND gate logic.

Purpose
--------
Demonstrates:
- FPGA input pins
- Vector inputs and outputs
- Vector indexing
- Internal pull-up resistors configured in the .pcf file
- Simple combinational logic
- LED output

Hardware
--------
TinyFPGA BX

Connections
-----------
| TinyFPGA BX Pin | Connected To |
|-----------------|--------------|
| A1              | Push Button 1 |
| A2              | Push Button 2 |
| A7              | External LED 1 via resistor |
| B6              | External LED 2 via resistor |
| A6              | External LED 3 via resistor |

Operation
---------
Each button press illuminates its corresponding LED.
A third LED turns on only when both buttons are pressed.

Explanation
-----------
Both inputs use the FPGA's internal pull-up resistors. For this example, the pull-ups are declared in the .pcf file, using the following line:

set_io -pullup yes button[0] A2

Because the buttons connect the input to ground when pressed, the inputs become active-low.

Therefore, the button press signals are generated as:
```
assign button1_pressed = ~button[1];
assign button2_pressed = ~button[0];
```
Each button press corresponds to an LED, and when both buttons are pressed, a third LED glows with the following logic:
```
assign led[2] = button1_pressed & button2_pressed;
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
