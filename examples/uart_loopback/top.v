// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : UART Loopback
// Module      : top
//
// Description:
// Demonstrates a bidirectional UART loopback system on the TinyFPGA BX.
// Serial data received on uart_rx_pin is buffered and immediately retransmitted
// back out on uart_tx_pin at the same baud rate (default: 9600 baud, 8N1).
// Includes:
//  - uart_rx module to deserialize incoming bytes from an external device.
//  - uart_tx module to serialize outgoing bytes.
//  - Simple FSM logic to coordinate reception and retransmission.
//
//==============================================================================
module top (
    input  clk_16mhz,
    input  uart_rx_pin,
    output uart_tx_pin,
    output usb_pullup
);

  // Signals for UART RX
  wire [7:0] rx_data;
  wire rx_busy;
  wire rx_done;
  wire rx_error;

  // Signals for UART TX
  reg [7:0] tx_data = 8'h00;
  reg tx_start = 1'b0;
  wire uart_tx_out;
  wire tx_busy;

  assign uart_tx_pin = uart_tx_out;

  // Registers
  reg r_rx_done = 1'b0;

  // States and State handlers
  localparam STATE_IDLE = 2'd0, STATE_TRANSMIT = 2'd1, STATE_CLEANUP = 2'd2;

  reg [1:0] current_state = STATE_IDLE;

  always @(posedge clk_16mhz) begin
    case (current_state)
      STATE_IDLE: begin
        r_rx_done <= rx_done;
        if (r_rx_done == 1'b1) begin
          tx_data <= rx_data;
          current_state <= STATE_TRANSMIT;
        end
      end

      STATE_TRANSMIT: begin
        if (!tx_busy) begin
          tx_start <= 1'b1;
          current_state <= STATE_CLEANUP;
        end
      end

      STATE_CLEANUP: begin
        if (!tx_busy) begin
          r_rx_done <= 1'b0;
          tx_start <= 1'b0;
          current_state <= STATE_IDLE;
        end
      end

      default: current_state <= STATE_IDLE;
    endcase
  end

  // Instantiate UART receiver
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

  // Instantiate UART transmitter
  uart_tx #(
      .NO_OF_STOP_BITS(1),
      .PARITY(0),
      .DATA_BITS(8),
      .BAUD_RATE(4'd1)
  ) u_uart_tx (
      .clk(clk_16mhz),
      .areset(1'b0),
      .tx_start(tx_start),
      .data_in(tx_data),
      .tx_pin(uart_tx_out),
      .tx_busy(tx_busy)
  );

  // Disable the USB pull-up resistor since USB functionality is not used
  assign usb_pullup = 0;

endmodule
