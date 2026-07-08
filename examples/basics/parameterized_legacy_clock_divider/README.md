# Parameterized legacy clock divider
Demonstrates a reusable parameterized clock divider module that can be instantiated with different counter widths and terminal counts. The module is verified using a simple Verilog testbench and GTKWave simulation.

**Note:** 
This example demonstrates a simple clock-divider approach that generates a new clock. While suitable for learning, generating derived clocks in FPGA fabric is generally discouraged for larger designs. 

A later example demonstrates the preferred clock-enable (tick) technique.

Purpose
--------
Demonstrates:
- Creation of reusable modules
- Parameterized modules with default values
- Writing a testbench for simulation

Hardware
--------
Not needed, as it is a simulation.

Connections
-----------
No external connections required.

Operation
---------
The simulation shows the input clock, counter, reset signal, and divided output clock. With ```CLOCK_WIDTH = 4``` and ```CLOCK_COUNT = 7```, the counter counts from 0 to 7 before toggling ```clk_out```, producing a divided clock.

Explanation
-----------
The divider increments an internal counter on every rising edge of the input clock.

When the counter reaches ```CLOCK_COUNT```:
- the output clock toggles
- the counter resets to zero

Changing CLOCK_COUNT changes the output frequency without modifying the module itself.

The output frequency is

Fout = Fin / (2 × (CLOCK_COUNT + 1))

The factor of two exists because the output toggles once every terminal count, requiring two toggles for a complete clock period.

Simulation
------
```
apio sim
```

Simulation Results
------
![Simulation Waveform](images/gtkwave_output.png)