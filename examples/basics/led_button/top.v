// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : Button controlled LED
// Module      : top_module
//
// Description:
// Demonstrates reading two push buttons using the TinyFPGA BX internal
// pull-up resistors and driving the onboard LED using simple combinational
// logic.
//
//==============================================================================

module top (
    input  btn_1,
    input  btn_2,
    output external_led,
    output usb_pullup
);

  wire btn_1_in, btn_2_in;

  // Configure btn_1 as an input with the internal pull-up resistor enabled.
  SB_IO #(
      .PIN_TYPE(6'b000001),
      .PULLUP  (1'b1)
  ) pin1_io (
      .PACKAGE_PIN(btn_1),
      .D_IN_0(btn_1_in)
  );

  // Configure btn_2 as an input with the internal pull-up resistor enabled.
  SB_IO #(
      .PIN_TYPE(6'b000001),
      .PULLUP  (1'b1)
  ) pin2_io (
      .PACKAGE_PIN(btn_2),
      .D_IN_0(btn_2_in)
  );

  // LED logic
  assign external_led = ~btn_1_in & ~btn_2_in;

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup   = 0;

endmodule
