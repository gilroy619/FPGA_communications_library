// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : memory_tb.v
// Project     : FPGA Communications Library
// Example     : Memory
// Module      : memory_tb
//
// Description:
// Testbench to attempt different reads and writes to the memory.
//
//==============================================================================
`timescale 1ns / 1ps //unit time / precision
module memory_tb ();
  // Inputs
  reg tb_in_clk;
  reg tb_w_en;
  reg tb_r_en;
  reg [3:0] tb_w_addr;
  reg [3:0] tb_r_addr;
  reg [7:0] tb_w_data;

  // Outputs
  wire [7:0] tb_r_data;

  // Variable for memory address location loop
  integer mem_addr_count;

  // Simulation duration (ns)
  localparam integer DURATION = 10000;

  // Device Under Test (DUT) instantiation
  memory #(
      .INIT_FILE("mem_init.txt")
  ) DUT (
      .clk(tb_in_clk),
      .w_en(tb_w_en),
      .r_en(tb_r_en),
      .w_addr(tb_w_addr),
      .r_addr(tb_r_addr),
      .w_data(tb_w_data),
      .r_data(tb_r_data)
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
    tb_w_en   = 0;
    tb_r_en   = 0;
    tb_w_addr = 0;
    tb_r_addr = 0;
    tb_w_data = 0;

    // Test - 1: Sequentially read all slots to verify INIT_FILE array injection (Will be garbage if init file is not used)
    for (mem_addr_count = 0; mem_addr_count < 16; mem_addr_count = mem_addr_count + 1) begin
      #(2 * 31.25) // Delay 62.5ns (Exactly 1 Clock Cycle)
      tb_r_addr = mem_addr_count;
      tb_r_en = 1;

      #(2 * 31.25) // Hold for 1 Clock Cycle to latch output register
      tb_r_addr = 0;
      tb_r_en = 0;
    end

    // Test - 2: Write payload to address 0x0f and read back
    #(2 * 31.25)
    tb_w_addr = 'h0f;
    tb_w_data = 'hA5;
    tb_w_en   = 1;

    #(2 * 31.25) // Deassert write pins after 1 clock cycle
    tb_w_addr = 0;
    tb_w_data = 0;
    tb_w_en   = 0;

    #(2 * 31.25) // Request to read from target address
    tb_r_addr = 'h0f;
    tb_r_en = 1;

    #(2 * 31.25)
    tb_r_addr = 0;
    tb_r_en = 0;
  end

  // Run simulation and generate VCD waveform file
  initial begin
    // Create simulation value change dump output file
    $dumpfile("memory_tb.vcd");
    // 0 = Watch all variables here and in all inherited modules (all layers). 1 = 1 layer deep. 2 = 2 layers deep
    $dumpvars(0, memory_tb);

    #(DURATION)  // Wait for duration
    $display(
        "Finished"
    );
    $finish;
  end

endmodule
