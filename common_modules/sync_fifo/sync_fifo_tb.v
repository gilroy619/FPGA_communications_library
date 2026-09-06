// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : sync_fifo_tb.v
// Project     : FPGA Communications Library
// Example     : Synchronized FIFO Queue
// Module      : sync_fifo_tb
//
// Description:
// Testbench to attempt different reads and writes to the FIFO queue.
//
//==============================================================================
`timescale 1ns / 1ps //unit time / precision
module sync_fifo_tb ();
  // Inputs
  reg tb_in_clk;
  reg tb_reset;
  reg tb_w_en;
  reg tb_r_en;
  reg [7:0] tb_d_in;

  // Outputs
  wire [7:0] tb_d_out;
  wire tb_queue_full;
  wire tb_queue_empty;

  // Simulation duration (ns)
  localparam integer DURATION = 10000;

  // Device Under Test (DUT) instantiation
  sync_fifo #(
    .DATA_WIDTH(8),
    .ADDR_WIDTH(1)
  ) DUT (
    .clk(tb_in_clk),
    .reset(tb_reset),
    .w_en(tb_w_en),
    .r_en(tb_r_en),
    .d_in(tb_d_in),
    .d_out(tb_d_out),
    .queue_full(tb_queue_full),
    .queue_empty(tb_queue_empty)
  );

  // Clock Generation: 16 MHz Target Frequency
  // Period = 1 / 16MHz = 62.5ns
  // Toggle half-period = 62.5ns / 2 = 31.25ns
  always begin
    #31.25
        tb_in_clk = ~tb_in_clk;
  end

  // Initialize DUT inputs and conduct tests
  initial begin
    tb_in_clk = 1'b0;
    tb_reset = 0;
    tb_w_en = 0;
    tb_r_en = 0;
    tb_d_in = 0;

    #(2 * 31.25) // Delay 62.5ns (Exactly 1 Clock Cycle)
    tb_reset = 1;

    #(2 * 31.25) // Hold for 1 Clock Cycle to latch output register
    tb_reset = 0;

    #(2 * 31.25)
    tb_w_en = 1;
    tb_d_in = 'hA5;

    #(2 * 31.25)
    tb_d_in = 'h05;

    #(2 * 31.25)
    tb_d_in = 'hF5;

    #(2 * 31.25)
    tb_d_in = 0;
    tb_w_en = 0;

    #(2 * 31.25)
    tb_r_en = 1;

    #(2 * 31.25)

    #(2 * 31.25)

    #(2 * 31.25)
    tb_r_en = 0;

    #(2 * 31.25)
    tb_w_en = 1;
    tb_d_in = 'h1A;

    #(2 * 31.25)
    tb_w_en = 0;
    tb_r_en = 1;

    #(2 * 31.25)
    tb_r_en = 0;
  end

  // Run simulation and generate VCD waveform file
  initial begin
    // Create simulation value change dump output file
    $dumpfile("sync_fifo_tb.vcd");
    // 0 = Watch all variables here and in all inherited modules (all layers). 1 = 1 layer deep. 2 = 2 layers deep
    $dumpvars(0, sync_fifo_tb);

    #(DURATION)  // Wait for duration
    $display(
        "Finished"
    );
    $finish;
  end

endmodule
