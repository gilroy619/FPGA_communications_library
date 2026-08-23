// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : Up Down Counter Using Clock Tick Generator
// Module      : top
//
// Description:
// Demonstrates a 4-bit up down counter using a tick generation based
// clock divider module to derive timely ticks from the 16 MHz oscillator.
//
//==============================================================================
module top (
    input            clk_16mhz,
    input            btn_areset_n,  // Inputs
    output reg [3:0] led_count,     // LED breadboard
    output           usb_pullup     // USB pull-up resistor
);
  // Raw button signal from the pin (0 = pressed because of pull-ups).
  wire raw_areset_n;

  // Convert active-low button input to active-high signal.
  wire raw_areset = ~raw_areset_n;

  // High-level debounced logical signal for button (1 = pressed).
  wire sig_areset;

  // 1 second clock ticks obtained from clock divider.
  wire tick_1s;

  // Internal signals for up and down counting using the counter FSM.
  wire up_count_done;
  wire down_count_done;
  wire [3:0] up_count_output;
  wire [3:0] down_count_output;

  // Flags for start count and current counting state.
  reg count_start;
  reg counting_state;  // up = 1'b1, down = 1'b0

  // // Generate a one-tick start pulse for the up counter after reset.
  always @(posedge tick_1s or posedge sig_areset) begin
    if (sig_areset) begin
      count_start <= 1'b1;
    end else begin
      count_start <= 1'b0;
    end
  end

  // Handling counting_state.
  always @(posedge tick_1s or posedge sig_areset) begin
    if (sig_areset) begin
      counting_state <= 1'b1;
    end else begin
      if (up_count_done) begin
        counting_state <= 1'b0;
      end else if (down_count_done) begin
        counting_state <= 1'b1;
      end
    end
  end

  // 2:1 MUX for output.
  always @(*) begin
    if (counting_state == 1'b1) begin
      led_count = up_count_output;
    end else begin
      led_count = down_count_output;
    end
  end

  // Configure btn_areset_n as an input with the internal pull-up resistor enabled.
  SB_IO #(
      .PIN_TYPE(6'b000001),
      .PULLUP  (1'b1)
  ) pin1_io (
      .PACKAGE_PIN(btn_areset_n),
      .D_IN_0(raw_areset_n)
  );

  // Instantiate the debounce module.
  button_debounce #(
      .COUNTER_WIDTH(16),
      .MAX_COUNT    (16'hFFFF)
  ) u_bd_reset (
      .clk(clk_16mhz),
      .btn_in(raw_areset),
      .btn_out(sig_areset)
  );

  // Instantiate tick-based clock divider.
  clk_tick_gen #(
      .TICK_COUNT(16_000_000)
  ) u_tick_gen_1s (
      .clk(clk_16mhz),
      .areset(sig_areset),
      .tick(tick_1s)
  );

  // Instantiate the up-counter.
  counter_fsm #(
      .MAX_COUNT(4'hf),
      .COUNT_WIDTH(4),
      .UP_COUNT(1'b1)
  ) up_counter (
      .clk(tick_1s),
      .areset(sig_areset),
      .count_start(down_count_done | count_start),  // Restart up counter when down counter is 0.
      .count_output(up_count_output),
      .count_done(up_count_done)
  );

  // Instantiate the down-counter.
  counter_fsm #(
      .MAX_COUNT(4'hf),
      .UP_COUNT (1'b0)
  ) down_counter (
      .clk(tick_1s),
      .areset(sig_areset),
      .count_start(up_count_done),
      .count_output(down_count_output),
      .count_done(down_count_done)
  );


  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
