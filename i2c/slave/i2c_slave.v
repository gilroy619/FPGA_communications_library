// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : i2c_slave.v
// Project     : FPGA Communications Library
// Example     : I2C Slave
// Module      : i2c_slave
//
// Description:
// A reusable parameterized I2C Slave module supporting 7-bit addressing,
// configurable multi-byte read/write transfers, Repeated START handling,
// and open-drain SDA bus control.
//
// Asynchronous external SCL and SDA signals are synchronized into the local
// system clock domain using 2-stage CDC synchronizers (sync_cdc) and monitored
// using single-cycle edge strobes (edge_detector).
//
//==============================================================================
module i2c_slave #(
    parameter integer NO_OF_DATA_BYTES = 1,     // Number of data bytes per I2C transaction
    parameter [6:0] SLAVE_ADDRESS    = 7'h55  // 7-bit I2C slave address
) (
    // Control and status signals
    input  clk,
    input  areset,
    output slave_busy,          // High while an addressed transaction is active
    output read_write_mode,     // Latched R/W bit (0 = Write, 1 = Read)
    output transaction_success, // High when an addressed transaction completes cleanly

    // I2C bus signals (open-drain SDA)
    input scl,  // Serial Clock from master
    inout sda,  // Serial Data (open-drain)

    // TX Signal
    input [8*NO_OF_DATA_BYTES-1:0] tx_data,  // Parallel data to transmit on master read

    // RX Signal
    output [8*NO_OF_DATA_BYTES-1:0] rx_data,     // Parallel data received on master write
    output [BYTES_BUFFER_WIDTH-1:0] byte_number  // Count of data bytes transferred
);

  // Derived data and counter widths
  localparam SAFE_BYTES = (NO_OF_DATA_BYTES < 1) ? 1 : NO_OF_DATA_BYTES;
  localparam TOTAL_DATA_BITS = 8 * SAFE_BYTES;
  localparam BITS_BUFFER_WIDTH = $clog2(TOTAL_DATA_BITS + 1);
  localparam BYTES_BUFFER_WIDTH = $clog2(SAFE_BYTES + 1);

  // Byte index register
  reg [BYTES_BUFFER_WIDTH-1:0] byte_index = {BYTES_BUFFER_WIDTH{1'b0}};

  // Internal status and control registers
  reg r_slave_busy = 1'b0;
  reg r_rw_operation = 1'b0;
  reg r_transaction_success = 1'b0;
  reg r_ack_driven = 1'b0;
  reg r_master_ack = 1'b0;

  // Shift registers and bit counters
  reg [TOTAL_DATA_BITS-1:0] r_tx_buffer = {TOTAL_DATA_BITS{1'b0}};
  reg [TOTAL_DATA_BITS-1:0] r_rx_buffer = {TOTAL_DATA_BITS{1'b0}};
  reg [BITS_BUFFER_WIDTH-1:0] r_tx_bit_count = {BITS_BUFFER_WIDTH{1'b0}};
  reg [BITS_BUFFER_WIDTH-1:0] r_rx_bit_count = {BITS_BUFFER_WIDTH{1'b0}};
  reg [7:0] r_addr_shift = 8'h00;
  reg [3:0] r_bit_count = 4'd0;

  // Open-drain SDA control registers (1 = drive bus, 0 = release bus)
  reg r_sda_output_bit = 1'b0;
  reg r_sda_output_enable = 1'b0;

  // Open-drain tri-state driver: pull low (1'b0) or release high-Z (1'bZ)
  assign sda = (r_sda_output_enable && !r_sda_output_bit) ? 1'b0 : 1'bZ;

  // Synchronized external bus signals
  wire sync_scl;
  wire sync_sda;

  // SCL and SDA edge detection strobes
  wire scl_rising_edge;
  wire scl_falling_edge;
  wire sda_rising_edge;
  wire sda_falling_edge;

  // START (SDA falling while SCL high) and STOP (SDA rising while SCL high)
  wire start_detected = sync_scl && !scl_rising_edge && sda_falling_edge;
  wire stop_detected = sync_scl && !scl_rising_edge && sda_rising_edge;

  // FSM states
  localparam STATE_IDLE        = 3'd0,
             STATE_ADDRESSING  = 3'd1,
             STATE_ADDRESS_ACK = 3'd2,
             STATE_DATA_RX     = 3'd3,
             STATE_DATA_RX_ACK = 3'd4,
             STATE_DATA_TX     = 3'd5,
             STATE_DATA_TX_ACK = 3'd6,
             STATE_WAIT_STOP   = 3'd7;

  reg [2:0] current_state = STATE_IDLE;

  // State transition and transfer logic
  always @(posedge clk or posedge areset) begin
    if (areset) begin
      current_state <= STATE_IDLE;
      r_slave_busy <= 1'b0;
      r_rw_operation <= 1'b0;
      r_transaction_success <= 1'b0;
      r_ack_driven <= 1'b0;
      r_master_ack <= 1'b0;
      r_sda_output_bit <= 1'b0;
      r_sda_output_enable <= 1'b0;
      r_tx_buffer <= {TOTAL_DATA_BITS{1'b0}};
      r_rx_buffer <= {TOTAL_DATA_BITS{1'b0}};
      r_tx_bit_count <= {BITS_BUFFER_WIDTH{1'b0}};
      r_rx_bit_count <= {BITS_BUFFER_WIDTH{1'b0}};
      r_addr_shift <= 8'h00;
      r_bit_count <= 4'd0;
      byte_index <= {BYTES_BUFFER_WIDTH{1'b0}};
    end else if (start_detected) begin
      // START or Repeated START detected on bus
      if (r_slave_busy && (byte_index == SAFE_BYTES)) begin
        r_transaction_success <= 1'b1;
      end
      current_state <= STATE_ADDRESSING;
      r_slave_busy <= 1'b0;
      r_sda_output_enable <= 1'b0;
      r_sda_output_bit <= 1'b0;
      r_addr_shift <= 8'h00;
      r_bit_count <= 4'd0;
      r_tx_bit_count <= {BITS_BUFFER_WIDTH{1'b0}};
      r_rx_bit_count <= {BITS_BUFFER_WIDTH{1'b0}};
      byte_index <= {BYTES_BUFFER_WIDTH{1'b0}};
      r_ack_driven <= 1'b0;
      r_master_ack <= 1'b0;
    end else if (stop_detected) begin
      // STOP detected: release bus and finalize transaction status
      if (r_slave_busy && (byte_index == SAFE_BYTES)) begin
        r_transaction_success <= 1'b1;
      end
      current_state <= STATE_IDLE;
      r_slave_busy <= 1'b0;
      r_sda_output_enable <= 1'b0;
      r_sda_output_bit <= 1'b0;
      r_ack_driven <= 1'b0;
      r_master_ack <= 1'b0;
    end else begin
      case (current_state)
        STATE_IDLE: begin
          r_slave_busy <= 1'b0;
          r_sda_output_enable <= 1'b0;
        end

        STATE_ADDRESSING: begin
          // Sample 7-bit address + R/W bit MSB-first on SCL rising edges
          if (scl_rising_edge) begin
            r_addr_shift <= {r_addr_shift[6:0], sync_sda};
            if (r_bit_count == 4'd7) begin
              r_bit_count <= 4'd0;
              if (r_addr_shift[6:0] == SLAVE_ADDRESS) begin
                // Address matched: claim transaction and prepare ACK
                r_slave_busy <= 1'b1;
                r_transaction_success <= 1'b0;
                r_rw_operation <= sync_sda;
                if (sync_sda == 1'b0) begin
                  r_rx_buffer <= {TOTAL_DATA_BITS{1'b0}};
                end else begin
                  r_tx_buffer <= tx_data;
                end
                r_ack_driven  <= 1'b0;
                current_state <= STATE_ADDRESS_ACK;
              end else begin
                // Address mismatch: ignore transaction until STOP or Repeated START
                current_state <= STATE_WAIT_STOP;
              end
            end else begin
              r_bit_count <= r_bit_count + 1'b1;
            end
          end
        end

        STATE_ADDRESS_ACK: begin
          if (scl_falling_edge) begin
            if (!r_ack_driven) begin
              // Drive Address ACK (SDA low) for the 9th SCL pulse
              r_sda_output_enable <= 1'b1;
              r_sda_output_bit <= 1'b0;
              r_ack_driven <= 1'b1;
            end else begin
              // End of Address ACK clock
              r_ack_driven <= 1'b0;
              r_bit_count  <= 4'd0;
              if (r_rw_operation == 1'b0) begin
                // Master Write: release SDA to receive data bytes
                r_sda_output_enable <= 1'b0;
                current_state <= STATE_DATA_RX;
              end else begin
                // Master Read: immediately drive MSB of first TX byte
                r_sda_output_enable <= 1'b1;
                r_sda_output_bit <= r_tx_buffer[TOTAL_DATA_BITS-1];
                r_tx_bit_count <= {{(BITS_BUFFER_WIDTH - 1) {1'b0}}, 1'b1};
                current_state <= STATE_DATA_TX;
              end
            end
          end
        end

        STATE_DATA_RX: begin
          // Master Write: sample incoming data bits MSB-first on SCL rising edges
          if (scl_rising_edge) begin
            r_rx_buffer[(TOTAL_DATA_BITS-1)-r_rx_bit_count] <= sync_sda;
            r_rx_bit_count <= r_rx_bit_count + 1'b1;
            if (r_bit_count == 4'd7) begin
              r_bit_count <= 4'd0;
              byte_index <= byte_index + 1'b1;
              r_ack_driven <= 1'b0;
              current_state <= STATE_DATA_RX_ACK;
            end else begin
              r_bit_count <= r_bit_count + 1'b1;
            end
          end
        end

        STATE_DATA_RX_ACK: begin
          if (scl_falling_edge) begin
            if (!r_ack_driven) begin
              // Drive Data ACK (SDA low) for the 9th SCL pulse
              r_sda_output_enable <= 1'b1;
              r_sda_output_bit <= 1'b0;
              r_ack_driven <= 1'b1;
            end else begin
              // Release SDA after Data ACK clock
              r_ack_driven <= 1'b0;
              r_sda_output_enable <= 1'b0;
              if (byte_index == SAFE_BYTES) begin
                current_state <= STATE_WAIT_STOP;
              end else begin
                current_state <= STATE_DATA_RX;
              end
            end
          end
        end

        STATE_DATA_TX: begin
          // Master Read: shift out data bits MSB-first on SCL falling edges
          if (scl_falling_edge) begin
            if (r_bit_count == 4'd7) begin
              // All 8 bits of current byte clocked out; release SDA for Master ACK/NACK
              r_sda_output_enable <= 1'b0;
              r_bit_count <= 4'd0;
              byte_index <= byte_index + 1'b1;
              r_master_ack <= 1'b0;
              current_state <= STATE_DATA_TX_ACK;
            end else begin
              r_sda_output_bit <= r_tx_buffer[(TOTAL_DATA_BITS-1)-r_tx_bit_count];
              r_tx_bit_count <= r_tx_bit_count + 1'b1;
              r_bit_count <= r_bit_count + 1'b1;
            end
          end
        end

        STATE_DATA_TX_ACK: begin
          if (scl_rising_edge) begin
            // Sample Master ACK (0) or NACK (1) on 9th SCL rising edge
            r_master_ack <= (sync_sda == 1'b0);
          end else if (scl_falling_edge) begin
            if (r_master_ack && (byte_index < SAFE_BYTES)) begin
              // Master ACKed and more bytes remain: drive MSB of next byte
              r_sda_output_enable <= 1'b1;
              r_sda_output_bit <= r_tx_buffer[(TOTAL_DATA_BITS-1)-r_tx_bit_count];
              r_tx_bit_count <= r_tx_bit_count + 1'b1;
              r_bit_count <= 4'd0;
              current_state <= STATE_DATA_TX;
            end else begin
              // Master NACKed or all bytes sent: release SDA and wait for STOP/Sr
              r_sda_output_enable <= 1'b0;
              current_state <= STATE_WAIT_STOP;
            end
          end
        end

        STATE_WAIT_STOP: begin
          // Wait passively with SDA released until STOP or Repeated START
          r_sda_output_enable <= 1'b0;
        end

        default: current_state <= STATE_IDLE;
      endcase
    end
  end

  assign slave_busy = r_slave_busy;
  assign read_write_mode = r_rw_operation;
  assign transaction_success = r_transaction_success;
  assign rx_data = r_rx_buffer;
  assign byte_number = byte_index;

  // Synchronize asynchronous external I2C signals into the system clock domain
  sync_cdc u_sync_cdc_scl (
      .clk(clk),
      .areset(areset),
      .sig_in(scl),
      .sig_out(sync_scl)
  );

  sync_cdc u_sync_cdc_sda (
      .clk(clk),
      .areset(areset),
      .sig_in(sda),
      .sig_out(sync_sda)
  );

  // Detect rising and falling edges of SCL
  edge_detector u_edge_detector_scl (
      .clk(clk),
      .sig_in(sync_scl),
      .rising_edge(scl_rising_edge),
      .falling_edge(scl_falling_edge),
      .any_edge()
  );

  // Detect rising and falling edges of SDA
  edge_detector u_edge_detector_sda (
      .clk(clk),
      .sig_in(sync_sda),
      .rising_edge(sda_rising_edge),
      .falling_edge(sda_falling_edge),
      .any_edge()
  );

endmodule
