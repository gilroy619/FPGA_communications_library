// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top_tb.v
// Project     : FPGA Communications Library
// Example     : SPI Master
// Module      : top_tb
//
// Description:
// Simple testbench to demonstrate SPI transmission and
// verify the outgoing waveform (spi_cs, sclk, spi_mosi) in GTKWave.
//
//==============================================================================
`timescale 1ns / 1ps  // unit time / precision
module top_tb ();
  // Inputs
  reg  tb_in_clk;
  wire tb_spi_miso;

  // Outputs
  wire tb_onboard_led;
  wire tb_spi_cs;
  wire tb_sclk;
  wire tb_spi_mosi;
  wire tb_usb_pullup;

  // Simulation duration (ns)
  localparam integer DURATION = 30000;

  // Loopback connection: route MOSI back to MISO
  assign tb_spi_miso = tb_spi_mosi;

  // Device Under Test (DUT) instantiation
  top DUT (
      .clk_16mhz  (tb_in_clk),
      .onboard_led(tb_onboard_led),
      .spi_cs     (tb_spi_cs),
      .sclk       (tb_sclk),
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

  // Initialize DUT inputs and conduct tests
  initial begin
    tb_in_clk = 1'b0;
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
