// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : counter_fsm.v
// Project     : FPGA Communications Library
// Example     : Up Down Counter Using Clock Tick Generator
// Module      : counter_fsm
//
// Description:
// Provides a reusable parameterized counter that can up count and down count
// from a max count value by setting the MAX_COUNT and UP_COUNT parameter.
//
// UP_COUNT:
//   1'b1 = count upward
//   1'b0 = count downward
//
//==============================================================================
module counter_fsm #(
    parameter integer MAX_COUNT = 4'hf,
    parameter integer COUNT_WIDTH = 4,
    parameter integer UP_COUNT = 1'b1
) (
    input clk,
    input areset,
    input count_start,
    output reg [3:0] count_output,
    output reg count_done
);

  // FSM state parameters
  localparam STATE_IDLE = 1'b0, STATE_COUNTING = 1'b1;
  reg current_state, next_state;

  // FSM transition logic
  always @(*) begin
    case (current_state)
      STATE_IDLE: next_state = (count_start) ? STATE_COUNTING : STATE_IDLE;
      STATE_COUNTING: begin
        if ((UP_COUNT && count_output == MAX_COUNT) || (!UP_COUNT && count_output == 0))
          next_state = STATE_IDLE;
        else next_state = STATE_COUNTING;
      end
      default: next_state = STATE_IDLE;
    endcase
  end

  // State and output logic
  always @(posedge clk or posedge areset) begin
    if (areset) begin
      current_state <= STATE_IDLE;
      count_output <= UP_COUNT ? 4'd0 : MAX_COUNT;
      count_done <= 1'b0;
    end else begin
      current_state <= next_state;

      case (current_state)
        STATE_IDLE: begin
          count_done   <= 1'b0;
          count_output <= UP_COUNT ? 4'd0 : MAX_COUNT;
        end
        STATE_COUNTING: begin
          if (UP_COUNT && count_output < MAX_COUNT) count_output <= count_output + 1;
          else if (!UP_COUNT && count_output > 0) count_output <= count_output - 1;

          if ((UP_COUNT && count_output == MAX_COUNT) || (!UP_COUNT && count_output == 0))
            count_done <= 1'b1;
          else count_done <= 1'b0;
        end
        default: count_output <= count_output;
      endcase
    end
  end

endmodule
