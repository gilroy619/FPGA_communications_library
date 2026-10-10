// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : spi_tick_gen.v
// Project     : FPGA Communications Library
// Example     : SPI Tick Generator
// Module      : spi_tick_gen
//
// Description:
// Parameterized tick generator producing positive (full period) and negative
// (half period) ticks for SPI clock phasing and data sampling.
//
// Note: For a clean half period generation, the tick_count should be even.
//
//==============================================================================
module spi_tick_gen #(
    parameter integer TICK_COUNT = 16  // 1 MHz from 16 MHz reference clock
) (
    input clk,
    input areset,
    output reg pos_tick,
    output reg neg_tick
);

  // Calculate number of bits needed for the counter
  localparam WIDTH = (TICK_COUNT <= 1) ? 1 : $clog2(TICK_COUNT);

  // Counter register
  reg [WIDTH-1:0] counter = {WIDTH{1'b0}};

  always @(posedge clk or posedge areset) begin
    if (areset) begin
      counter  <= {WIDTH{1'b0}};
      pos_tick <= 1'b0;
      neg_tick <= 1'b0;
    end else begin
      if (counter == TICK_COUNT - 1) begin
        counter  <= {WIDTH{1'b0}};
        pos_tick <= 1'b1;  // Strobe at full clock period
        neg_tick <= 1'b0;
      end else if (counter == (TICK_COUNT >> 1) - 1) begin
        counter  <= counter + 1'b1;
        pos_tick <= 1'b0;
        neg_tick <= 1'b1;  // Strobe at half clock period
      end else begin
        counter  <= counter + 1'b1;
        pos_tick <= 1'b0;
        neg_tick <= 1'b0;
      end
    end
  end

endmodule
