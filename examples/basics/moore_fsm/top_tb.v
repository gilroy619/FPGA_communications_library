// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top_tb.v
// Project     : FPGA Communications Library
// Example     : Moore Finite State Machine
// Module      : top_tb
//
// Description:
// Demonstrates the testbench for a 4-bit up counter that counts from 0 to 15
// implemented as a Moore Finite State Machine (FSM) and using a parameterized
// legacy clock divider module.
//
// Note: This example uses a simple clock-divider approach that
// generates a new clock. While suitable for learning, generating derived
// clocks in FPGA fabric is generally discouraged for larger designs. A later
// example demonstrates the preferred clock-enable (tick) technique.
//
//==============================================================================
`timescale 1ns / 1ps //unit time / precision
module top_tb ();
  // Inputs
  reg  in_clk;
  reg  in_areset_n;
  reg in_start_counting_n;

  // Outputs
  wire [3:0] out_led_count;
  wire out_led_done;

  // Simulation duration (ns)
  localparam integer DURATION = 10000;

  // Device Under Test (DUT)
  top dut(
      .clk_16mhz(in_clk),
      .btn_areset_n(in_areset_n),
      .btn_start_counting_n(in_start_counting_n),
      .led_count(out_led_count),
      .led_done(out_led_done)
  );

  // Clock Generation: Toggle every 31.25ns.
  // Full Clock Period = 2 * 31.25ns = 62.5ns
  // Target Frequency  = 1 / 62.5ns = 16 MHz
  always begin
    #31.25
        in_clk = ~in_clk;
  end

  // Initialize DUT inputs
  initial begin
    in_clk = 1'b0;
    in_areset_n = 1'b1;
    in_start_counting_n = 1'b1;

    // Simulate button presses
    #10 in_areset_n = 1'b0;
    #1 in_areset_n = 1'b1;
    #5 in_start_counting_n = 1'b0;
    #200 in_start_counting_n = 1'b1;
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
