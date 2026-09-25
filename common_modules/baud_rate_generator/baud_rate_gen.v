// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : baud_rate_gen.v
// Project     : FPGA Communications Library
// Example     : Baud Rate Generator
// Module      : baud_rate_gen
//
// Description:
// Demonstrates a reusable parameterized baud rate generator that outputs a
// single-cycle pulse (tick) at the selected baud rate. By default, it
// is set to a baud rate of 9600.
//
// Note: This is based on the clk_tick_gen module.
//==============================================================================
module baud_rate_gen #(
    parameter integer SET_BAUD_RATE = 4'd1  // 4'd0 = 4800, 4'd1 = 9600, so on
) (
    input  clk,
    input  areset,
    output tick
);

  // Choose tick count for baudrate
  localparam TICK_COUNT = (SET_BAUD_RATE == 4'd0) ? 3333 :  // 4800
  (SET_BAUD_RATE == 4'd1) ? 1667 :  // 9600
  (SET_BAUD_RATE == 4'd2) ? 1111 :  // 14400
  (SET_BAUD_RATE == 4'd3) ? 834 :  // 19200
  (SET_BAUD_RATE == 4'd4) ? 556 :  // 28800
  (SET_BAUD_RATE == 4'd5) ? 417 :  // 38400
  (SET_BAUD_RATE == 4'd6) ? 278 :  // 57600
  (SET_BAUD_RATE == 4'd7) ? 139 :  // 115200
  SET_BAUD_RATE;  // Custom or half-baud tick count

  // Calculate number of bits needed for the counter
  localparam WIDTH = (TICK_COUNT <= 1) ? 1 : $clog2(TICK_COUNT);

  // Create counter
  reg [WIDTH-1:0] counter = 0;

  // Generate a pulse that is high for one cycle at max count
  assign tick = (counter == TICK_COUNT - 1) ? 1'b1 : 1'b0;

  always @(posedge clk or posedge areset) begin
    if (areset) begin
      counter <= {WIDTH{1'b0}};
    end else if (tick) begin
      counter <= {WIDTH{1'b0}};
    end else begin
      counter <= counter + 1'b1;
    end
  end
endmodule
