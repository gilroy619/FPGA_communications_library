# Parameterized Clock Divider
Demonstrates a reusable parameterized clock divider module that can be instantiated with different counter widths and terminal counts. The module is verified using a simple Verilog testbench and GTKWave simulation.

**Note:** 
This basic example uses a simple ripple/logic-based clock divider. While excellent for learning and driving external peripheral pins, routing fabric-generated clocks to internal FPGA registers can introduce clock skew and complicate timing closure in larger designs.

For internal logic pacing, please refer to the '[Clock Tick Generator](/common_modules/clk_tick_gen/)' module or '[Up Down Counter Using Clock Tick Generator](/examples/basics/up_down_counter_using_clk_tick_gen/) example', which demonstrate the industry-standard Clock Enable technique.

Operation
---------
The ```clk_divider``` module takes the 16 MHz built-in clock and generates a 1 Hz output clock signal. It essentially creates a brand new clock, useful for driving external peripheral pins.

clk          │  ┌─┐  ┌─┐  ┌─┐  ┌─┐  ┌─┐  ┌─┐  ┌─┐  ┌─┐
             └──┘ └──┘ └──┘ └──┘ └──┘ └──┘ └──┘ └──┘
             ◄─────────────── CLOCK_COUNT ─────────►
counter      │ 0 │ 1 │ 2 │ 3 │ 0 │ 1 │ 2 │ 3 │ 0 │ 1 │
             ───────────────────────────────────────
clk_out      │               ┌───────────────┐
 (Divided)   └───────────────┘               └────────             
             ◄── Half Period ►◄─ Half Period ►
             ◄───────── Full Period ─────────►

For the initial examples, this generated clock signal is used to synchronize modules. However, in modern FPGA design, this approach has been replaced by the clock enable or clock tick approach.

Parameters
----------
- ```CLOCK_WIDTH``` (Default: ```23```): The bit-width of the clock for the internal counter.
- ```CLOCK_COUNT``` (Default: ```8_000_000 - 1```): The value upto which the counter counts. Corresponds to 1 second.

Calculating Clock Count
-----------------------
The ```CLOCK_COUNT``` can be calculated using the follwing equation:

$$F_{out} = \frac{F_{in}}{2 \times (CLOCK\_COUNT + 1)}$$

Rearranging the equation to solve for ```CLOCK_COUNT```:

$$CLOCK\_COUNT = \left( \frac{F_{in}}{2 \times F_{out}} \right) - 1$$

### Example: 
For a 1 second count on the Tiny FPGA BX, 
Fout = 1 / 1 second = 1 Hz
$$CLOCK\_COUNT = \left( \frac{16,000,000}{2 \times 1} \right) - 1$$
               = 8,000,000 - 1

Example Instantiation
---------------------
```verilog
wire clk_1s;

// Instantiating the clock divider to generate a 1 Hz clock signal.
clk_divider #(
    .CLOCK_WIDTH(23),
    .CLOCK_COUNT(23'd7_999_999)  //8,000,000 - 1
) io_clk_div (
    .clk(clk_16mhz),
    .areset(sig_areset),
    .clk_out(clk_1s)
);
```

Simulation
------
```
apio sim
```

Simulation Results
------
![Simulation Waveform](images/gtkwave_output.png)

Notes
-----
- The module should be clocked from the primary system clock.
- This module is intended for learning and driving external peripheral pins.
- Avoid chaining multiple ```clk_divider``` modules back-to-back (feeding ```clk_out``` into the next module's ```clk```). This introduces dangerous clock glitches and significant cumulative clock skew.