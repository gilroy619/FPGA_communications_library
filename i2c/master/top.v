// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : I2C Master
// Module      : top
//
// Description:
// Demonstrates a parameterized I2C Master on the TinyFPGA BX development
// board. Periodically (every 5 seconds), writes a 2-byte word (16'hAF0F) to
// an external I2C slave at 7-bit address 7'h55, then performs a read
// transaction to retrieve 2 bytes.
//
// When the received payload matches the transmitted payload (16'hAF0F), the
// onboard LED illuminates for 1 second (1s ON / 4s OFF) to indicate a
// successful transfer.
//
//==============================================================================
module top (
    input  clk_16mhz,
    output onboard_led,
    inout  i2c_scl,
    inout  i2c_sda,
    output usb_pullup
);

  // Control and status signals
  reg  i2c_start = 1'b0;
  reg  i2c_read_write = 1'b0;
  wire master_busy;
  wire transaction_success;

  // LED indicator register
  reg  led_reg = 1'b0;
  assign onboard_led = led_reg;

  // Periodic 1-second tick and pacing parameters (5s period, 1s LED pulse)
  wire tick_1s;
  localparam PERIOD_SECS = 5;  // Run a transaction every 5 seconds
  localparam LED_ON_SECS = 1;  // Keep LED on for 1 second after a passing loopback
  localparam SEC_COUNT_WIDTH = (PERIOD_SECS <= 1) ? 1 : $clog2(PERIOD_SECS);

  // Start at PERIOD_SECS - 1 so the first transaction fires on the first tick
  reg [SEC_COUNT_WIDTH-1:0] sec_count = PERIOD_SECS - 1;

  // Number of bytes per transaction
  localparam NO_OF_BYTES = 2;

  // Test payload (8'hA5 for 1-byte, 16'hAF0F for 2-bytes)
  localparam [(8*NO_OF_BYTES)-1:0] TEST_PAYLOAD = (NO_OF_BYTES == 1) ? 8'hA5 : 16'hAF0F;
  wire [(8*NO_OF_BYTES)-1:0] rx_payload;

  // FSM states for write-then-read loopback sequencing
  localparam STATE_IDLE         = 2'd0,
             STATE_TRANSMISSION = 2'd1,
             STATE_RECEPTION    = 2'd2,
             STATE_WAIT         = 2'd3;

  reg [1:0] current_state = STATE_IDLE;

  always @(posedge clk_16mhz) begin
    case (current_state)
      STATE_IDLE: begin
        i2c_start <= 1'b0;
        i2c_read_write <= 1'b0;
        if (tick_1s && !master_busy) begin
          if (sec_count == PERIOD_SECS - 1) begin
            i2c_start <= 1'b1;
            led_reg <= 1'b0;  // Ensure LED is cleared at start of transfer
            sec_count <= {SEC_COUNT_WIDTH{1'b0}};
            current_state <= STATE_TRANSMISSION;
          end else begin
            if (sec_count == LED_ON_SECS - 1) begin
              led_reg <= 1'b0;  // Turn LED off after visible hold duration
            end
            sec_count <= sec_count + 1'b1;
          end
        end
      end

      STATE_TRANSMISSION: begin
        i2c_start <= 1'b0;  // Single-cycle trigger pulse
        current_state <= STATE_WAIT;
      end

      STATE_RECEPTION: begin
        i2c_start <= 1'b0;  // Single-cycle trigger pulse
        current_state <= STATE_WAIT;
      end

      STATE_WAIT: begin
        if (!master_busy) begin
          if (transaction_success && (i2c_read_write == 1'b0)) begin
            // Write succeeded
            i2c_read_write <= 1'b1;
            i2c_start <= 1'b1;
            current_state <= STATE_RECEPTION;
          end else if (transaction_success && (i2c_read_write == 1'b1)) begin
            // Read succeeded. Illuminate LED if received payload matches transmitted word
            if (rx_payload == TEST_PAYLOAD) begin
              led_reg <= 1'b1;
            end
            current_state <= STATE_IDLE;
          end else begin
            current_state <= STATE_IDLE;
          end
        end
      end

      default: current_state <= STATE_IDLE;
    endcase
  end

  // Instantiate I2C Master
  i2c_master #(
      .CLK_FREQ_HZ(16_000_000),  // 16 MHz onboard oscillator
      .SPEED_MODE(0),  // Speed Modes: 0 = Sm, 1 = Fm, 2 = Fm+
      .NO_OF_DATA_BYTES(NO_OF_BYTES),  // 1 for tb single-byte, 2 for hardware demo
      .SLAVE_ADDRESS(7'h55)  // 7-bit I2C slave address
  ) u_i2c_master (
      .clk(clk_16mhz),
      .areset(1'b0),
      .i2c_start(i2c_start),
      .i2c_read_write(i2c_read_write),
      .master_busy(master_busy),
      .transaction_success(transaction_success),
      .scl(i2c_scl),
      .sda(i2c_sda),
      .tx_data(TEST_PAYLOAD),
      .rx_data(rx_payload),
      .byte_number()
  );

  // Generate a 1-second tick for pacing transactions and LED blink duration
  clk_tick_gen #(
      .TICK_COUNT(16_000_000)  // For tb, use 2. For 1s, use 16_000_000
  ) u_clk_tick_1s (
      .clk(clk_16mhz),
      .areset(1'b0),
      .tick(tick_1s)
  );

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
