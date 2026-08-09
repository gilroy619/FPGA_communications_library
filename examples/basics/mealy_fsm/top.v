// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top.v
// Project     : FPGA Communications Library
// Example     : Mealy Finite State Machine
// Module      : top
//
// Description:
// Demonstrates a 4-bit up counter implemented as a Mealy finite state machine
// (FSM) using a parameterized legacy clock divider module and button debounce
// module.
//
// Note 1: This is an extremely simple Mealy example.
//
// Note 2:
// This basic example uses a simple ripple/logic-based clock divider.
// While excellent for learning and driving external peripheral pins,
// routing fabric-generated clocks to internal FPGA registers can introduce
// clock skew and complicate timing closure in larger designs.
//
// For internal logic pacing, please refer to the 'clk_tick_gen' example,
// which demonstrates the industry-standard Clock Enable technique.
//
//==============================================================================
module top (
    input            clk_16mhz,             // Built-in clock
    input            btn_areset_n,          // Active-low button input for asynchronous reset
    input            btn_start_counting_n,  // Active-low button input to start counting
    output reg [3:0] led_count,             // External LEDs to count from 0 to 15
    output reg       led_done,              // On-board LED to signify counting is done
    output           usb_pullup
);

  // Raw button signals from the pin (0 = pressed because of pull-ups).
  wire raw_areset_n;
  wire raw_start_count_n;

  // Convert active-low button inputs to active-high signals.
  wire raw_areset = ~raw_areset_n;
  wire raw_start_count = ~raw_start_count_n;

  // High-level debounced logical signal for buttons (1 = pressed).
  wire sig_areset;
  wire sig_start_count;

  // 1 second clock signal obtained from clock divider.
  wire clk_1s;

  // Counter configuration
  parameter reg [3:0] MAX_LED_COUNT = 4'hf;
  reg [3:0] counter;

  // Mealy FSM state parameters
  parameter reg [1:0] STATE_IDLE = 2'd0, STATE_COUNTING = 2'd1;
  reg [1:0] current_state, next_state;

  // Configure btn_areset_n as an input with the internal pull-up resistor enabled.
  SB_IO #(
      .PIN_TYPE(6'b000001),
      .PULLUP  (1'b1)
  ) pin1_io (
      .PACKAGE_PIN(btn_areset_n),
      .D_IN_0(raw_areset_n)
  );

  // Configure btn_start_counting_n as an input with the internal pull-up resistor enabled.
  SB_IO #(
      .PIN_TYPE(6'b000001),
      .PULLUP  (1'b1)
  ) pin2_io (
      .PACKAGE_PIN(btn_start_counting_n),
      .D_IN_0(raw_start_count_n)
  );

  // Instantiate the clock divider to generate a 1 Hz clock signal.
  clk_divider #(
      .CLOCK_WIDTH(25),
      .CLOCK_COUNT(25'd31999999)  //32,000,000 - 1
  ) io_clk_div (
      .clk(clk_16mhz),
      .areset(sig_areset),
      .clk_out(clk_1s)
  );

  // Instantiate the debounce modules for each button
  button_debounce db_reset (
      .clk(clk_16mhz),
      .btn_in(raw_areset),
      .btn_out(sig_areset)
  );

  button_debounce db_go (
      .clk(clk_16mhz),
      .btn_in(raw_start_count),
      .btn_out(sig_start_count)
  );

  // State transition logic
  always @(*) begin
    case (current_state)
      STATE_IDLE:     next_state = (sig_start_count) ? STATE_COUNTING : STATE_IDLE;
      STATE_COUNTING: next_state = (counter == MAX_LED_COUNT) ? STATE_IDLE : STATE_COUNTING;
      default:        next_state = STATE_IDLE;
    endcase
  end

  // State and output logic
  always @(posedge clk_1s or posedge sig_areset) begin
    if (sig_areset) begin
      led_count <= 4'd0;
      led_done <= 1'b0;
      current_state <= STATE_IDLE;
      counter <= 4'd0;
    end else begin
      current_state <= next_state;
      case (current_state)
        STATE_COUNTING: begin
          counter   <= counter + 1'b1;
          led_count <= counter + 1'b1;
          led_done  <= (counter == MAX_LED_COUNT);
        end
        default: begin
          counter   <= 4'd0;
          led_count <= 4'd0;
          led_done  <= 1'b0;
        end
      endcase
    end
  end

  // Disable the USB pull-up resistor since USB functionality is not used.
  assign usb_pullup = 0;

endmodule
