// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : button_debounce.v
// Project     : FPGA Communications Library
// Example     : Mealy Finite State Machine
// Module      : button_debounce
//
// Description:
// Demonstrates a reusable button debouncing module that can be instantiated
// by other modules to safely bring asynchronous button signals into the clock
// and synchronize it.
//
//==============================================================================
module button_debounce (
    input clk,
    input btn_in,
    output reg btn_out
);
  reg [15:0] count = 16'h0;
  reg btn_sync_0 = 1'b0;
  reg btn_sync_1 = 1'b0;

  always @(posedge clk) begin
    // Synchronize button input (2-stage flip-flop)
    btn_sync_0 <= btn_in;
    btn_sync_1 <= btn_sync_0;

    // Debounce logic: Counter clears if input matches current stable output
    if (btn_sync_1 == btn_out) begin
      count <= 16'h0;
    end else begin
      if (count < 16'hFFFF) begin
        count <= count + 1'b1;
      end else begin
        btn_out <= btn_sync_1;
        count   <= 16'h0;  // Reset counter after registering the stable change
      end
    end
  end
endmodule
