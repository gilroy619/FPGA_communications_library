// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : i2c_master.v
// Project     : FPGA Communications Library
// Example     : I2C Master
// Module      : i2c_master
//
// Description:
// A reusable parameterized I2C Master module supporting 7-bit addressing,
// configurable multi-byte read/write transfers, open-drain SCL/SDA bus
// control, and selectable standard I2C bus speed modes.
//
// I2C Speed Modes Reference (SPEED_MODE):
//   Mode | Value | Target Bus Speed
//     Sm |   0   | 100 kbps (Standard Mode)
//     Fm |   1   | 400 kbps (Fast Mode)
//    Fm+ |   2   |   1 Mbps (Fast Mode Plus)
//
// 4-Phase Timing Reference (tick_phase):
//   tick_phase[0] : 1/4 period (SCL low - prepare/update SDA)
//   tick_phase[1] : 2/4 period (SCL rising edge)
//   tick_phase[2] : 3/4 period (SCL high - sample SDA)
//   tick_phase[3] : 4/4 period (SCL falling edge)
//
//==============================================================================
module i2c_master #(
    parameter integer       CLK_FREQ_HZ      = 16_000_000,  // System clock frequency in Hz
    parameter integer       SPEED_MODE       = 0,           // 0: Sm (100 kbps),
                                                            // 1: Fm (400 kbps),
                                                            // 2: Fm+ (1 Mbps)
    parameter integer       NO_OF_DATA_BYTES = 1,
    parameter         [6:0] SLAVE_ADDRESS    = 7'h55
) (
    // Control and status signals
    input  clk,
    input  areset,
    input  i2c_start,           // Trigger pulse to start a transaction
    input  i2c_read_write,      // 0 = Write, 1 = Read
    output master_busy,         // High while transfer is active
    output transaction_success, // High when transaction finishes with all ACKs

    // I2C bus signals (open-drain)
    inout scl,  // Serial Clock
    inout sda,  // Serial Data

    // TX Signal
    input [8*NO_OF_DATA_BYTES-1:0] tx_data,  // Parallel data to transmit

    // RX Signal
    output [8*NO_OF_DATA_BYTES-1:0] rx_data,     // Parallel received data
    output [BYTES_BUFFER_WIDTH-1:0] byte_number  // Count of bytes transferred
);

  // Derived data and counter widths
  localparam SAFE_BYTES         = (NO_OF_DATA_BYTES < 1) ? 1 : NO_OF_DATA_BYTES;
  localparam TOTAL_DATA_BITS    = 8 * SAFE_BYTES;
  localparam BITS_BUFFER_WIDTH  = $clog2(TOTAL_DATA_BITS + 1);
  localparam BYTES_BUFFER_WIDTH = $clog2(SAFE_BYTES + 1);
  localparam ADDR_WIDTH         = 7;
  localparam ADDR_COUNT_WIDTH   = $clog2(ADDR_WIDTH);
  localparam ACK_COUNT_WIDTH    = $clog2(SAFE_BYTES + 2);

  // Byte index and ACK counters
  reg  [BYTES_BUFFER_WIDTH-1:0] byte_index = {BYTES_BUFFER_WIDTH{1'b0}};
  reg  [   ACK_COUNT_WIDTH-1:0] ack_counter = {ACK_COUNT_WIDTH{1'b0}};

  // Internal status and control registers
  reg                           r_master_busy = 1'b0;
  reg                           r_transaction_success = 1'b0;
  reg                           r_rw_operation = 1'b0;
  reg                           r_ack_done = 1'b0;

  // Shift registers and bit counters
  reg  [   TOTAL_DATA_BITS-1:0] r_tx_buffer = {TOTAL_DATA_BITS{1'b0}};
  reg  [   TOTAL_DATA_BITS-1:0] r_rx_buffer = {TOTAL_DATA_BITS{1'b0}};
  reg  [ BITS_BUFFER_WIDTH-1:0] r_tx_bit_count = {BITS_BUFFER_WIDTH{1'b0}};
  reg  [ BITS_BUFFER_WIDTH-1:0] r_rx_bit_count = {BITS_BUFFER_WIDTH{1'b0}};
  reg  [        ADDR_WIDTH-1:0] r_slave_addr = {ADDR_WIDTH{1'b0}};
  reg  [  ADDR_COUNT_WIDTH-1:0] r_addr_bit_count = {ADDR_COUNT_WIDTH{1'b0}};

  // Open-drain SDA and SCL control registers (1 = drive bus, 0 = release bus)
  reg                           r_sda_output_bit = 1'b0;
  reg                           r_sda_output_enable = 1'b0;
  reg                           r_scl_output_bit = 1'b1;
  reg                           r_scl_output_enable = 1'b0;

  // Sampled SDA line input
  wire                          sda_input_bit;
  assign sda_input_bit = sda;

  // Open-drain tri-state drivers: pull low (1'b0) or release high-Z (1'bZ)
  assign sda = (r_sda_output_enable && !r_sda_output_bit) ? 1'b0 : 1'bZ;
  assign scl = (r_scl_output_enable && !r_scl_output_bit) ? 1'b0 : 1'bZ;

  // 4-phase strobes from I2C tick generator
  wire [3:0] tick_phase;

  // FSM states
  localparam STATE_IDLE              = 3'd0,
             STATE_START             = 3'd1,
             STATE_ADDRESSING        = 3'd2,
             STATE_R_W               = 3'd3,
             STATE_ADDRESS_ACK       = 3'd4,
             STATE_DATA_TRANSMISSION = 3'd5,
             STATE_DATA_ACK          = 3'd6,
             STATE_STOP              = 3'd7;

  // Sub-steps for spec-compliant STOP and bus-free (t_BUF) sequencing
  localparam STOP_PULL_SDA_LOW = 2'd0,
             STOP_RELEASE_SCL  = 2'd1,
             STOP_RELEASE_SDA  = 2'd2,
             STOP_BUS_FREE     = 2'd3;

  reg [2:0] current_state = STATE_IDLE;
  reg [1:0] r_stop_step = STOP_PULL_SDA_LOW;

  // State transition and transfer logic
  always @(posedge clk or posedge areset) begin
    if (areset) begin
      current_state         <= STATE_IDLE;
      r_stop_step           <= STOP_PULL_SDA_LOW;
      r_master_busy         <= 1'b0;
      r_transaction_success <= 1'b0;
      r_rw_operation        <= 1'b0;
      r_ack_done            <= 1'b0;
      r_sda_output_bit      <= 1'b0;
      r_sda_output_enable   <= 1'b0;
      r_scl_output_enable   <= 1'b0;
      r_tx_bit_count        <= {BITS_BUFFER_WIDTH{1'b0}};
      r_rx_bit_count        <= {BITS_BUFFER_WIDTH{1'b0}};
      r_addr_bit_count      <= {ADDR_COUNT_WIDTH{1'b0}};
      byte_index            <= {BYTES_BUFFER_WIDTH{1'b0}};
      ack_counter           <= {ACK_COUNT_WIDTH{1'b0}};
      r_tx_buffer           <= {TOTAL_DATA_BITS{1'b0}};
      r_rx_buffer           <= {TOTAL_DATA_BITS{1'b0}};
      r_slave_addr          <= {ADDR_WIDTH{1'b0}};
    end else begin
      case (current_state)
        STATE_IDLE: begin
          r_master_busy       <= 1'b0;
          r_sda_output_enable <= 1'b0;
          r_scl_output_enable <= 1'b0;
          r_ack_done          <= 1'b0;
          r_stop_step         <= STOP_PULL_SDA_LOW;
          r_tx_bit_count      <= {BITS_BUFFER_WIDTH{1'b0}};
          r_rx_bit_count      <= {BITS_BUFFER_WIDTH{1'b0}};
          r_addr_bit_count    <= {ADDR_COUNT_WIDTH{1'b0}};
          byte_index          <= {BYTES_BUFFER_WIDTH{1'b0}};
          ack_counter         <= {ACK_COUNT_WIDTH{1'b0}};

          if (i2c_start) begin
            // Generate START condition (pull SDA low while SCL remains high)
            r_master_busy         <= 1'b1;
            r_transaction_success <= 1'b0;
            r_rx_buffer           <= {TOTAL_DATA_BITS{1'b0}};
            r_rw_operation        <= i2c_read_write;
            r_tx_buffer           <= tx_data;
            r_slave_addr          <= SLAVE_ADDRESS;
            r_sda_output_bit      <= 1'b0;
            r_sda_output_enable   <= 1'b1;
            current_state         <= STATE_START;
          end
        end

        STATE_START: begin
          // Enable SCL generator; SCL stays high until tick_phase[3] pulls it low
          // to satisfy START hold time (t_HD;STA)
          r_scl_output_enable <= 1'b1;
          if (tick_phase[0] && !r_scl_output_bit) begin
            r_sda_output_bit <= r_slave_addr[ADDR_WIDTH-1];
            current_state    <= STATE_ADDRESSING;
          end
        end

        STATE_ADDRESSING: begin
          if (tick_phase[0]) begin
            if (r_addr_bit_count == ADDR_WIDTH - 1) begin
              // All 7 address bits sent; drive R/W bit next
              r_sda_output_bit <= r_rw_operation;
              current_state    <= STATE_R_W;
            end else begin
              r_sda_output_bit <= r_slave_addr[(ADDR_WIDTH-2)-r_addr_bit_count];
              r_addr_bit_count <= r_addr_bit_count + 1'b1;
            end
          end
        end

        STATE_R_W: begin
          if (tick_phase[0]) begin
            // Release SDA so the slave can drive Address ACK/NACK
            r_sda_output_enable <= 1'b0;
            current_state       <= STATE_ADDRESS_ACK;
          end
        end

        STATE_ADDRESS_ACK: begin
          if (tick_phase[0] && r_ack_done) begin
            ack_counter <= ack_counter + 1'b1;
            r_ack_done  <= 1'b0;
            if (r_rw_operation == 1'b0) begin
              // Write: preload MSB of first data byte
              r_sda_output_enable <= 1'b1;
              r_sda_output_bit    <= r_tx_buffer[TOTAL_DATA_BITS-1];
            end else begin
              // Read: keep SDA released for slave transmission
              r_sda_output_enable <= 1'b0;
            end
            current_state <= STATE_DATA_TRANSMISSION;
          end else if (tick_phase[2]) begin
            // Sample Slave ACK/NACK at SCL high midpoint
            if (sda_input_bit == 1'b0) begin
              r_ack_done <= 1'b1;
            end else begin
              r_stop_step   <= STOP_PULL_SDA_LOW;
              current_state <= STATE_STOP;
            end
          end
        end

        STATE_DATA_TRANSMISSION: begin
          if (r_rw_operation == 1'b0) begin
            // Write: shift out data bits MSB-first on SCL low midpoint
            if (tick_phase[0]) begin
              r_tx_bit_count <= r_tx_bit_count + 1'b1;
              if (r_tx_bit_count[2:0] == 3'd7) begin
                // Completed 8 bits; release SDA for Slave ACK
                byte_index          <= byte_index + 1'b1;
                r_sda_output_enable <= 1'b0;
                current_state       <= STATE_DATA_ACK;
              end else begin
                r_sda_output_bit <= r_tx_buffer[(TOTAL_DATA_BITS-2)-r_tx_bit_count];
              end
            end
          end else begin
            // Read: sample data bits MSB-first on SCL high midpoint
            if (tick_phase[2]) begin
              r_rx_buffer[(TOTAL_DATA_BITS-1)-r_rx_bit_count] <= sda_input_bit;
              r_rx_bit_count <= r_rx_bit_count + 1'b1;
              if (r_rx_bit_count[2:0] == 3'd7) begin
                // Completed 8 bits; proceed to Master ACK/NACK on next SCL low
                byte_index    <= byte_index + 1'b1;
                current_state <= STATE_DATA_ACK;
              end
            end
          end
        end

        STATE_DATA_ACK: begin
          if (tick_phase[0] && r_ack_done) begin
            r_ack_done  <= 1'b0;
            ack_counter <= ack_counter + 1'b1;
            if (byte_index == SAFE_BYTES) begin
              // All bytes transferred; pull SDA low while SCL is low for STOP
              r_sda_output_enable <= 1'b1;
              r_sda_output_bit    <= 1'b0;
              r_stop_step         <= STOP_RELEASE_SCL;
              current_state       <= STATE_STOP;
            end else begin
              if (r_rw_operation == 1'b0) begin
                // Write: drive MSB of next data byte
                r_sda_output_enable <= 1'b1;
                r_sda_output_bit    <= r_tx_buffer[(TOTAL_DATA_BITS-1)-r_tx_bit_count];
              end else begin
                // Read: release SDA for slave's next data byte
                r_sda_output_enable <= 1'b0;
              end
              current_state <= STATE_DATA_TRANSMISSION;
            end
          end else begin
            if (r_rw_operation == 1'b0) begin
              // Write: sample Slave ACK/NACK on SCL high midpoint
              if (tick_phase[2]) begin
                if (sda_input_bit == 1'b0) begin
                  r_ack_done <= 1'b1;
                end else begin
                  r_stop_step   <= STOP_PULL_SDA_LOW;
                  current_state <= STATE_STOP;
                end
              end
            end else begin
              // Read: drive Master ACK for intermediate bytes, NACK for final byte
              if (tick_phase[0]) begin
                r_ack_done <= 1'b1;
                if (byte_index == SAFE_BYTES) begin
                  r_sda_output_enable <= 1'b0;  // Master NACK on last byte
                end else begin
                  r_sda_output_enable <= 1'b1;  // Master ACK to request next byte
                  r_sda_output_bit    <= 1'b0;
                end
              end
            end
          end
        end

        STATE_STOP: begin
          case (r_stop_step)
            STOP_PULL_SDA_LOW: begin
              // After a NACK, wait for SCL low before pulling SDA low
              if (tick_phase[0]) begin
                r_sda_output_enable <= 1'b1;
                r_sda_output_bit    <= 1'b0;
                r_stop_step         <= STOP_RELEASE_SCL;
              end
            end

            STOP_RELEASE_SCL: begin
              // Release SCL high while holding SDA low
              if (tick_phase[1]) begin
                r_scl_output_enable <= 1'b0;
                r_stop_step         <= STOP_RELEASE_SDA;
              end
            end

            STOP_RELEASE_SDA: begin
              // Release SDA high while SCL is high (STOP condition, t_SU;STO = 1/2 period)
              if (tick_phase[3]) begin
                r_sda_output_enable <= 1'b0;
                r_stop_step         <= STOP_BUS_FREE;
              end
            end

            STOP_BUS_FREE: begin
              // Wait bus-free time (t_BUF = 3/4 period) before completing transaction
              if (tick_phase[2]) begin
                r_master_busy <= 1'b0;
                if (ack_counter == SAFE_BYTES + 1) begin
                  r_transaction_success <= 1'b1;
                end
                r_stop_step   <= STOP_PULL_SDA_LOW;
                current_state <= STATE_IDLE;
              end
            end

            default: r_stop_step <= STOP_PULL_SDA_LOW;
          endcase
        end

        default: current_state <= STATE_IDLE;
      endcase
    end
  end

  // Generate open-drain output SCL signal from 4-phase strobes
  always @(posedge clk or posedge areset) begin
    if (areset) begin
      r_scl_output_bit <= 1'b1;
    end else if (r_scl_output_enable) begin
      if (tick_phase[1]) begin
        r_scl_output_bit <= 1'b1;
      end else if (tick_phase[3]) begin
        r_scl_output_bit <= 1'b0;
      end
    end else begin
      r_scl_output_bit <= 1'b1;  // Idle SCL level (released high via pull-up)
    end
  end

  assign master_busy         = r_master_busy;
  assign rx_data             = r_rx_buffer;
  assign byte_number         = byte_index;
  assign transaction_success = r_transaction_success;

  // Tick generator reset control
  wire tick_reset = areset || ~r_master_busy;

  // Instantiate I2C 4-phase tick generator
  i2c_tick_gen #(
      .CLK_FREQ_HZ   (CLK_FREQ_HZ),
      .SET_SPEED_MODE(SPEED_MODE)
  ) u_i2c_tick_gen (
      .clk       (clk),
      .areset    (tick_reset),
      .tick_phase(tick_phase)
  );

endmodule
