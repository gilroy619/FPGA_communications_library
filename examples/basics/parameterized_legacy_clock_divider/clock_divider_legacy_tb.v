// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : clock_divider_legacy_tb.v
// Project     : FPGA Communications Library
// Example     : Parameterized Legacy Clock Divider
// Module      : top
//
// Description:
// Testbench for the parameterized legacy clock divider.
//
// Note: This example demonstrates a simple clock-divider approach that
// generates a new clock. While suitable for learning, generating derived
// clocks in FPGA fabric is generally discouraged for larger designs. A later
// example demonstrates the preferred clock-enable (tick) technique.
//
//==============================================================================
`timescale 1ns / 1ps //unit time / precision
module clock_divider_legacy_tb ();
  // Inputs
  reg  clk;
  reg  areset;

  // Outputs
  wire clk_out;

  // Simulation duration (ns)
  localparam integer DURATION = 10000;

  // Device Under Test (DUT)
  clock_divider_legacy #(
      .CLOCK_WIDTH(4),
      .CLOCK_COUNT(8 - 1)
  ) dut (
      .clk(clk),
      .areset(areset),
      .clk_out(clk_out)
  );

  // Clock Generation: Toggle every 31.25ns.
  // Full Clock Period = 2 * 31.25ns = 62.5ns
  // Target Frequency  = 1 / 62.5ns = 16 MHz
  always begin
    #31.25
        clk = ~clk;
  end

  // Initialize clock and asynchronous reset
  initial begin
    clk = 1'b0;
    areset = 1'b0;
    #10 areset = 1'b1;
    #1 areset = 1'b0;
  end

  // Run simulation and generate VCD waveform file
  initial begin
    // Create simulation value change dump output file
    $dumpfile("clock_divider_legacy_tb.vcd");
    // 0 = Watch all variables here and in all inherited modules (all layers). 1 = 1 layer deep. 2 = 2 layers deep
    $dumpvars(0, clock_divider_legacy_tb);

    #(DURATION)  // Wait for duration
    $display(
        "Finished"
    );
    $finish;
  end

endmodule
