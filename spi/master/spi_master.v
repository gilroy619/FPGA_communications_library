// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : spi_master.v
// Project     : FPGA Communications Library
// Example     : SPI Master
// Module      : spi_master
//
// Description:
// A reusable parameterized SPI Master module supporting all four standard SPI
// modes (0, 1, 2, 3), configurable multi-byte transfers, and selectable clock
// frequency division.
//
// SPI Modes Reference:
//   Mode | CPOL | CPHA | Description
//     0  |   0  |   0  | Idle SCLK low; sample on leading (rising), shift on trailing (falling)
//     1  |   0  |   1  | Idle SCLK low; shift on leading (rising), sample on trailing (falling)
//     2  |   1  |   0  | Idle SCLK high; sample on leading (falling), shift on trailing (rising)
//     3  |   1  |   1  | Idle SCLK high; shift on leading (falling), sample on trailing (rising)
//
//==============================================================================
module spi_master #(
    parameter integer SPI_MODE = 0,  // SPI Mode (0, 1, 2, 3)
    parameter integer NO_OF_BYTES = 1,  // Number of bytes per SPI transaction
    parameter integer TICK_COUNT = 16  // SCLK divider count (16 => 1 MHz for 16 MHz clk)
) (
    // Control signals
    input  clk,
    input  areset,
    input  spi_start,
    output master_busy, // High while transfer is active

    // SPI bus signals
    output reg cs,  // Chip Select (active low)
    output sclk,  // Serial Clock
    output reg mosi,  // Master Out Slave In
    input miso,  // Master In Slave Out

    // TX Signals
    input [8*NO_OF_BYTES-1:0] tx_data,  // Parallel data to transmit
    output tx_done,  // High when transmission finishes

    // RX Signals
    output [8*NO_OF_BYTES-1:0] rx_data,  // Parallel received data
    output rx_done,  // High when reception finishes
    output [WIDTH-1:0] byte_number  // Index of current byte transferred
);

  localparam TOTAL_BITS   = 8 * NO_OF_BYTES;
  localparam BUFFER_WIDTH = (TOTAL_BITS <= 1) ? 1 : $clog2(TOTAL_BITS);
  localparam WIDTH        = (NO_OF_BYTES <= 1) ? 1 : $clog2(NO_OF_BYTES);

  // Byte index register
  reg [WIDTH-1:0] byte_index = {WIDTH{1'b0}};

  // Internal status and control registers
  reg r_master_busy  = 1'b0;
  reg r_tx_data_done = 1'b0;
  reg r_rx_data_done = 1'b0;

  // Shift registers and bit counters
  reg [TOTAL_BITS-1:0] r_tx_buffer;
  reg [TOTAL_BITS-1:0] r_rx_buffer = {TOTAL_BITS{1'b0}};
  reg [BUFFER_WIDTH:0] r_tx_bit_count = 0;
  reg [BUFFER_WIDTH:0] r_rx_bit_count = 0;

  // leading_edge: first SCLK transition after CS assertion
  // trailing_edge: second SCLK transition
  wire leading_edge;
  wire trailing_edge;

  // Clock polarity (CPOL) and clock phase (CPHA)
  wire clock_polarity = (SPI_MODE == 2) || (SPI_MODE == 3);
  wire clock_phase    = (SPI_MODE == 1) || (SPI_MODE == 3);

  // FSM states
  localparam STATE_IDLE = 2'd0, STATE_LOAD_REG = 2'd1, STATE_TRANSFER = 2'd2, STATE_DONE = 2'd3;

  reg [1:0] current_state = STATE_IDLE;

  // State transition and transfer logic
  always @(posedge clk or posedge areset) begin
    if (areset) begin
      current_state <= STATE_IDLE;
      r_tx_bit_count <= 0;
      r_rx_bit_count <= 0;
      cs <= 1'b1;
      r_master_busy <= 1'b0;
      r_tx_data_done <= 1'b0;
      r_rx_data_done <= 1'b0;
      byte_index <= {WIDTH{1'b0}};
      mosi <= 1'b0;
      r_rx_buffer <= {TOTAL_BITS{1'b0}};
    end else begin
      case (current_state)
        STATE_IDLE: begin
          r_tx_bit_count <= 0;
          r_rx_bit_count <= 0;
          cs <= 1'b1;
          r_master_busy <= 1'b0;
          r_tx_data_done <= 1'b0;
          r_rx_data_done <= 1'b0;
          byte_index <= {WIDTH{1'b0}};
          mosi <= 1'b0;

          if (spi_start) begin
            current_state <= STATE_LOAD_REG;
            r_master_busy <= 1'b1;
          end
        end

        STATE_LOAD_REG: begin
          cs <= 1'b0;  // Assert CS active low
          r_tx_buffer <= tx_data;
          current_state <= STATE_TRANSFER;
          // In CPHA=0, MSB must be placed on MOSI before/with first clock edge
          if (clock_phase == 1'b0) begin
            mosi <= tx_data[TOTAL_BITS-1];
          end
        end

        STATE_TRANSFER: begin
          if (r_tx_data_done && r_rx_data_done) begin
            current_state <= STATE_DONE;
          end else begin
            if (clock_phase == 1'b0) begin
              // CPHA = 0: Shift TX on trailing edge, Sample RX on leading edge
              // Sample RX on leading edge
              if (leading_edge && !r_rx_data_done) begin
                r_rx_buffer[(TOTAL_BITS-1)-r_rx_bit_count] <= miso;
                if (r_rx_bit_count == TOTAL_BITS - 1) begin
                  r_rx_data_done <= 1'b1;
                end else begin
                  r_rx_bit_count <= r_rx_bit_count + 1;
                  if ((r_rx_bit_count + 1) % 8 == 0) begin
                    byte_index <= byte_index + 1;
                  end
                end
              end

              // Shift TX on trailing edge
              if (trailing_edge && !r_tx_data_done) begin
                if (r_tx_bit_count == TOTAL_BITS - 1) begin
                  r_tx_data_done <= 1'b1;
                  mosi <= 1'b0;
                end else begin
                  mosi <= r_tx_buffer[(TOTAL_BITS-2)-r_tx_bit_count];
                  r_tx_bit_count <= r_tx_bit_count + 1;
                end
              end
            end else begin
              // CPHA = 1: Shift TX on leading edge, Sample RX on trailing edge
              if (leading_edge && !r_tx_data_done) begin
                mosi <= r_tx_buffer[(TOTAL_BITS-1)-r_tx_bit_count];
                if (r_tx_bit_count == TOTAL_BITS - 1) begin
                  r_tx_data_done <= 1'b1;
                end else begin
                  r_tx_bit_count <= r_tx_bit_count + 1;
                end
              end

              if (trailing_edge && !r_rx_data_done) begin
                r_rx_buffer[(TOTAL_BITS-1)-r_rx_bit_count] <= miso;
                if (r_rx_bit_count == TOTAL_BITS - 1) begin
                  r_rx_data_done <= 1'b1;
                end else begin
                  r_rx_bit_count <= r_rx_bit_count + 1;
                  if ((r_rx_bit_count + 1) % 8 == 0) begin
                    byte_index <= byte_index + 1;
                  end
                end
              end
            end
          end
        end

        STATE_DONE: begin
          r_master_busy <= 1'b0;
          cs <= 1'b1;  // Deassert CS
          current_state <= STATE_IDLE;
        end

        default: current_state <= STATE_IDLE;
      endcase
    end
  end

  // Generate output SCLK signal matching configured polarity
  reg new_sclk = 1'b0;

  always @(posedge clk or posedge areset) begin
    if (areset) begin
      new_sclk <= clock_polarity;
    end else begin
      if (r_master_busy && (current_state == STATE_TRANSFER)) begin
        if (leading_edge) begin
          new_sclk <= ~clock_polarity;
        end else if (trailing_edge) begin
          new_sclk <= clock_polarity;
        end
      end else begin
        new_sclk <= clock_polarity;  // Idle clock level (0 for Mode 0/1, 1 for Mode 2/3)
      end
    end
  end

  assign sclk = new_sclk;
  assign master_busy = r_master_busy;
  assign tx_done = r_tx_data_done;
  assign rx_done = r_rx_data_done;
  assign rx_data = r_rx_buffer;
  assign byte_number = byte_index;

  // Tick generator reset control
  wire clock_start = ~r_master_busy;

  // Instantiate SPI tick generator
  spi_tick_gen #(
      .TICK_COUNT(TICK_COUNT)
  ) u_spi_tick_gen (
      .clk(clk),
      .areset(clock_start),
      .pos_tick(trailing_edge),
      .neg_tick(leading_edge)
  );

endmodule
