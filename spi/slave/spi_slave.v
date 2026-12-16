// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : spi_slave.v
// Project     : FPGA Communications Library
// Example     : SPI Slave
// Module      : spi_slave
//
// Description:
// A reusable parameterized SPI Slave module supporting all four standard SPI
// modes (0, 1, 2, 3) and configurable multi-byte transfers.
//
// SPI Modes Reference:
//   Mode | CPOL | CPHA | Description
//     0  |   0  |   0  | Idle SCLK low; sample on leading (rising), shift on trailing (falling)
//     1  |   0  |   1  | Idle SCLK low; shift on leading (rising), sample on trailing (falling)
//     2  |   1  |   0  | Idle SCLK high; sample on leading (falling), shift on trailing (rising)
//     3  |   1  |   1  | Idle SCLK high; shift on leading (falling), sample on trailing (rising)
//
//==============================================================================
module spi_slave #(
    parameter integer SPI_MODE = 0,  // SPI Mode (0, 1, 2, 3)
    parameter integer NO_OF_BYTES = 1  // Number of bytes per SPI transaction
) (
    // Control Signals
    input  clk,
    input  areset,
    output slave_busy, // High while transfer is active

    // SPI Bus Signals
    input cs,
    input sclk,
    input mosi,
    output reg miso,

    // RX Signals
    output [8*NO_OF_BYTES-1:0] rx_data,  // Parallel received data
    output rx_done,  // High when reception finishes

    // TX Signals
    input [8*NO_OF_BYTES-1:0] tx_data,  // Parallel data to transmit
    output tx_done,  // High when transmission finishes
    output [BYTES_BUFFER_WIDTH-1:0] byte_number  // Index of current byte transferred
);

  localparam TOTAL_BITS = 8 * NO_OF_BYTES;
  localparam BITS_BUFFER_WIDTH = (TOTAL_BITS <= 1) ? 1 : $clog2(TOTAL_BITS);
  localparam BYTES_BUFFER_WIDTH = (NO_OF_BYTES <= 1) ? 1 : $clog2(NO_OF_BYTES);

  // Byte index register
  reg [BYTES_BUFFER_WIDTH-1:0] byte_index = {BYTES_BUFFER_WIDTH{1'b0}};

  // Internal status and control registers
  reg r_slave_busy = 1'b0;
  reg r_tx_data_done = 1'b0;
  reg r_rx_data_done = 1'b0;

  // Shift registers and bit counters
  reg [TOTAL_BITS-1:0] r_tx_buffer;
  reg [TOTAL_BITS-1:0] r_rx_buffer = {TOTAL_BITS{1'b0}};
  reg [BITS_BUFFER_WIDTH:0] r_tx_bit_count = 0;
  reg [BITS_BUFFER_WIDTH:0] r_rx_bit_count = 0;

  // Clock polarity (CPOL) and clock phase (CPHA)
  wire clock_polarity = (SPI_MODE == 2) || (SPI_MODE == 3);
  wire clock_phase = (SPI_MODE == 1) || (SPI_MODE == 3);

  // SCLK edge detection strobes
  wire rising_edge;
  wire falling_edge;
  reg leading_edge;
  reg trailing_edge;

  // CS edge detection strobes
  wire cs_falling_edge;
  wire cs_rising_edge;

  // Synchronized external signals
  wire sync_cs;
  wire sync_sclk;
  wire sync_mosi;

  // Map leading and trailing edges based on clock polarity
  always @(*) begin
    if (clock_polarity == 1'b0) begin
      leading_edge  = rising_edge;
      trailing_edge = falling_edge;
    end else begin
      leading_edge  = falling_edge;
      trailing_edge = rising_edge;
    end
  end

  // FSM states
  localparam STATE_IDLE = 2'd0, STATE_LOAD_REG = 2'd1, STATE_TRANSFER = 2'd2, STATE_DONE = 2'd3;
  reg [1:0] current_state = STATE_IDLE;

  // State transition and transfer logic
  always @(posedge clk or posedge areset) begin
    if (areset) begin
      current_state <= STATE_IDLE;
      r_tx_bit_count <= 0;
      r_rx_bit_count <= 0;
      r_slave_busy <= 1'b0;
      r_tx_data_done <= 1'b0;
      r_rx_data_done <= 1'b0;
      byte_index <= {BYTES_BUFFER_WIDTH{1'b0}};
      miso <= 1'b0;
      r_rx_buffer <= {TOTAL_BITS{1'b0}};
    end else begin
      case (current_state)
        STATE_IDLE: begin
          r_tx_bit_count <= 0;
          r_rx_bit_count <= 0;
          r_slave_busy <= 1'b0;
          r_tx_data_done <= 1'b0;
          r_rx_data_done <= 1'b0;
          byte_index <= {BYTES_BUFFER_WIDTH{1'b0}};
          miso <= 1'b0;

          if (cs_falling_edge) begin
            current_state <= STATE_LOAD_REG;
            r_slave_busy  <= 1'b1;
          end
        end

        STATE_LOAD_REG: begin
          r_tx_buffer <= tx_data;
          current_state <= STATE_TRANSFER;
          // Preload MSB before the first SCLK edge across all modes to ensure
          // the first bit is valid despite SCLK CDC synchronization latency.
          miso <= tx_data[TOTAL_BITS-1];
        end

        STATE_TRANSFER: begin
          if (cs_rising_edge) begin
            // Master terminated or completed transaction early
            r_slave_busy  <= 1'b0;
            current_state <= STATE_IDLE;
          end else if (r_tx_data_done && r_rx_data_done) begin
            current_state <= STATE_DONE;
          end else begin
            if (clock_phase == 1'b0) begin
              // CPHA = 0: Sample RX on leading edge, Shift TX on trailing edge
              // Sampling
              if (leading_edge && !r_rx_data_done) begin
                r_rx_buffer[(TOTAL_BITS-1)-r_rx_bit_count] <= sync_mosi;
                if (r_rx_bit_count == TOTAL_BITS - 1) begin
                  r_rx_data_done <= 1'b1;
                end else begin
                  r_rx_bit_count <= r_rx_bit_count + 1;
                  if ((r_rx_bit_count + 1) % 8 == 0) begin
                    byte_index <= byte_index + 1;
                  end
                end
              end

              // Shifting
              if (trailing_edge && !r_tx_data_done) begin
                if (r_tx_bit_count == TOTAL_BITS - 1) begin
                  r_tx_data_done <= 1'b1;
                  miso <= 1'b0;
                end else begin
                  miso <= r_tx_buffer[(TOTAL_BITS-2)-r_tx_bit_count];
                  r_tx_bit_count <= r_tx_bit_count + 1;
                end
              end
            end else begin
              // CPHA = 1: Shift TX on leading edge, Sample RX on trailing edge
              // Shifting
              if (leading_edge && !r_tx_data_done) begin
                if (r_tx_bit_count == TOTAL_BITS - 2) begin
                  // Final bit (LSB) shifted out; mark TX complete
                  miso <= r_tx_buffer[0];
                  r_tx_data_done <= 1'b1;
                end else begin
                  miso <= r_tx_buffer[(TOTAL_BITS-2)-r_tx_bit_count];
                  r_tx_bit_count <= r_tx_bit_count + 1;
                end
              end

              //Sampling
              if (trailing_edge && !r_rx_data_done) begin
                r_rx_buffer[(TOTAL_BITS-1)-r_rx_bit_count] <= sync_mosi;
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
          r_slave_busy  <= 1'b0;
          current_state <= STATE_IDLE;
        end

        default: current_state <= STATE_IDLE;
      endcase
    end
  end

  assign slave_busy = r_slave_busy;
  assign tx_done = r_tx_data_done;
  assign rx_done = r_rx_data_done;
  assign rx_data = r_rx_buffer;
  assign byte_number = byte_index;

  // Synchronize asynchronous external inputs into the system clock domain
  sync_cdc u_sync_cdc_mosi (
      .clk(clk),
      .areset(areset),
      .sig_in(mosi),
      .sig_out(sync_mosi)
  );

  sync_cdc u_sync_cdc_cs (
      .clk(clk),
      .areset(areset),
      .sig_in(cs),
      .sig_out(sync_cs)
  );

  sync_cdc u_sync_cdc_sclk (
      .clk(clk),
      .areset(areset),
      .sig_in(sclk),
      .sig_out(sync_sclk)
  );

  // Detect falling and rising edges of Chip Select (CS)
  edge_detector u_edge_detector_cs (
      .clk(clk),
      .sig_in(sync_cs),
      .rising_edge(cs_rising_edge),
      .falling_edge(cs_falling_edge),
      .any_edge()
  );

  // Detect rising and falling edges of Serial Clock (SCLK)
  edge_detector u_edge_detector_sclk (
      .clk(clk),
      .sig_in(sync_sclk),
      .rising_edge(rising_edge),
      .falling_edge(falling_edge),
      .any_edge()
  );

endmodule
