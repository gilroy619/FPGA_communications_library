// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : Gate Vectors
// Module      : top
//
// Description:
// Demonstrates the use of vectors for FPGA inputs and outputs, indexing vector
// elements, and implementing simple AND gate logic. Internal pull-up resistors
// are enabled through the constraint file.
//
//==============================================================================
module top (
    input [1:0] button,
    output [2:0] led,
    output usb_pullup
);

  wire button1_pressed, button2_pressed;

  assign button1_pressed = ~button[1];
  assign button2_pressed = ~button[0];

  // AND gate logic
  assign led[0] = button1_pressed;
  assign led[1] = button2_pressed;
  assign led[2] = button1_pressed & button2_pressed;

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
