// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : Blinky
// Module      : top
//
// Description:
// Demonstrates onboard LED blinking by making use of the built-in 16 MHz clock
// signal and a register, while also demonstrating the need to disable the USB
// pull-up resistor when USB functionality is not used on the TinyFPGA-BX.
//
//==============================================================================

module top (
    input  clk,
    output onboard_led,
    output usb_pullup
);

  // Drive USB pull-up resistor to '0' to disable USB
  assign usb_pullup = 0;

  reg [26:0] counter = 0;

  always @(posedge clk) begin
    counter <= counter + 1;
  end

  // On for 4.19s, off for 4.19s
  assign onboard_led = counter[26];

endmodule
