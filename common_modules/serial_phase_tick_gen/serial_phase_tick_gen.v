// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : serial_phase_tick_gen.v
// Project     : FPGA Communications Library
// Example     : Serial Phase Tick Generator
// Module      : serial_phase_tick_gen
//
// Description:
// Generates four one-cycle timing strobes distributed across a configurable
// period. Also provides midpoint and end-of-period strobes for controllers
// that require only two timing events per period.
//
// The strobes are synchronous to clk and can be used as clock enables.
// They are not intended to be used as clock signals.
//
// Parameters:
//   CLK_DIV : Number of clk cycles per generated period. Values below 4 are
//             clamped to 4. For evenly spaced quarter-period strobes, use a
//             value divisible by 4.
//
// Outputs:
//   tick_phase[0] : Quarter-period strobe
//   tick_phase[1] : Half-period strobe
//   tick_phase[2] : Three-quarter-period strobe
//   tick_phase[3] : End-of-period strobe
//   neg_tick      : Alias for tick_phase[1]
//   pos_tick      : Alias for tick_phase[3]
//
//==============================================================================
module serial_phase_tick_gen #(
    parameter integer CLK_DIV = 16
) (
    input clk,
    input areset,
    output reg [3:0] tick_phase,  // Four timing strobes per generated period
    output wire pos_tick,  // End-of-period strobe (convenient for SPI)
    output wire neg_tick  // Midpoint strobe (convenient for SPI)
);

  localparam integer DIV = (CLK_DIV < 4) ? 4 : CLK_DIV;
  localparam integer WIDTH = $clog2(DIV);

  // Quarter-period strobe compare thresholds
  localparam [WIDTH-1:0] P0 = (DIV >> 2) - 1;  // 1/4 point
  localparam [WIDTH-1:0] P1 = (DIV >> 1) - 1;  // 2/4 point (half)
  localparam [WIDTH-1:0] P2 = ((3 * DIV) >> 2) - 1;  // 3/4 point
  localparam [WIDTH-1:0] P3 = DIV - 1;  // 4/4 point (full)

  // Counter register
  reg [WIDTH-1:0] counter = {WIDTH{1'b0}};

  always @(posedge clk or posedge areset) begin
    if (areset) begin
      counter <= {WIDTH{1'b0}};
      tick_phase <= 4'b0000;
    end else begin
      tick_phase <= 4'b0000;

      if (counter == P3) begin
        counter <= {WIDTH{1'b0}};
        tick_phase[3] <= 1'b1;
      end else begin
        counter <= counter + 1'b1;
        if (counter == P0) begin
          tick_phase[0] <= 1'b1;
        end else if (counter == P1) begin
          tick_phase[1] <= 1'b1;
        end else if (counter == P2) begin
          tick_phase[2] <= 1'b1;
        end
      end
    end
  end

  // Two-phase alias wires (for SPI compatibility)
  assign pos_tick = tick_phase[3];
  assign neg_tick = tick_phase[1];

endmodule
