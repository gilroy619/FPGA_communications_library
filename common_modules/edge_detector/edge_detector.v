// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : edge_detector.v
// Project     : FPGA Communications Library
// Example     : Edge Detector
// Module      : edge_detector
//
// Description:
// Provides a reusable edge detector that detects rising, falling, and any
// transitions on a synchronous digital signal, producing single-cycle pulse
// strobes.
//
// Note:
// The input signal 'sig_in' must already be synchronous to the clock domain.
// If sampling asynchronous external inputs (e.g. pushbuttons), pass the signal
// through 'sync_cdc' or 'button_debounce' before connecting to this module.
//
//==============================================================================
module edge_detector (
    input  clk,
    input  sig_in,
    output rising_edge,
    output falling_edge,
    output any_edge
);

  reg sig_d1 = 1'b0;

  // Capture the input state from the previous clock cycle
  always @(posedge clk) begin
    sig_d1 <= sig_in;
  end

  // Combinational edge detection outputs (active high for 1 clock cycle)
  assign rising_edge  = sig_in & ~sig_d1;
  assign falling_edge = ~sig_in & sig_d1;
  assign any_edge     = sig_in ^ sig_d1;

endmodule
