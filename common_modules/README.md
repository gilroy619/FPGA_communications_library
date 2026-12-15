# Common Modules
Reusable, parameterized modules intended to be integrated into larger FPGA designs.

## Modules
- **clk_divider** — Divides an input clock to generate a continuous output clock.
- **two_stage_sync** — Synchronizes an asynchronous input to a clock domain.
- **button_debounce** — Debounces mechanical button inputs.
- **clk_tick_gen** — Generates periodic single-cycle clock-enable pulses.
- **memory** — Parameterized synchronous RAM.
- **fifo** — Parameterized synchronous FIFO queue.
- **edge_detector** — Detects rising, falling, and any transitions on a synchronous signal.
- **baud_rate_gen** — Outputs a single cycle pulse at the selected baud rate.
- **spi_tick_gen** — Outputs single-cycle positive and negative ticks (strobes).
- **serial_phase_tick_gen** - Timing module that generates four evenly spaced phase strobes across a configurable period.

## Pin Constraints
The ```pins.pcf``` files are included with some of these modules. They are minimal and usually only contain the TinyFPGA BX 16 MHz clock pin.

These files are included to satisfy Apio's project requirements for simulation. The common modules themselves are reusable submodules and are not complete FPGA designs, so their other signals do not correspond to fixed physical pins.

When integrating a common module into a larger project, define the required physical pin constraints in the top-level project's ```pins.pcf``` file.
