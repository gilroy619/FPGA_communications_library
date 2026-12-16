// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : sync_cdc.v
// Project     : FPGA Communications Library
// Example     : I2C Slave
// Module      : sync_cdc
//
// Description:
// Provides a reusable module that synchronizes asynchronous signals to the
// local clock domain using a 2-stage flip-flop synchronizer.
//
//==============================================================================
module sync_cdc (
    input clk,
    input areset,
    input sig_in,
    output reg sig_out
);
  reg sync_0 = 1'b0;

  always @(posedge clk or posedge areset) begin
    if (areset) begin
      sync_0  <= 1'b0;
      sig_out <= 1'b0;
    end else begin
      sync_0  <= sig_in;
      sig_out <= sync_0;
    end
  end

endmodule
