// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : sync_fifo.v
// Project     : FPGA Communications Library
// Example     : Synchronized FIFO Queue
// Module      : sync_fifo
//
// Description:
// Provides a reusable parameterized First-in First-out queue.
//
//==============================================================================
module sync_fifo #(
    parameter integer DATA_WIDTH = 8,
    parameter integer ADDR_WIDTH = 4   // Depth = 2^4 = 16
) (
    input clk,
    input reset,
    input w_en,
    input r_en,
    input [DATA_WIDTH-1:0] d_in,
    output reg [DATA_WIDTH-1:0] d_out,
    output queue_full,
    output queue_empty
);

  // Local memory array
  localparam integer MEM_DEPTH = 1 << ADDR_WIDTH;
  reg [DATA_WIDTH-1:0] mem[0:MEM_DEPTH-1];

  // Pointers with an extra bit for queue_full/queue_empty distinction
  reg [ADDR_WIDTH:0] w_ptr;
  reg [ADDR_WIDTH:0] r_ptr;

  // Queue status logic
  assign queue_empty = (w_ptr == r_ptr);
  assign queue_full  = (w_ptr == {~r_ptr[ADDR_WIDTH], r_ptr[ADDR_WIDTH-1:0]});

  // Write logic
  always @(posedge clk) begin
    if (reset) begin
      w_ptr <= 0;
    end else if (w_en && !queue_full) begin
      mem[w_ptr[ADDR_WIDTH-1:0]] <= d_in;
      w_ptr <= w_ptr + 1;
    end
  end

  // Read logic
  always @(posedge clk) begin
    if (reset) begin
      r_ptr <= 0;
      d_out <= 0;
    end else if (r_en && !queue_empty) begin
      d_out <= mem[r_ptr[ADDR_WIDTH-1:0]];
      r_ptr <= r_ptr + 1;
    end
  end

endmodule
