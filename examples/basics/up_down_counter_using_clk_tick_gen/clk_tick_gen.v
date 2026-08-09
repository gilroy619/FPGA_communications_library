// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : clk_tick_gen.v
// Project     : FPGA Communications Library
// Example     : Up Down Counter Using Clock Tick Generator
// Module      : clk_tick_gen
//
// Description:
// Demonstrates a reusable parameterized clock tick generator that outputs a
// single-cycle pulse (strobe) at a specified rate to act as a clock enable.
// By default, it generates a tick every second from the TinyFPGA BX 16 MHz
// onboard oscillator.
//
// Note: This is the preferred industry-standard approach for pacing internal
// synchronous FPGA logic without creating new clock domains. For driving
// external physical board pins that require a true continuous clock, use
// the 'clk_divider' module.
//==============================================================================
module clk_tick_gen #(
    parameter integer TICK_COUNT = 16_000_000  // 1-second period for 16 MHz clock
) (
    input  clk,
    input  areset,
    output tick
);

  // Calculate number of bits needed for the counter.
  localparam WIDTH = (CLOCK_COUNT == 1) ? 1 : $clog2(CLOCK_COUNT);

  // Create counter.
  reg [WIDTH-1:0] counter = 0;

  // Generate a pulse that is high for one cycle at max count.
  assign tick = (counter == CLOCK_COUNT - 1) ? 1'b1 : 1'b0;

  always @(posedge clk or posedge areset) begin
    if (areset) counter <= 0;
    else if (tick) counter <= 0;
    else counter <= counter + 1'b1;
  end
endmodule
