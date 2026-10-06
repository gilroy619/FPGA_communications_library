// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : SPI Slave
// Module      : top
//
// Description:
// Demonstrates a parameterized SPI Slave on the TinyFPGA BX development board.
// Communicates with an external SPI master (e.g. ESP32), transmitting a test
// payload on MISO while receiving data from the master on MOSI.
//
// When the received payload matches TEST_PAYLOAD (16'hAF0F for 2-byte hardware
// demo, or 8'hA5 for 1-byte simulation), the onboard LED (pin B3) illuminates.
//
//==============================================================================
module top (
    input  clk_16mhz,
    output onboard_led,
    input  spi_cs,
    input  sclk,
    input  spi_mosi,
    output spi_miso,
    output usb_pullup
);

  // Control and status signals
  wire slave_busy;
  wire tx_done;
  wire rx_done;

  // LED indicator register
  reg  led_reg = 1'b0;
  assign onboard_led = led_reg;

  // Number of bytes per transaction (For tb single-byte, use 1. For hardware demo, use 2)
  localparam NO_OF_BYTES = 2;

  // Test payload (8'hA5 for 1-byte tb, 16'hAF0F for 2-byte hardware demo)
  localparam [(8*NO_OF_BYTES)-1:0] TEST_PAYLOAD = (NO_OF_BYTES == 1) ? 8'hA5 : 16'hAF0F;
  wire [(8*NO_OF_BYTES)-1:0] rx_payload;

  // FSM states for message sequencing
  localparam STATE_IDLE = 2'd0, STATE_TRANSACT = 2'd1, STATE_WAIT = 2'd2;
  reg [1:0] current_state = STATE_IDLE;

  always @(posedge clk_16mhz) begin
    case (current_state)
      STATE_IDLE: begin
        if (slave_busy) begin
          led_reg <= 1'b0;  // Clear LED at start of new transfer
          current_state <= STATE_TRANSACT;
        end
      end

      STATE_TRANSACT: begin
        if (!slave_busy) begin
          current_state <= STATE_WAIT;
        end
      end

      STATE_WAIT: begin
        // Illuminate LED if received payload matches expected word
        if (rx_payload == TEST_PAYLOAD) begin
          led_reg <= 1'b1;
        end
        current_state <= STATE_IDLE;
      end

      default: current_state <= STATE_IDLE;
    endcase
  end

  // Instantiate SPI Slave
  spi_slave #(
      .SPI_MODE(0),  // SPI Mode: 0, 1, 2, or 3
      .NO_OF_BYTES(NO_OF_BYTES)  // 1 for tb single-byte, 2 for hardware demo
  ) u_spi_slave (
      .clk(clk_16mhz),
      .areset(1'b0),
      .slave_busy(slave_busy),
      .cs(spi_cs),
      .sclk(sclk),
      .mosi(spi_mosi),
      .miso(spi_miso),
      .rx_data(rx_payload),
      .rx_done(rx_done),
      .tx_data(TEST_PAYLOAD),
      .tx_done(tx_done),
      .byte_number()
  );

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
