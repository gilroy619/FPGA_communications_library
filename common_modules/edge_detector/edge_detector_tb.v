// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : edge_detector_tb.v
// Project     : FPGA Communications Libr// Example     : Edge Detector
// Module      : edge_detector_tb
//
// Description:
// Testbench to verify rising, falling, and any edge detection strobes.
//
//==============================================================================
`timescale 1ns / 1ps  // Unit time / Precision
module edge_detector_tb ();

  // Inputs
  reg  tb_in_clk;
  reg  tb_sig_in;

  // Outputs
  wire tb_rising_edge;
  wire tb_falling_edge;
  wire tb_any_edge;

  // Simulation duration (ns)
  localparam integer DURATION = 2000;

  // Device Under Test (DUT) instantiation
  edge_detector DUT (
      .clk         (tb_in_clk),
      .sig_in      (tb_sig_in),
      .rising_edge (tb_rising_edge),
      .falling_edge(tb_falling_edge),
      .any_edge    (tb_any_edge)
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
    tb_sig_in = 1'b0;

    // Wait 2 clock cycles for initial state stabilization
    #(2 * 62.5);

    // Test - 1: Rising Edge Detection
    @(posedge tb_in_clk);
    #5 tb_sig_in = 1'b1;  // Transition to high shortly after clock edge
    #10;

    // Next rising edge: sig_d1 captures 1, edge outputs must return to 0
    @(posedge tb_in_clk);
    #10;

    // Test - 2: Steady High State (No false triggers)
    repeat (3) @(posedge tb_in_clk);
    #10;

    // Test - 3: Falling Edge Detection
    @(posedge tb_in_clk);
    #5 tb_sig_in = 1'b0;  // Transition to low shortly after clock edge
    #10;

    // Next rising edge: sig_d1 captures 0, edge outputs must return to 0
    @(posedge tb_in_clk);
    #10;

    // Test 4: Steady Low State (No false triggers)
    repeat (3) @(posedge tb_in_clk);
    #10;
    #(2 * 62.5);
  end

  // Run simulation and generate VCD waveform file
  initial begin
    // Create simulation value change dump output file
    $dumpfile("edge_detector_tb.vcd");
    // 0 = Watch all variables in DUT and testbench
    $dumpvars(0, edge_detector_tb);

    #(DURATION)  // Wait for duration
    $display(
        "Finished"
    );
    $finish;
  end

endmodule
