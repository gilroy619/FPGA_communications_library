// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : clk_divider.v
// Project     : FPGA Communications Library
// Example     : Parameterized Clock Divider
// Module      : clk_divider
//
// Description:
// Demonstrates a reusable parameterized clock divider that can be instantiated
// by other modules with custom counter values. By default, it generates a
// 1 Hz output clock from the TinyFPGA BX 16 MHz onboard oscillator.
//
// Note: Use this module when a physical, toggling clock signal is required
// (e.g., driving external I/O pins like SPI/I2C clocks). For pacing internal
// FPGA logic synchronously, use 'clk_tick_gen' to avoid clock skew.
//
//==============================================================================
module clk_divider #(
    parameter integer CLOCK_WIDTH = 23,  // Default width for counter register
    parameter [CLOCK_WIDTH-1:0] CLOCK_COUNT = 8_000_000 - 1  //Default clock count, 1 second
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
