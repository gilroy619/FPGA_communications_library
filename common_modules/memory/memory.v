// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : memory.v
// Project     : FPGA Communications Library
// Example     : Memory
// Module      : memory
//
// Description:
// Provides a reusable parameterized memory (RAM) module.
//
//==============================================================================
module memory #(
    parameter INIT_FILE = "",
    parameter integer DATA_WIDTH = 8,
    parameter integer ADDR_WIDTH = 4
) (
    input clk,
    input w_en,
    input r_en,
    input [ADDR_WIDTH-1:0] w_addr,
    input [ADDR_WIDTH-1:0] r_addr,
    input [DATA_WIDTH-1:0] w_data,
    output reg [DATA_WIDTH-1:0] r_data
);

  // Declare RAM array. Dynamically sized by parameters.
  localparam integer MEM_DEPTH = 1 << ADDR_WIDTH;
  reg [DATA_WIDTH-1:0] mem[0:MEM_DEPTH-1];

  // Synchronous Write and Read blocks
  always @(posedge clk) begin
    if (w_en == 1'b1) begin
      mem[w_addr] <= w_data;
    end

    if (r_en == 1'b1) begin
      r_data <= mem[r_addr];
    end
  end

  // File-based RAM initialization (Expects Hex entries, one per line)
  initial
    if (INIT_FILE) begin
      $readmemh(INIT_FILE, mem);
    end
endmodule
