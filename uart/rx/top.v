// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : UART Receiver
// Module      : top
//
// Description:
// Demonstrates receiving serial data using the uart_rx module. An external
// transmitter (such as an ESP32 or USB-to-UART adapter) sends bytes to the
// FPGA at 9600 baud.
//
// Based on the byte received:
//  - Sending '1' / 0x01 turns on LED 1 (pin B7)
//  - Sending '2' / 0x02 turns on LED 2 (pin A7)
//  - Sending '3' / 0x03 turns on LED 3 (pin B6)
//  - Sending '4' / 0x04 turns on LED 4 (pin A6)
//  - Sending '0' / 0x00 turns off all LEDs
//  - Any other byte displays its lower 4 bits in binary across the 4 LEDs
//
//==============================================================================
module top (
    input clk_16mhz,
    input uart_rx_pin,
    output reg [3:0] leds = 4'b0000,
    output usb_pullup
);

  // Signals for UART RX module
  wire [7:0] rx_data;
  wire rx_busy;
  wire rx_done;
  wire rx_error;

  // LED control logic triggered on received byte
  always @(posedge clk_16mhz) begin
    if (rx_done) begin
      case (rx_data)
        "1", 8'h01: leds <= 4'b0001;  // Glow LED 1
        "2", 8'h02: leds <= 4'b0010;  // Glow LED 2
        "3", 8'h03: leds <= 4'b0100;  // Glow LED 3
        "4", 8'h04: leds <= 4'b1000;  // Glow LED 4
        "0", 8'h00: leds <= 4'b0000;  // Turn off all LEDs
        default:    leds <= rx_data[3:0];  // Display lower nibble
      endcase
    end
  end

  // Instantiate the UART receiver
  uart_rx #(
      .NO_OF_STOP_BITS(1),
      .PARITY(0),
      .DATA_BITS(8),
      .BAUD_RATE(4'd1)
  ) u_uart_rx (
      .clk(clk_16mhz),
      .areset(1'b0),
      .rx_pin(uart_rx_pin),
      .rx_busy(rx_busy),
      .rx_error(rx_error),
      .data_out(rx_data),
      .rx_done(rx_done)
  );

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
