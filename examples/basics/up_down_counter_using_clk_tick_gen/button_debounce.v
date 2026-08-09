// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : button_debounce.v
// Project     : FPGA Communications Library
// Example     : Up Down Counter Using Clock Tick Generator
// Module      : button_debounce
//
// Description:
// Provides a reusable parameterized module that synchronizes asynchronous
// button inputs to the local clock domain and filters mechanical switch
// bounce before presenting a stable output signal.
//
//==============================================================================
module button_debounce #(
    parameter integer COUNTER_WIDTH = 16,
    parameter reg [COUNTER_WIDTH-1:0] MAX_COUNT = 16'hFFFF
) (
    input clk,
    input btn_in,
    output reg btn_out
);
  reg [COUNTER_WIDTH-1:0] counter = {COUNTER_WIDTH{1'b0}};
  reg btn_sync_0 = 1'b0;
  reg btn_sync_1 = 1'b0;

  always @(posedge clk) begin
    // Synchronize button input (2-stage flip-flop)
    btn_sync_0 <= btn_in;
    btn_sync_1 <= btn_sync_0;

    // Debounce logic: Counter clears if input matches current stable output
    if (btn_sync_1 == btn_out) begin
      counter <= {COUNTER_WIDTH{1'b0}};
    end else begin
      if (counter < MAX_COUNT) begin
        counter <= counter + 1'b1;
      end else begin
        btn_out <= btn_sync_1;
        counter <= {COUNTER_WIDTH{1'b0}};  // Reset counter after registering the stable change
      end
    end
  end
endmodule
