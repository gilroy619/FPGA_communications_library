// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : uart_tx.v
// Project     : FPGA Communications Library
// Example     : UART Transmitter
// Module      : uart_tx
//
// Description:
// A parameterized reusable UART transmission module. Supports configurable
// baud rates, data widths (typically 8 bits), parity options (None, Odd,
// Even), and stop bit counts (1 or 2).
//
//==============================================================================
module uart_tx #(
    parameter integer NO_OF_STOP_BITS = 1,  // 1 or 2 stop bits
    parameter integer PARITY = 0,  // 0 = NONE, 1 = ODD, 2 = EVEN
    parameter integer DATA_BITS = 8,  // Number of data bits
    parameter integer BAUD_RATE = 4'd1  // Default: 9600 baud
) (
    input clk,
    input areset,
    input tx_start,
    input [DATA_BITS-1:0] data_in,
    output reg tx_pin,
    output tx_busy
);

  // Bit indexing and stop bits counter
  reg [$clog2(DATA_BITS+1)-1:0] bit_index = 0;
  reg [1:0] stop_bits_counter = 0;

  // Register to latch data_in
  reg [DATA_BITS-1:0] data_reg;

  // FSM state parameters
  localparam STATE_IDLE = 0, STATE_START = 1, STATE_DATA = 2, STATE_PARITY = 3, STATE_STOP = 4, STATE_CLEANUP = 5;
  reg [2:0] current_state = STATE_IDLE;

  // Register to indicate UART is busy transmitting data
  reg r_tx_busy = 1'b0;

  // State transition and transmission logic
  always @(posedge clk or posedge areset) begin
    if (areset) begin
      current_state <= STATE_IDLE;
      tx_pin <= 1'b1;  // UART idle line is high
      r_tx_busy <= 1'b0;
      bit_index <= 0;
      stop_bits_counter <= 0;
    end else begin
      case (current_state)
        STATE_IDLE: begin
          tx_pin <= 1'b1;
          r_tx_busy <= 1'b0;
          bit_index <= 0;
          stop_bits_counter <= 0;
          if (tx_start) begin
            current_state <= STATE_START;
            tx_pin <= 1'b0;  // Start bit driven low immediately
            data_reg <= data_in;
            r_tx_busy <= 1'b1;
          end
        end

        STATE_START: begin
          tx_pin <= 1'b0;  // Hold start bit low
          if (baud_tick) begin
            current_state <= STATE_DATA;
            tx_pin <= data_reg[0];  // Send LSB first
            bit_index <= 1;
          end
        end

        STATE_DATA: begin
          if (baud_tick) begin
            if (bit_index < DATA_BITS) begin
              tx_pin <= data_reg[bit_index];
              bit_index <= bit_index + 1;
            end else begin
              if (PARITY == 0) begin
                current_state <= STATE_STOP;
                tx_pin <= 1'b1;  // Stop bit
              end else begin
                current_state <= STATE_PARITY;
                tx_pin <= (PARITY == 1) ? ~^data_reg : ^data_reg;
              end
            end
          end
        end

        STATE_PARITY: begin
          if (baud_tick) begin
            current_state <= STATE_STOP;
            tx_pin <= 1'b1;  // Transition to stop bit
          end
        end

        STATE_STOP: begin
          tx_pin <= 1'b1;  // Hold stop bit high
          if (baud_tick) begin
            stop_bits_counter <= stop_bits_counter + 1;
            if (stop_bits_counter == NO_OF_STOP_BITS - 1) begin
              current_state <= STATE_CLEANUP;
              r_tx_busy <= 1'b0;
            end
          end
        end

        STATE_CLEANUP: begin
          current_state <= STATE_IDLE;
        end

        default: current_state <= STATE_IDLE;
      endcase
    end
  end

  assign tx_busy = r_tx_busy;

  // Signals for baud rate generator
  wire baud_tick;
  wire baud_reset;
  assign baud_reset = ~r_tx_busy;

  // Instantiate the baud rate generator
  baud_rate_gen #(
      .SET_BAUD_RATE(BAUD_RATE)
  ) u_baud_rate_9600 (
      .clk(clk),
      .areset(baud_reset),
      .tick(baud_tick)
  );

endmodule
