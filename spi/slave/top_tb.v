// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top_tb.v
// Project     : FPGA Communications Library
// Example     : SPI Slave
// Module      : top_tb
//
// Description:
// Simple, beginner-friendly testbench to demonstrate SPI Slave reception and
// transmission, and verify waveforms (spi_cs, sclk, spi_mosi, spi_miso) in
// GTKWave.
//
// Simulates an external master transmitting 1 byte (8'hA5) to the SPI Slave.
//
//==============================================================================
`timescale 1ns / 1ps  // unit time / precision
module top_tb ();
  // Inputs
  reg  tb_in_clk;
  reg  tb_spi_cs;
  reg  tb_in_sclk;
  reg  tb_spi_mosi;

  // Outputs
  wire tb_onboard_led;
  wire tb_spi_miso;
  wire tb_usb_pullup;

  // Simulation duration (ns)
  localparam integer DURATION = 30000;

  // Configured SPI Mode matching top.v (0, 1, 2, or 3)
  localparam integer SPI_MODE = 0;
  localparam CLOCK_POLARITY = (SPI_MODE == 2) || (SPI_MODE == 3);
  localparam CLOCK_PHASE = (SPI_MODE == 1) || (SPI_MODE == 3);

  // 8-bit test byte to send to slave (8'hA5 = 8'b10100101)
  localparam [7:0] TB_DATA = 8'hA5;

  // Device Under Test (DUT) instantiation
  top DUT (
      .clk_16mhz  (tb_in_clk),
      .onboard_led(tb_onboard_led),
      .spi_cs     (tb_spi_cs),
      .sclk       (tb_in_sclk),
      .spi_mosi   (tb_spi_mosi),
      .spi_miso   (tb_spi_miso),
      .usb_pullup (tb_usb_pullup)
  );

  // Clock Generation: 16 MHz Target Frequency
  // Period = 1 / 16MHz = 62.5ns
  // Toggle half-period = 62.5ns / 2 = 31.25ns
  always begin
    #31.25 tb_in_clk = ~tb_in_clk;
  end

  integer i;

  // Initialize DUT inputs and conduct tests
  initial begin
    tb_in_clk   = 1'b0;
    tb_spi_cs   = 1'b1;
    tb_in_sclk  = CLOCK_POLARITY;
    tb_spi_mosi = 1'b0;

    // Initial wait before master transaction
    #500;

    // Assert CS active low
    tb_spi_cs = 1'b0;

    if (CLOCK_PHASE == 1'b0) begin
      // CPHA = 0: MSB driven before first clock edge
      // SCLK leading edge samples data, trailing edge shifts next bit
      for (i = 7; i >= 0; i = i - 1) begin
        tb_spi_mosi = TB_DATA[i];
        #500 tb_in_sclk = ~CLOCK_POLARITY;  // Leading edge (sample)
        #500 tb_in_sclk = CLOCK_POLARITY;  // Trailing edge (shift)
      end
    end else begin
      // CPHA = 1: SCLK leading edge shifts data, trailing edge samples data
      for (i = 7; i >= 0; i = i - 1) begin
        #500 tb_in_sclk = ~CLOCK_POLARITY;  // Leading edge (shift)
        tb_spi_mosi = TB_DATA[i];
        #500 tb_in_sclk = CLOCK_POLARITY;  // Trailing edge (sample)
      end
    end

    // Hold SCLK idle and deassert CS
    #500;
    tb_spi_cs   = 1'b1;
    tb_spi_mosi = 1'b0;
  end

  // Run simulation and generate VCD waveform file
  initial begin
    // Create simulation value change dump output file
    $dumpfile("top_tb.vcd");
    // 0 = Watch all variables here and in all inherited modules (all layers)
    $dumpvars(0, top_tb);

    #(DURATION)  // Wait for duration
    $display(
        "Finished"
    );
    $finish;
  end

endmodule
