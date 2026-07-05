// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : Full Adder
// Module      : top
//
// Description:
// Demonstrates a full adder combinational circuit using three push buttons
// to represent inputs A, B, and Cin (carry-in), and two LEDs to indicate
// the Sum and Carry-out outputs.
//
//==============================================================================
module top (
    input  btn_a_n,    //Active-low button input for A
    input  btn_b_n,    //Active-low button input for B
    input  btn_cin_n,  //Active-low button input for Carry-in
    output led_cout,
    output led_sum,
    output usb_pullup
);

  // Raw signals from the pins (0 = pressed because of pull-ups).
  wire raw_a_n, raw_b_n, raw_cin_n;

  // High-level logical signals (1 = pressed).
  wire sig_a, sig_b, sig_cin;

  // Configure btn_a_n as an input with the internal pull-up resistor enabled.
  SB_IO #(
      .PIN_TYPE(6'b000001),
      .PULLUP  (1'b1)
  ) pin1_io (
      .PACKAGE_PIN(btn_a_n),
      .D_IN_0(raw_a_n)
  );

  // Configure btn_b_n as an input with the internal pull-up resistor enabled.
  SB_IO #(
      .PIN_TYPE(6'b000001),
      .PULLUP  (1'b1)
  ) pin2_io (
      .PACKAGE_PIN(btn_b_n),
      .D_IN_0(raw_b_n)
  );

  // Configure btn_cin_n as an input with the internal pull-up resistor enabled.
  SB_IO #(
      .PIN_TYPE(6'b000001),
      .PULLUP  (1'b1)
  ) pin3_io (
      .PACKAGE_PIN(btn_cin_n),
      .D_IN_0(raw_cin_n)
  );

  // Convert active-low button inputs to active-high logic signals.
  assign sig_a = ~raw_a_n;
  assign sig_b = ~raw_b_n;
  assign sig_cin = ~raw_cin_n;

  // Full Adder Combinational Logic
  assign led_sum = sig_a ^ sig_b ^ sig_cin;
  assign led_cout = (sig_a & sig_b) | ((sig_a ^ sig_b) & sig_cin);

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
