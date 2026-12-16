// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : SPI Master
// Module      : top
//
// Description:
// Demonstrates a parameterized SPI Master on the TinyFPGA BX development
// board. Transmits a 2-byte word (16'hAF0F) periodically every 5 seconds.
//
// In a loopback test (connecting spi_mosi pin J1 directly to spi_miso pin H2,
// or via an external SPI slave), the onboard LED (pin B3) illuminates when
// the received 2-byte payload matches the transmitted data (16'hAF0F).
//
//==============================================================================
module top (
    input  clk_16mhz,
    output onboard_led,
    output spi_cs,
    output sclk,
    output spi_mosi,
    input  spi_miso,
    output usb_pullup
);

  // Control and status signals
  reg  spi_start = 1'b0;
  wire master_busy;
  wire tx_done;
  wire rx_done;

  // LED indicator register
  reg  led_reg = 1'b0;
  assign onboard_led = led_reg;

  // Periodic 5-second transmission trigger
  wire tick_start_msg_tx;

  // Number of bytes per transaction (For tb single-byte, use 1. For hardware demo, use 2)
  localparam NO_OF_BYTES = 2;

  // Test payload (8'hA5 for 1-byte tb, 16'hAF0F for 2-byte hardware demo)
  localparam [(8*NO_OF_BYTES)-1:0] TEST_PAYLOAD = (NO_OF_BYTES == 1) ? 8'hA5 : 16'hAF0F;
  wire [(8*NO_OF_BYTES)-1:0] rx_payload;

  // FSM states for message sequencing
  localparam STATE_IDLE = 2'd0, STATE_TRANSFER = 2'd1, STATE_WAIT = 2'd2;

  reg [1:0] current_state = STATE_IDLE;

  always @(posedge clk_16mhz) begin
    case (current_state)
      STATE_IDLE: begin
        spi_start <= 1'b0;
        if (tick_start_msg_tx && !master_busy) begin
          spi_start <= 1'b1;
          led_reg <= 1'b0;  // Clear LED at start of transfer
          current_state <= STATE_TRANSFER;
        end
      end

      STATE_TRANSFER: begin
        spi_start <= 1'b0;  // Single-cycle trigger pulse
        current_state <= STATE_WAIT;
      end

      STATE_WAIT: begin
        if (!master_busy) begin
          // Illuminate LED if received loopback matches transmitted word
          if (rx_payload == TEST_PAYLOAD) begin
            led_reg <= 1'b1;
          end
          current_state <= STATE_IDLE;
        end
      end

      default: current_state <= STATE_IDLE;
    endcase
  end

  // Instantiate SPI Master
  spi_master #(
      .SPI_MODE(0),  // SPI Mode: 0, 1, 2, or 3
      .NO_OF_BYTES(NO_OF_BYTES),  // 1 for tb single-byte, 2 for hardware demo
      .TICK_COUNT(16)  // 1 MHz SCLK from 16 MHz reference clock
  ) u_spi_master (
      .clk(clk_16mhz),
      .areset(1'b0),
      .spi_start(spi_start),
      .master_busy(master_busy),
      .cs(spi_cs),
      .sclk(sclk),
      .mosi(spi_mosi),
      .miso(spi_miso),
      .tx_data(TEST_PAYLOAD),
      .tx_done(tx_done),
      .rx_data(rx_payload),
      .rx_done(rx_done),
      .byte_number()
  );

  // Generate a tick every 5 seconds to trigger transmission
  clk_tick_gen #(
      .TICK_COUNT(80_000_000)  // For tb, use 2. For 5s, use 80_000_000
  ) u_clk_tick_5s (
      .clk   (clk_16mhz),
      .areset(1'b0),
      .tick  (tick_start_msg_tx)
  );

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
