// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : Up counter with legacy clock divider
// Module      : top
//
// Description:
// Demonstrates a 4-bit up counter that counts from 0 to 15 using a
// clock divider module to derive a slower clock from the built-in
// 16 MHz oscillator.
//
// Note:
// This basic example uses a simple ripple/logic-based clock divider.
// While excellent for learning and driving external peripheral pins,
// routing fabric-generated clocks to internal FPGA registers can introduce
// clock skew and complicate timing closure in larger designs.
//
// For internal logic pacing, please refer to the 'clk_tick_gen' example,
// which demonstrates the industry-standard Clock Enable technique.
//==============================================================================
module top (
    input clk_16mhz,  // Built-in clock
    input btn_areset_n,  // Active-low button input for asynchronous reset
    output reg [3:0] led_count,
    output usb_pullup
);

  // Raw areset signal from the pin (0 = pressed because of pull-ups).
  wire raw_areset_n;

  // High-level logical signal for areset (1 = pressed).
  wire sig_areset;

  // Convert active-low button input to active-high logic signal.
  assign sig_areset = ~raw_areset_n;

  // 2 second (0.5 Hz) clock signal obtained from clock divider.
  wire clk_2s;

  // Configure btn_areset_n as an input with the internal pull-up resistor enabled.
  SB_IO #(
      .PIN_TYPE(6'b000001),
      .PULLUP  (1'b1)
  ) pin1_io (
      .PACKAGE_PIN(btn_areset_n),
      .D_IN_0(raw_areset_n)
  );

  // Instantiate the clock divider to generate a 0.5 Hz clock signal.
  legacy_clock_div io_clk_div (
      .clk(clk_16mhz),
      .areset(sig_areset),
      .clk_out(clk_2s)
  );

  // Reset the counter or increment it every 2 seconds.
  always @(posedge clk_2s or posedge sig_areset) begin
    if (sig_areset) begin
      led_count <= 4'd0;
    end else begin
      led_count <= led_count + 1'b1;
    end
  end

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule

module legacy_clock_div (
    input clk,
    input areset,
    output reg clk_out
);
  reg [23:0] counter;

  always @(posedge clk or posedge areset) begin
    if (areset) begin
      counter <= 24'd0;
      clk_out <= 1'b0;
    end else begin
      if (counter == 24'd15999999) begin  // 16 million - 1
        clk_out <= ~clk_out;
        counter <= 24'd0;
      end else begin
        counter <= counter + 1'b1;
      end
    end
  end

endmodule
