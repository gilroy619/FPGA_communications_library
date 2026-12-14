// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top_tb.v
// Project     : FPGA Communications Library
// Example     : I2C Slave
// Module      : top_tb
//
// Description:
// Testbench for I2C Slave reception and read-back transmission. Verifies
// transaction behavior and allows observation of waveforms (i2c_scl, i2c_sda,
// onboard_led) in GTKWave.
//
// Simulates an external I2C master performing:
//   1. A 2-byte write (16'hAF0F) to address 7'h55 followed by STOP.
//   2. A 2-byte read from address 7'h55 verifying the echoed payload (16'hAF0F).
//   3. A write to an unmatched address (7'h3C) verifying the slave NACKs.
//   4. A repeated START write (16'hA585) -> read verifying echo without STOP.
//
//==============================================================================
`timescale 1ns / 1ps  // unit time / precision
module top_tb ();
  // Inputs
  reg  tb_in_clk;
  reg  master_scl_low;
  reg  master_sda_low;

  // Outputs
  wire tb_onboard_led;
  wire tb_usb_pullup;

  // Bidirectional I2C bus lines with pull-up resistors
  wire tb_i2c_scl;
  wire tb_i2c_sda;

  pullup (tb_i2c_scl);
  pullup (tb_i2c_sda);

  // Behavioral master open-drain drivers
  assign tb_i2c_scl = master_scl_low ? 1'b0 : 1'bz;
  assign tb_i2c_sda = master_sda_low ? 1'b0 : 1'bz;

  // Target I2C bus timing: 100 kbps Standard Mode (10 us period, 2.5 us quarter)
  localparam integer Q_PERIOD = 2500;

  // Slave address and test payloads
  localparam [6:0] SLAVE_ADDRESS = 7'h55;
  localparam [6:0] WRONG_ADDRESS = 7'h3C;

  // Read-back storage and test error counter
  reg     [7:0] rx_byte_0;
  reg     [7:0] rx_byte_1;
  reg           ack_nack;
  integer       errors = 0;

  // Device Under Test (DUT) instantiation
  top DUT (
      .clk_16mhz  (tb_in_clk),
      .onboard_led(tb_onboard_led),
      .i2c_scl    (tb_i2c_scl),
      .i2c_sda    (tb_i2c_sda),
      .usb_pullup (tb_usb_pullup)
  );

  // Clock Generation: 16 MHz Target Frequency
  // Period = 1 / 16MHz = 62.5ns
  // Toggle half-period = 62.5ns / 2 = 31.25ns
  always begin
    #31.25 tb_in_clk = ~tb_in_clk;
  end

  // Generate I2C START or Repeated START condition
  task i2c_start;
    begin
      master_sda_low = 1'b0;
      #(Q_PERIOD);
      master_scl_low = 1'b0;
      #(Q_PERIOD * 2);
      master_sda_low = 1'b1;  // Pull SDA low while SCL is high
      #(Q_PERIOD * 2);
      master_scl_low = 1'b1;  // Pull SCL low
      #(Q_PERIOD);
    end
  endtask

  // Generate I2C STOP condition
  task i2c_stop;
    begin
      master_sda_low = 1'b1;  // Hold SDA low while SCL is low
      #(Q_PERIOD);
      master_scl_low = 1'b0;  // Release SCL high
      #(Q_PERIOD * 2);
      master_sda_low = 1'b0;  // Release SDA high while SCL is high
      #(Q_PERIOD * 3);  // Bus-free time (t_BUF)
    end
  endtask

  // Write one byte MSB-first and sample slave ACK (0) / NACK (1)
  task i2c_write_byte;
    input [7:0] data_byte;
    output slave_ack;
    integer i;
    begin
      for (i = 7; i >= 0; i = i - 1) begin
        master_sda_low = ~data_byte[i];
        #(Q_PERIOD);
        master_scl_low = 1'b0;
        #(Q_PERIOD * 2);
        master_scl_low = 1'b1;
        #(Q_PERIOD);
      end

      // Release SDA and clock 9th bit to sample slave ACK/NACK
      master_sda_low = 1'b0;
      #(Q_PERIOD);
      master_scl_low = 1'b0;
      #(Q_PERIOD);
      slave_ack = tb_i2c_sda;
      #(Q_PERIOD);
      master_scl_low = 1'b1;
      #(Q_PERIOD);
    end
  endtask

  // Read one byte MSB-first and drive master ACK (send_ack=0) or NACK (send_ack=1)
  task i2c_read_byte;
    input send_nack;
    output [7:0] data_byte;
    integer i;
    begin
      master_sda_low = 1'b0;  // Release SDA for slave transmission
      data_byte      = 8'h00;

      for (i = 7; i >= 0; i = i - 1) begin
        #(Q_PERIOD);
        master_scl_low = 1'b0;
        #(Q_PERIOD);
        data_byte[i] = tb_i2c_sda;
        #(Q_PERIOD);
        master_scl_low = 1'b1;
        #(Q_PERIOD);
      end

      // Drive Master ACK (0) or NACK (1) on 9th clock
      master_sda_low = ~send_nack;
      #(Q_PERIOD);
      master_scl_low = 1'b0;
      #(Q_PERIOD * 2);
      master_scl_low = 1'b1;
      #(Q_PERIOD);
      master_sda_low = 1'b0;
    end
  endtask

  // Run simulation, conduct tests, and generate VCD waveform file
  initial begin
    $dumpfile("top_tb.vcd");
    $dumpvars(0, top_tb);

    tb_in_clk      = 1'b0;
    master_scl_low = 1'b0;
    master_sda_low = 1'b0;

    $display("Testbench started");
    #2000;

    // Test 1: Write 2 bytes (16'hAF0F) to slave
    $display("\nTest 1: Master writes 0xAF0F to slave 0x%02h", SLAVE_ADDRESS);
    i2c_start();
    i2c_write_byte({SLAVE_ADDRESS, 1'b0}, ack_nack);
    if (ack_nack !== 1'b0) begin
      $display("FAIL: Expected ACK on write address");
      errors = errors + 1;
    end
    i2c_write_byte(8'hAF, ack_nack);
    if (ack_nack !== 1'b0) begin
      $display("FAIL: Expected ACK on byte 0 (0xAF)");
      errors = errors + 1;
    end
    i2c_write_byte(8'h0F, ack_nack);
    if (ack_nack !== 1'b0) begin
      $display("FAIL: Expected ACK on byte 1 (0x0F)");
      errors = errors + 1;
    end
    i2c_stop();

    // Test 2: Read 2 bytes back from slave
    $display("\nTest 2: Master reads 2 bytes back from slave 0x%02h", SLAVE_ADDRESS);
    i2c_start();
    i2c_write_byte({SLAVE_ADDRESS, 1'b1}, ack_nack);
    if (ack_nack !== 1'b0) begin
      $display("FAIL: Expected ACK on read address");
      errors = errors + 1;
    end
    i2c_read_byte(1'b0, rx_byte_0);  // Master ACK
    i2c_read_byte(1'b1, rx_byte_1);  // Master NACK on final byte
    i2c_stop();

    if ({rx_byte_0, rx_byte_1} === 16'hAF0F) begin
      $display("PASS: Read-back matched 0x%02h%02h", rx_byte_0, rx_byte_1);
    end else begin
      $display("FAIL: Expected 0xAF0F, received 0x%02h%02h", rx_byte_0, rx_byte_1);
      errors = errors + 1;
    end

    // Test 3: Wrong slave address (expect NACK)
    $display("\nTest 3: Master addresses wrong slave 0x%02h", WRONG_ADDRESS);
    i2c_start();
    i2c_write_byte({WRONG_ADDRESS, 1'b0}, ack_nack);
    i2c_stop();
    if (ack_nack === 1'b1) begin
      $display("PASS: Slave NACKed unmatched address");
    end else begin
      $display("FAIL: Expected NACK on wrong address");
      errors = errors + 1;
    end

    // Test 4: Repeated START write (16'hA585) -> read without intervening STOP
    $display("\nTest 4: Repeated START write 0xA585 -> read back");
    i2c_start();
    i2c_write_byte({SLAVE_ADDRESS, 1'b0}, ack_nack);
    i2c_write_byte(8'hA5, ack_nack);
    i2c_write_byte(8'h85, ack_nack);
    i2c_start();  // Repeated START
    i2c_write_byte({SLAVE_ADDRESS, 1'b1}, ack_nack);
    i2c_read_byte(1'b0, rx_byte_0);  // Master ACK
    i2c_read_byte(1'b1, rx_byte_1);  // Master NACK on final byte
    i2c_stop();

    if ({rx_byte_0, rx_byte_1} === 16'hA585) begin
      $display("PASS: Repeated START read-back matched 0x%02h%02h", rx_byte_0, rx_byte_1);
    end else begin
      $display("FAIL: Expected 0xA585, received 0x%02h%02h", rx_byte_0, rx_byte_1);
      errors = errors + 1;
    end

    #5000;
    if (errors == 0) begin
      $display("\nAll I2C Slave tests passed! (onboard_led=%b)", tb_onboard_led);
    end else begin
      $display("\nI2C Slave tests failed with %0d error(s)!", errors);
    end
    $display("Finished");
    $finish;
  end

endmodule
