# Clock Tick Generator
Demonstrates a reusable parameterized clock tick generator module that can be instantiated with different count thresholds.

**Note:** 
This is the preferred industry-standard approach for pacing internal synchronous FPGA logic without creating new clock domains. For driving external physical board pins that require a true continuous clock, please refer to the '[clk_divider](/common_modules/clk_divider/)' module.

Operation
---------
The ```clk_tick_gen``` module monitors the primary system clock and produces a single-cycle-wide strobe pulse (```tick```) exactly once every ```TICK_COUNT``` cycles. 

Unlike a clock divider, the output signal does not drive the clock pin of down-stream registers. Instead, downstream registers continue running on the fast primary system clock, using this ```tick``` signal as a qualifying "Clock Enable" conditional flag.

```text
clk      │ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐
         └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘
         ◄────────────── TICK_COUNT ─────────────►
counter  │ 0 │ 1 │ 2 │...│N-2│N-1│ 0 │ 1 │ 2 │ 3 │
         ───────────────────────────────────────
tick     │                   ┌───┐
 (Strobe)└───────────────────┘   └────────────── 
         ◄─ High for exactly 1 master clock cycle ─►
```

Parameters
----------
- ```TICK_COUNT``` (Default: ```16_000_000```): The module counts up to this terminal value, generates the single-cycle tick, and resets back to zero.

Calculating Tick Count
-----------------------
$$TICK\_COUNT = F_{in} \times \text{Desired Period (Seconds)}$$

Alternatively, if calculating based on a targeted output pulse frequency:

$$TICK\_COUNT = \frac{F_{in}}{F_{out}}$$

### Example:
For a 1 second count on the Tiny FPGA BX
$$TICK\_COUNT = 16,000,000 \times 1$$
              = 16,000,000

Example Instantiation
---------------------
```verilog
wire tick_1s;

// Instantiating the clock divider to generate a tick every second.
clk_tick_gen #(
    .TICK_COUNT(16_000_000)
) u_tick_gen_1s (
    .clk(clk_16mhz),
    .areset(sig_areset),
    .tick(tick_1s)
);

// Correct synchronous usage downstream:
always @(posedge clk_16mhz or posedge sig_areset) begin
    if (sig_areset) begin
        led_reg <= 1'b0;
    end else if (tick_1s) begin
        led_reg <= ~led_reg; // Safely toggle LED every 1 second
    end
end
```

Notes
-----
- The module should be clocked from the primary system clock.
- Because ```tick``` is used as a synchronous clock-enable signal rather than a clock, this approach does not create a new clock domain or require additional clock constraints.
- Always gate downstream register actions inside an ```if (tick)``` branch. Never use ```always @(posedge tick)```, as this treats ```tick``` as a clock and creates an unnecessary clock domain.