// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : i2c_tick_gen.v
// Project     : FPGA Communications Library
// Example     : I2C Master
// Module      : i2c_tick_gen
//
// Description:
// Parameterized I2C timing strobe generator using serial_phase_tick_gen.
// Produces four quarter-period synchronous strobes corresponding to the
// selected I2C bus speed mode.
//
// Speed Modes Reference (SET_SPEED_MODE):
//   Mode | Value | Target Bus Speed
//     Sm |   0   | 100 kbps (Standard Mode)
//     Fm |   1   | 400 kbps (Fast Mode)
//    Fm+ |   2   |   1 Mbps (Fast Mode Plus)
//
//==============================================================================
module i2c_tick_gen #(
    parameter integer CLK_FREQ_HZ = 16_000_000,  // System clock frequency in Hz
    parameter integer SET_SPEED_MODE = 0  // 0: Sm, 1: Fm, 2: Fm+
) (
    input clk,
    input areset,
    output [3:0] tick_phase
);

  // Select appropriate frequency as per desired speed
  localparam integer TARGET_BUS_HZ = (SET_SPEED_MODE == 0) ? 100_000 :
                                     (SET_SPEED_MODE == 1) ? 400_000 :
                                     (SET_SPEED_MODE == 2) ? 1_000_000 :
                                     100_000;

  // Raw system clock cycles per I2C SCL period
  localparam integer RAW_DIV = CLK_FREQ_HZ / TARGET_BUS_HZ;

  // Round up to a multiple of 4 for evenly spaced quarter-phase strobes
  localparam integer CLK_DIV = ((RAW_DIV + 3) / 4) * 4;

  // Instantiate the generic 4-phase tick generator
  serial_phase_tick_gen #(
      .CLK_DIV(CLK_DIV)
  ) u_serial_phase_tick_gen (
      .clk(clk),
      .areset(areset),
      .tick_phase(tick_phase),
      .pos_tick(),
      .neg_tick()
  );

endmodule
