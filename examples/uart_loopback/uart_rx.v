// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : uart_rx.v
// Project     : FPGA Communications Library
// Example     : UART Loopback
// Module      : uart_rx
//
// Description:
// A parameterized reusable UART reception module. Features 2-stage input
// synchronization, mid-bit sampling for robust noise immunity, configurable
// baud rates, data widths, optional parity verification, and framing error
// detection.
//
//==============================================================================
module uart_rx #(
    parameter integer NO_OF_STOP_BITS = 1,  // 1 or 2 stop bits
    parameter integer PARITY = 0,  // 0 = NONE, 1 = ODD, 2 = EVEN
    parameter integer DATA_BITS = 8,  // Number of data bits
    parameter integer BAUD_RATE = 4'd1  // Default: 9600 baud
) (
    input clk,
    input areset,
    input rx_pin,
    output rx_busy,
    output rx_error,
    output [DATA_BITS-1:0] data_out,
    output rx_done
);

  // Compute full-baud and half-baud clock cycle thresholds
  localparam FULL_BAUD_TICKS = (BAUD_RATE == 4'd0) ? 3333 :  // 4800
  (BAUD_RATE == 4'd1) ? 1667 :  // 9600
  (BAUD_RATE == 4'd2) ? 1111 :  // 14400
  (BAUD_RATE == 4'd3) ? 834 :  // 19200
  (BAUD_RATE == 4'd4) ? 556 :  // 28800
  (BAUD_RATE == 4'd5) ? 417 :  // 38400
  (BAUD_RATE == 4'd6) ? 278 :  // 57600
  (BAUD_RATE == 4'd7) ? 139 :  // 115200
  1667;  // Default: 9600

  localparam HALF_BAUD_TICKS = FULL_BAUD_TICKS / 2;

  // Bit indexing and stop bits counter
  reg [$clog2(DATA_BITS+1)-1:0] bit_index = 0;
  reg [1:0] stop_bits_counter = 0;

  // 2-stage synchronizer for asynchronous serial input (idle is high)
  reg rx_sync_0 = 1'b1;
  reg rx_sync_1 = 1'b1;

  always @(posedge clk) begin
    rx_sync_0 <= rx_pin;
    rx_sync_1 <= rx_sync_0;
  end

  // FSM state parameters
  localparam STATE_IDLE = 3'd0, STATE_START = 3'd1, STATE_DATA = 3'd2, STATE_PARITY = 3'd3, STATE_STOP = 3'd4, STATE_CLEANUP = 3'd5;
  reg [2:0] current_state = STATE_IDLE;

  // Internal registers
  reg [DATA_BITS-1:0] rx_shift_reg = {DATA_BITS{1'b0}};
  reg [DATA_BITS-1:0] r_data_out = {DATA_BITS{1'b0}};
  reg r_rx_busy = 1'b0;
  reg r_rx_done = 1'b0;
  reg r_rx_error = 1'b0;
  reg start_timer_en = 1'b0;

  // State transition and reception logic
  always @(posedge clk or posedge areset) begin
    if (areset) begin
      current_state <= STATE_IDLE;
      r_rx_busy <= 1'b0;
      r_rx_done <= 1'b0;
      r_rx_error <= 1'b0;
      start_timer_en <= 1'b0;
      bit_index <= 0;
      stop_bits_counter <= 0;
      rx_shift_reg <= {DATA_BITS{1'b0}};
      r_data_out <= {DATA_BITS{1'b0}};
    end else begin
      case (current_state)
        STATE_IDLE: begin
          r_rx_busy <= 1'b0;
          r_rx_done <= 1'b0;
          bit_index <= 0;
          stop_bits_counter <= 0;
          start_timer_en <= 1'b0;

          // Detect falling edge of start bit (line drops to 0)
          if (rx_sync_1 == 1'b0) begin
            current_state <= STATE_START;
            start_timer_en <= 1'b1;
            r_rx_error <= 1'b0;
          end
        end

        // Wait half baud period to sample at the approximate center of the start bit
        STATE_START: begin
          if (half_baud_tick) begin
            start_timer_en <= 1'b0;
            // Confirm line is still low
            if (rx_sync_1 == 1'b0) begin
              current_state <= STATE_DATA;
              r_rx_busy <= 1'b1;  // Start full baud timer
            end else begin
              current_state <= STATE_IDLE;
            end
          end
        end

        // Sample data bits at each full baud tick (mid-bit)
        STATE_DATA: begin
          if (full_baud_tick) begin
            rx_shift_reg[bit_index] <= rx_sync_1;
            if (bit_index == DATA_BITS - 1) begin
              bit_index <= 0;
              current_state <= (PARITY == 0) ? STATE_STOP : STATE_PARITY;
            end else begin
              bit_index <= bit_index + 1;
            end
          end
        end

        // Sample and verify optional parity bit
        STATE_PARITY: begin
          if (full_baud_tick) begin
            case (PARITY)
              1: if (rx_sync_1 != ~^rx_shift_reg) r_rx_error <= 1'b1;  // Odd
              2: if (rx_sync_1 != ^rx_shift_reg) r_rx_error <= 1'b1;  // Even
              default: ;
            endcase
            current_state <= STATE_STOP;
          end
        end

        // Sample stop bits and verify framing
        STATE_STOP: begin
          if (full_baud_tick) begin
            // Check for framing error (stop bit must be high)
            if (rx_sync_1 == 1'b0) begin
              r_rx_error <= 1'b1;
            end

            if (stop_bits_counter == NO_OF_STOP_BITS - 1) begin
              r_data_out <= rx_shift_reg;
              r_rx_done <= 1'b1;
              r_rx_busy <= 1'b0;
              current_state <= STATE_CLEANUP;
            end else begin
              stop_bits_counter <= stop_bits_counter + 1;
            end
          end
        end

        // Clean up and return to idle
        STATE_CLEANUP: begin
          r_rx_done <= 1'b0;
          current_state <= STATE_IDLE;
        end

        default: current_state <= STATE_IDLE;
      endcase
    end
  end

  assign rx_busy  = r_rx_busy;
  assign rx_done  = r_rx_done;
  assign rx_error = r_rx_error;
  assign data_out = r_data_out;

  // Half baud rate generator for start bit centering (approximately)
  wire half_baud_tick;
  wire half_baud_reset = ~start_timer_en;

  baud_rate_gen #(
      .SET_BAUD_RATE(HALF_BAUD_TICKS)
  ) u_baud_rate_gen_half (
      .clk(clk),
      .areset(half_baud_reset),
      .tick(half_baud_tick)
  );

  // Full baud rate generator for bit sampling
  wire full_baud_tick;
  wire full_baud_reset = ~r_rx_busy;

  baud_rate_gen #(
      .SET_BAUD_RATE(FULL_BAUD_TICKS)
  ) u_baud_rate_gen_full (
      .clk(clk),
      .areset(full_baud_reset),
      .tick(full_baud_tick)
  );

endmodule
