# Mealy Finite State Machine
Demonstrates a 4-bit up counter that counts from 0 to 15 implemented as a Mealy FSM and using a button debounce module and a parameterized legacy clock divider module.

**Note:** 
This basic example uses a simple ripple/logic-based clock divider. While excellent for learning and driving external peripheral pins, routing fabric-generated clocks to internal FPGA registers can introduce clock skew and complicate timing closure in larger designs.

For internal logic pacing, please refer to the 'clk_tick_gen' example, which demonstrates the industry-standard Clock Enable technique.

Purpose
--------
Demonstrates:
- Implementation of a 4-bit up counter (0 to 15) as a Mealy Finite State Machine
- The use of parameters to create states
- The use of case for state transition logic 
- Separating transition logic and output logic
- Using a parameterized legacy clock divider as an external module
- Using a debounce module to synchronize asynchronous button inputs to the FPGA clock domain and filter switch bounce before presenting a stable button signal to the FSM.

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
The design is divided into four logical components:

### 1. Clock Divider
The 16 MHz onboard clock is divided to produce a slower clock signal. This allows the counter to increment slowly enough that the LED outputs can be observed by eye.

### 2. Button Debounce Module
A two-stage synchronizer first reduces the risk of metastability when sampling the asynchronous push button. The synchronized signal is then passed through a simple counter-based debounce filter to ensure that only stable button presses are presented to the FSM.

### 3. State Transition Logic
The first ```always``` block is purely combinational and determines the next state based on the current state and the input conditions.
```
always @(*) begin
    ...
end
```
### 4. State Register and Outputs
The second ```always``` block updates the current state on each clock edge and drives the outputs associated with each state.
The state transitions are implemented using Mealy-style logic, where the next state depends on both the current state and the inputs. The outputs are registered to provide stable LED behaviour.


The three states used are:
|       State      | Function |
|------------------|------------------|
| ```STATE_IDLE``` | Wait for the Start button |
| ```STATE_COUNTING``` | Increment the counter from 0 to 15 |

The clock divider and button debouncer are implemented as a separate modules, demonstrating modular FPGA design and code reuse.

Designer Note
-------------
This example intentionally uses a generated clock from the legacy clock divider.

Because the FSM samples the Start button only on the rising edge of the 1 Hz clock, a short button press may occur entirely between two clock edges and therefore be missed.

Although the button signal is synchronized and debounced using the 16 MHz system clock, the FSM itself still operates on the generated 1 Hz clock.

As a result, a short but valid button press can still occur entirely between two 1 Hz clock edges and therefore never be observed by the FSM.

The debounce module improves signal integrity but does not eliminate the limitations introduced by generating a separate slow clock.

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