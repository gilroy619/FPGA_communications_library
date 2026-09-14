# Basic Examples
A collection of simple FPGA designs covering fundamental digital logic and sequential design concepts. All examples have been tested on the TinyFPGA BX development board.

## Examples
- **blinky** — Blinks the onboard LED using counter-based clock division.
- **led_button** — Uses physical push buttons to control LED outputs.
- **gate_vectors** — Demonstrates combinational logic gates and multi-bit vector operations.
- **full_adder** — Implements 1-bit and multi-bit binary adders with carry propagation.
- **up_counter_using_clk_divider** — Demonstrates a 4-bit up-counter using a divided clock.
- **up_down_counter_using_clk_tick_gen** — Demonstrates a 4-bit synchronous up/down counter using periodic clock-enable ticks.
- **moore_fsm** — Demonstrates a Moore finite state machine.
- **mealy_fsm** — Demonstrates a Mealy finite state machine.

## Hardware
Each example is a self-contained top-level design that can be built and tested on the TinyFPGA BX.

Each directory contains:
- ```top.v``` — Top-level Verilog design.
- ```pins.pcf``` — TinyFPGA BX pin assignments for the example.
- ```apio.ini``` — Apio project configuration.
- ```README.md``` — Example-specific documentation, including wiring and implementation details.

## Building and Uploading
Navigate to any example directory and run:

```bash
# Build the design
apio build

# Upload to the TinyFPGA BX
apio upload

# Run simulation, where a testbench is available
apio sim
```
