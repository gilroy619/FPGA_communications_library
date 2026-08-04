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
  reg  tb_in_clk;
  reg  tb_in_areset;

  // Outputs
  wire tb_out_clock;

  // Simulation duration (ns)
  localparam integer DURATION = 10000;

  // Device Under Test (DUT)
  clock_divider_legacy #(
      .CLOCK_WIDTH(4),
      .CLOCK_COUNT(8 - 1)
  ) dut (
      .clk(tb_in_clk),
      .areset(tb_in_areset),
      .clk_out(tb_out_clock)
  );

  // Clock Generation: 16 MHz Target Frequency
  // Period = 1 / 16MHz = 62.5ns
  // Toggle half-period = 62.5ns / 2 = 32.5ns
  always begin
    #31.25
        tb_in_clk = ~tb_in_clk;
  end

  // Initialize clock and asynchronous reset
  initial begin
    tb_in_clk = 1'b0;
    tb_in_areset = 1'b0;
    #10 tb_in_areset = 1'b1;
    #1 tb_in_areset = 1'b0;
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
