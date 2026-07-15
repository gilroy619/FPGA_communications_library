# Moore Finite State Machine
Demonstrates a 4-bit up counter that counts from 0 to 15 implemented as a Moore FSM and using a parameterized legacy clock divider module. The module is verified using a simple Verilog testbench and GTKWave simulation.

**Note:** 
This example demonstrates a simple clock-divider approach that generates a new clock. While suitable for learning, generating derived clocks in FPGA fabric is generally discouraged for larger designs. 

A later example demonstrates the preferred clock-enable (tick) technique.

Purpose
--------
Demonstrates:
- Implementation of a 4-bit up counter (0 to 15) as a Moore Finite State Machine
- The use of parameters to create states
- The use of case for state transition logic 
- Separating transition logic and output logic
- Using a parameterized legacy clock divider as an external module
- Writing a testbench for simulation

Hardware
--------
TinyFPGA BX

Connections
-----------
| TinyFPGA BX Pin | Connected To |
|-----------------|--------------|
| A1              | Push Button 1 (start count) |
| A2              | Push Button 2 (areset) |
| B7              | External LED 1 via resistor |
| A7              | External LED 2 via resistor |
| B6              | External LED 3 via resistor |
| A6              | External LED 4 via resistor |
| B3              | On-board LED (MSB) |

Operation
---------
After an asynchronous reset, if the start count button is pressed, the device counts from 0 to 15. The button needs to be pressed again to restart the count. 

Explanation
-----------
The design is divided into three logical components:

1. Clock Divider
The 16 MHz onboard clock is divided to produce a slower clock signal. This allows the counter to increment slowly enough that the LED outputs can be observed by eye.

2. State Transition Logic
The first ```always``` block is purely combinational and determines the next state based on the current state and the input conditions.
```
always @(*) begin
    ...
end
```
3. State Register and Outputs
The second ```always``` block updates the current state on each clock edge and drives the outputs associated with each state.
Since this is a Moore FSM, the outputs depend only on the current state and not directly on the inputs.


The three states used are:

State	Function
STATE_IDLE	Wait for the Start button
STATE_COUNTING	Increment the counter from 0 to 15
STATE_DONE	Turn on the Done LED before returning to Idle
|       State      | Function |
|------------------|------------------|
| ```STATE_IDLE``` | Wait for the Start button |
| ```STATE_COUNTING``` | Increment the counter from 0 to 15 |
| ```STATE_DONE```| Turn on the Done LED before returning to Idle |

The clock divider is implemented as a separate parameterized module, demonstrating modular FPGA design and code reuse.

Designer Note
-------------
This example intentionally uses a generated clock from the legacy clock divider.

Because the FSM samples the Start button only on the rising edge of the 1 Hz clock, a short button press may occur entirely between two clock edges and therefore be missed.

For this demonstration, the behaviour is acceptable because the button is expected to be held for at least one clock period.

In practical FPGA designs, it is generally preferable to keep all sequential logic running from the primary system clock and use a clock-enable (tick) signal instead of generating additional clocks. A later example in this repository demonstrates this recommended approach.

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

Simulation
------
```
apio sim
```