// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : clock_divider_legacy.v
// Project     : FPGA Communications Library
// Example     : Parameterized Legacy Clock Divider
// Module      : clock_divider_legacy
//
// Description:
// Demonstrates a reusable parameterized clock divider that can be instantiated
// by other modules with custom counter values. By default, it generates a
// 1 Hz output clock from the TinyFPGA BX 16 MHz onboard oscillator.
//
// Note: This example demonstrates a simple clock-divider approach that
// generates a new clock. While suitable for learning, generating derived
// clocks in FPGA fabric is generally discouraged for larger designs. A later
// example demonstrates the preferred clock-enable (tick) technique.
//
//==============================================================================
module clock_divider_legacy #(
    parameter integer CLOCK_WIDTH = 25,  // Default width for counter register
    parameter reg [CLOCK_WIDTH-1:0] CLOCK_COUNT = 32_000_000 - 1  //Default clock count, 1 Hz
) (
    input clk,
    input areset,
    output reg clk_out
);
  reg [CLOCK_WIDTH-1:0] counter;

  always @(posedge clk or posedge areset) begin
    if (areset) begin
      counter <= {CLOCK_WIDTH{1'b0}};
      clk_out <= 1'b0;
    end else begin
      if (counter == CLOCK_COUNT) begin
        clk_out <= ~clk_out;
        counter <= {CLOCK_WIDTH{1'b0}};
      end else begin
        counter <= counter + 1'b1;
      end
    end
  end
endmodule
