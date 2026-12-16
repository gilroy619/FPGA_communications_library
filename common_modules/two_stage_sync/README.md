# 2-Stage Synchronizer Using Flip-Flops
A compact, Verilog module that brings an asynchronous signal safely into a local clock domain.

Operation
---------
Uses a 2-stage flip-flop synchronizer to mitigate metastability issues when sampling the external asynchronous signal.

Understanding Metastability & Mean Time Between Failures (MTBF)
---------------------------------------------------------------
### What is Metastability?
When an asynchronous button signal changes too close to the rising edge of the FPGA clock, it violates the setup or hold time of the destination flip-flop. The flip-flop enters an unstable, intermediate state (neither a clean 0 nor a clean 1) and takes an unpredictable amount of time to settle down.

### Why is One Flip-Flop Not Enough?
If we only use a single flip-flop, its output may still be oscillating or stuck in an unstable metastable state when the next logic gate reads it. This invalid voltage level will propagate into our downstream system logic, causing erratic behavior, corrupted state machines, and system crashes.

### Why Two Flip-Flops Solve the Problem
Adding a second flip-flop gives the unstable signal a full clock cycle to settle down (resolve into a stable 0 or 1). While the first flip-flop absorbs the shock of the timing violation and may go metastable, the probability that it remains metastable by the time the next clock edge arrives at the second flip-flop is exponentially lower, safely containing the risk.

Example Instantiation
---------------------
```verilog
wire sig_sync;

sync_cdc u_sync (
    .clk    (sys_clk),    // 16 MHz system clock
    .areset (areset),     // Asynchronous reset
    .sig_in (sig_async),  // Asynchronous input
    .sig_out(sig_sync)    // Synchronized output
);
```

Notes
-----
- The module should be clocked from the primary system clock.
- This module is strictly for single-bit signals or independent control flags.