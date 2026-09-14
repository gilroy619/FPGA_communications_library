# Edge Detector
Provides a reusable digital edge detector that identifies rising, falling, and any edge transitions on a synchronous signal, producing single-clock-cycle strobe pulses.

Timing Diagram
--------------
The previous state of ```sig_in``` is stored in ```sig_d1```. The current and previous states are then compared to detect transitions.

```text
             ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐
clk        ──┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └───
                 ┌───────────────────┐
sig_in     ──────┘                   └───────────────────
                     ┌───────────────────┐
sig_d1     ──────────┘                   └───────────────
                     ┌───┐
rising_edge──────────┘   └───────────────────────────────
                                         ┌───┐
falling_edge─────────────────────────────┘   └───────────
                     ┌───┐               ┌───┐
any_edge   ──────────┘   └───────────────┘   └───────────
```

Operation
---------
- **Pipeline Sampling**: On every rising clock edge, the current state of ```sig_in``` is captured into internal register ```sig_d1```.
- **Rising Edge (`rising_edge`)**: Asserted high when ```sig_in``` is high and ```sig_d1``` is low. Produces a single-cycle pulse on a 0 -> 1 transition.
- **Falling Edge (`falling_edge`)**: Asserted high when ```sig_in``` is low and ```sig_d1``` is high. Produces a single-cycle pulse on a 1 -> 0 transition.
- **Any Edge (`any_edge`)**: Asserted high on either a rising or falling transition. Useful for rotary encoders, dual-edge counting, or handshake toggle protocols.
- **Pulse Duration**: All edge outputs are active-high strobes that remain asserted for exactly one master clock period.

Example Instantiation
---------------------
```verilog
wire rising_edge;
edge_detector u_edge_det (
    .clk         (clk),         // System clock
    .sig_in      (sig_in),      // Input signal
    .rising_edge (rising_edge), // Triggers on rising edge
    .falling_edge(),            // Triggers on falling edge
    .any_edge    ()             // Triggers on any edge
);
```

Notes
-----
- The input signal ```sig_in``` must already be synchronized to ```clk```. If sampling external asynchronous inputs (e.g., external interrupt pins), pass the signal through the '[sync_cdc](/common_modules/two_stage_sync/)' module first. For mechanical inputs such as push buttons, use '[button_debounce](/common_modules/button_debounce/)' as appropriate.
- Use edge strobes as conditional enables inside ```always @(posedge clk)``` blocks rather than using them as clocks. This avoids creating unnecessary clock domains and clock-routing issues.
- The edge outputs are combinational strobes derived from the current input and its previously sampled state.