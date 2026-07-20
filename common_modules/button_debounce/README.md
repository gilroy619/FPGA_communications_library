# Button Debouncer
A compact, hardware-agnostic Verilog module that brings an asynchronous button or switch input safely into a local clock domain and filters out mechanical contact bounce.

Because it does not rely on an asynchronous reset, this module is perfectly suited for cleaning up all board-level inputs—including your master reset line itself.

Operation
---------
### 1. CDC Synchronization
Uses a 2-stage flip-flop synchronizer to mitigate metastability issues when sampling the external asynchronous signal.

### 2. Hysteresis Filtering 
An internal counter tracks signal stability. The counter only increments when the incoming synchronized signal differs from the current stable output (```btn_out```).

### 3. State Change
If the input changes and remains perfectly stable for the user-defined maximum count, the module updates ```btn_out`` and clears the counter. Any glitch or bounce during this window resets the counter instantly, rejecting the noise.

Parameters
----------
- ```COUNTER_WIDTH``` (Default: ```16```): The bit-width of the internal stability counter.
- ```MAX_COUNT``` (Default: ```16'hFFFF```): The value upto which the counter counts.

Calculating Counter Max Value
-----------------------------
To calculate the target maximum value for your counter based on a desired debounce time:

Max Count Value (```MAX_COUNT```) = Clock Frequency (Hz) x Desired Debounce Time (Seconds) - 1

- 16 MHz clock with ~4 ms debounce: Max count = 16,000,000 × 0.004 - 1 = 63,999 (```MAX_COUNT = 16'hF9FF```)
- 50 MHz clock with ~10 ms debounce: Max count = 50,000,000 × 0.010 - 1 = 499,999 (Requires ```COUNTER_WIDTH = 19```, ```MAX_COUNT = 19'h7A11F```)

Example Instantiation
---------------------
```verilog
// Target: ~4ms debounce on a 16 MHz clock domain
wire clean_btn;

button_debounce #(
    .COUNTER_WIDTH (16),
    .MAX_COUNT     (16'hF9FF)
) u_btn_debounce (
    .clk     (sys_clk),   // 16 MHz system clock
    .btn_in  (raw_pin),   // Asynchronous noisy input
    .btn_out (clean_btn)  // Synchronized, stable output
);
```

Notes
-----
- The module should be clocked from the primary system clock.
- The input (`btn_in`) may be asynchronous to the clock.
- The output (`btn_out`) changes only after the input has remained stable for the configured debounce interval.
- This module is intended for mechanical buttons and switches. It should not be used as a general-purpose clock-domain crossing circuit.