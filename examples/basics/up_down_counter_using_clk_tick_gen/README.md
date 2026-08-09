# Up Down Counter Using Clock Tick Generator
Implements a 4-bit counter that counts up from 0 to 15 and then back down from 15 to 0 using FSM logic and a clock tick generator. 

Purpose
--------
Demonstrates:
- FPGA input pins
- Internal pull-up resistors
- Creation and instantiation of separate modules to modularize logic
- Creation of 1 Hz (1 second) clock tick
- Using a clock tick as a clock-enable signal
- Implementing an up/down counter using an FSM
- Parameterized module instantiation
- LED outputs

Hardware
--------
TinyFPGA BX

Connections
-----------
| TinyFPGA BX Pin | Connected To |
|-----------------|--------------|
| A2              | Push Button|
| B7              | External LED 1 via resistor (LSB) |
| A7              | External LED 2 via resistor |
| B6              | External LED 3 via resistor |
| A6              | External LED 4 via resistor (MSB) |

Operation
---------
The four LEDs display the current 4-bit binary count.

When reset is released, the counter starts at 0 and counts upward to 15. It then counts downward to 0 and repeats the cycle.

The counter changes once every second, allowing the binary count to be observed on the LEDs.

Explanation
-----------
A counter FSM is instantiated twice:
- One counter counts from 0 to 15.
- The other counts from 15 to 0.

The output of the active counter is selected based on the current counting direction.

The ```clk_tick_gen``` module generates a one-cycle tick every second. The counters use this tick as their clock input.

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
