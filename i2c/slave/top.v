// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : I2C Slave
// Module      : top
//
// Description:
// Demonstrates a parameterized I2C Slave on the TinyFPGA BX development board.
// Listens at 7-bit address 7'h55 for a 2-byte write transaction from an
// external I2C master (e.g. ESP32 or another TinyFPGA BX), stores the received
// 2-byte payload, and sends the stored bytes back when the master issues a
// subsequent read transaction.
//
// The onboard LED (pin B3) illuminates for 1 second upon each successful write
// or read transaction so bus activity is clearly visible on hardware.
//
//==============================================================================
module top (
    input  clk_16mhz,
    output onboard_led,
    input  i2c_scl,
    inout  i2c_sda,
    output usb_pullup
);

  // Control and status signals
  wire slave_busy;
  wire read_write_mode;
  wire transaction_success;

  // LED indicator register and 1-second hold tick
  reg  led_reg = 1'b0;
  wire tick_1s;
  wire led_timer_reset = ~led_reg;
  assign onboard_led = led_reg;

  // Number of bytes per transaction (1 for single-byte tb, 2 for hardware demo)
  localparam NO_OF_BYTES = 2;

  // Received payload and stored echo buffer
  wire [(8*NO_OF_BYTES)-1:0] rx_payload;
  reg  [(8*NO_OF_BYTES)-1:0] stored_data = {(8 * NO_OF_BYTES) {1'b0}};

  // FSM states for slave transaction handling
  localparam STATE_IDLE = 2'd0, STATE_TRANSACT = 2'd1, STATE_WAIT = 2'd2;

  reg [1:0] current_state = STATE_IDLE;

  always @(posedge clk_16mhz) begin
    if (led_reg && tick_1s) begin
      led_reg <= 1'b0;  // Clear LED after 1-second hold duration
    end

    case (current_state)
      STATE_IDLE: begin
        if (slave_busy) begin
          current_state <= STATE_TRANSACT;
        end
      end

      STATE_TRANSACT: begin
        if (!slave_busy) begin
          current_state <= STATE_WAIT;
        end
      end

      STATE_WAIT: begin
        if (transaction_success) begin
          if (read_write_mode == 1'b0) begin
            // Master write completed: latch received bytes to echo back on read
            stored_data <= rx_payload;
          end
          led_reg <= 1'b1;  // Illuminate LED for visible transfer confirmation
        end
        current_state <= STATE_IDLE;
      end

      default: current_state <= STATE_IDLE;
    endcase
  end

  // Instantiate I2C Slave
  i2c_slave #(
      .NO_OF_DATA_BYTES(NO_OF_BYTES),  // 1 for single-byte tb, 2 for hardware demo
      .SLAVE_ADDRESS(7'h55)  // 7-bit I2C slave address
  ) u_i2c_slave (
      .clk(clk_16mhz),
      .areset(1'b0),
      .slave_busy(slave_busy),
      .read_write_mode(read_write_mode),
      .transaction_success(transaction_success),
      .scl(i2c_scl),
      .sda(i2c_sda),
      .tx_data(stored_data),
      .rx_data(rx_payload),
      .byte_number()
  );

  // Generate a 1-second pulse to hold the LED visibly on after each transfer
  clk_tick_gen #(
      .TICK_COUNT(16_000_000)  // For tb, use 200. For 1s, use 16_000_000
  ) u_clk_tick_1s (
      .clk(clk_16mhz),
      .areset(led_timer_reset),
      .tick(tick_1s)
  );

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
