// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : UART Transmitter
// Module      : top
//
// Description:
// This top module demonstrates how to use the uart_tx module. Includes:
//  - A simple memory module to store the data to be transmitted ("HELLO").
//  - A clk_tick_gen module to trigger the transmission of data every 5 seconds.
//  - The uart_tx module to handle data transmission bit by bit.
//  - A simple logic to check if UART is busy and transmit the bytes.
//
//==============================================================================
module top (
    input  clk_16mhz,
    output uart_tx_pin,
    output usb_pullup
);

  // Signals for UART_TX
  reg [7:0] tx_data = 8'h48;
  wire tx_busy;
  wire uart_tx_out;
  reg start_tx = 0;

  assign uart_tx_pin = uart_tx_out;

  // Signal to start message transmission
  wire tick_start_msg_tx;

  // ROM storing multiple characters
  reg [7:0] message[0:4];  // "H", "e", "l", "l", "o"
  initial begin
    message[0] = "H";
    message[1] = "e";
    message[2] = "l";
    message[3] = "l";
    message[4] = "o";
  end

  // ROM indexer
  reg [2:0] msg_index = 0;  // 3 bits enough for 5 characters
  reg sending = 0;

  always @(posedge clk_16mhz) begin
    if (tick_start_msg_tx && !sending) begin
      // Start new message
      sending   <= 1;
      msg_index <= 0;
    end

    // FSM for sending characters
    if (sending && !tx_busy && !start_tx) begin
      tx_data  <= message[msg_index];
      start_tx <= 1;
    end else begin
      start_tx <= 0;
    end

    if (!tx_busy && start_tx) begin
      msg_index <= msg_index + 1;
      if (msg_index == 4) sending <= 0;
    end
  end

  // Instantiate uart transmitter
  uart_tx #(
      .NO_OF_STOP_BITS(1),
      .PARITY(0),
      .DATA_BITS(8),
      .BAUD_RATE(4'd1)  // For tb, use 4'd7.
  ) u_uart_tx (
      .clk(clk_16mhz),
      .areset(1'b0),
      .tx_start(start_tx),
      .data_in(tx_data),
      .tx_pin(uart_tx_out),
      .tx_busy(tx_busy)
  );

  // Generate a tick every 5 seconds to trigger transmission of message
  clk_tick_gen #(
      .TICK_COUNT(80_000_000)  // For tb, use 2. For 5s, use 80_000_000
  ) u_clk_tick_5s (
      .clk(clk_16mhz),
      .areset(1'b0),
      .tick(tick_start_msg_tx)
  );

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
