// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top_tb.v
// Project     : FPGA Communications Library
// Example     : UART Transmitter
// Module      : top_tb
//
// Description:
// Simple, beginner-friendly testbench to demonstrate UART transmission of
// serial characters and verify the waveform in GTKWave.
//
//==============================================================================
`timescale 1ns / 1ps //unit time / precision
module top_tb ();
  // Inputs
  reg tb_in_clk;

  // Outputs
  wire tb_uart_tx_pin;
  wire tb_usb_pullup;

  // Simulation duration (ns)
  localparam integer DURATION = 540000;

  // Device Under Test (DUT) instantiation
  top DUT (.clk_16mhz(tb_in_clk),
           .uart_tx_pin(tb_uart_tx_pin),
           .usb_pullup(tb_usb_pullup));

  // Clock Generation: 16 MHz Target Frequency
  // Period = 1 / 16MHz = 62.5ns
  // Toggle half-period = 62.5ns / 2 = 31.25ns
  always begin
    #31.25 tb_in_clk = ~tb_in_clk;
  end

  // Initialize DUT inputs and conduct tests
  initial begin
    tb_in_clk   = 1'b0;
  end

  // Run simulation and generate VCD waveform file
  initial begin
    // Create simulation value change dump output file
    $dumpfile("top_tb.vcd");
    // 0 = Watch all variables here and in all inherited modules (all layers). 1 = 1 layer deep. 2 = 2 layers deep
    $dumpvars(0, top_tb);

    #(DURATION)  // Wait for duration
    $display(
        "Finished"
    );
    $finish;
  end

endmodule
