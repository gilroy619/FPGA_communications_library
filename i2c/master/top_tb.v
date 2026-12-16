// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : top_tb.v
// Project     : FPGA Communications Library
// Example     : I2C Master
// Module      : top_tb
//
// Description:
// Testbench for I2C Master write-then-read communication using a behavioral
// I2C slave model. Verifies transaction behavior and waveforms (i2c_scl,
// i2c_sda, onboard_led) in GTKWave.
//
//==============================================================================
`timescale 1ns / 1ps  // unit time / precision
module top_tb ();
  // Inputs
  reg  tb_in_clk;

  // Outputs
  wire tb_onboard_led;
  wire tb_usb_pullup;

  // Bidirectional I2C bus lines with pull-up resistors
  wire tb_i2c_scl;
  wire tb_i2c_sda;

  pullup (tb_i2c_scl);
  pullup (tb_i2c_sda);

  // Simulation duration (ns)
  localparam integer DURATION = 700000;

  // Behavioral I2C slave configuration
  localparam [6:0] SLAVE_ADDRESS = 7'h55;
  localparam integer MAX_DATA_BYTES = 16;

  // Slave receive buffer
  reg     [7:0] data_buffer                [0:MAX_DATA_BYTES-1];
  integer       data_count = 0;

  // Slave receive-side state
  reg     [7:0] rx_shift = 8'h00;
  reg     [3:0] bit_count = 4'd0;
  reg           transaction_active = 1'b0;
  reg           expecting_address = 1'b1;
  reg           ack_active = 1'b0;
  reg           ack_allowed = 1'b0;
  reg           slave_sda_low = 1'b0;
  reg           read_requested = 1'b0;

  // Slave transmit-side state
  reg           slave_transmitting = 1'b0;
  reg     [7:0] tx_shift = 8'h00;
  integer       tx_bit_count = 0;
  integer       read_index = 0;
  reg           waiting_master_ack = 1'b0;
  reg           master_ack_received = 1'b0;

  // Slave open-drain SDA driver
  assign tb_i2c_sda = slave_sda_low ? 1'b0 : 1'bz;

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

  // START condition detection (SDA falling edge while SCL is high)
  always @(negedge tb_i2c_sda) begin
    if (tb_i2c_scl === 1'b1) begin
      transaction_active  = 1'b1;
      expecting_address   = 1'b1;
      bit_count           = 4'd0;
      rx_shift            = 8'h00;
      ack_active          = 1'b0;
      ack_allowed         = 1'b0;
      read_requested      = 1'b0;
      slave_transmitting  = 1'b0;
      slave_sda_low       = 1'b0;
      tx_bit_count        = 0;
      waiting_master_ack  = 1'b0;
      master_ack_received = 1'b0;
      $display("\nI2C START detected");
    end
  end

  // STOP condition detection (SDA rising edge while SCL is high)
  always @(posedge tb_i2c_sda) begin
    if (tb_i2c_scl === 1'b1 && transaction_active) begin
      transaction_active = 1'b0;
      slave_sda_low      = 1'b0;
      slave_transmitting = 1'b0;
      $display("I2C STOP detected");
    end
  end

  // Sample address, write data, or master ACK/NACK on SCL rising edge
  always @(posedge tb_i2c_scl) begin
    if (transaction_active && !slave_transmitting) begin
      if (bit_count < 8 && !ack_active) begin
        rx_shift  = {rx_shift[6:0], tb_i2c_sda};
        bit_count = bit_count + 1'b1;

        if (bit_count == 8) begin
          if (expecting_address) begin
            if (rx_shift[7:1] == SLAVE_ADDRESS) begin
              ack_allowed    = 1'b1;
              read_requested = rx_shift[0];
              $display("Address matched: 0x%02h, R/W=%b", rx_shift[7:1], rx_shift[0]);
              if (read_requested) begin
                $display("Read operation requested");
              end else begin
                $display("Write operation");
                data_count = 0;
              end
            end else begin
              ack_allowed = 1'b0;
              $display("Address mismatch: received 0x%02h", rx_shift[7:1]);
            end
          end else begin
            // Store received data byte
            if (data_count < MAX_DATA_BYTES) begin
              data_buffer[data_count] = rx_shift;
              data_count = data_count + 1;
              ack_allowed = 1'b1;
              $display("Data byte received: 0x%02h", rx_shift);
            end else begin
              ack_allowed = 1'b0;
              $display("Receive buffer full");
            end
          end
        end
      end
    end else if (transaction_active && slave_transmitting) begin
      if (waiting_master_ack) begin
        master_ack_received = (tb_i2c_sda === 1'b0);
        if (master_ack_received) begin
          $display("Master ACK received");
        end else begin
          $display("Master NACK received");
        end
      end else if (tx_bit_count < 8) begin
        tx_bit_count = tx_bit_count + 1;
      end
    end
  end

  // Drive slave ACK/NACK and read-back data bits on SCL falling edge
  always @(negedge tb_i2c_scl) begin
    if (transaction_active) begin
      if (!slave_transmitting && bit_count == 8) begin
        if (!ack_active) begin
          // Drive ACK/NACK on ninth clock
          ack_active    = 1'b1;
          slave_sda_low = ack_allowed;
          if (ack_allowed) begin
            if (expecting_address) begin
              $display("Slave ACK: address");
            end else begin
              $display("Slave ACK: data byte");
            end
          end else begin
            $display("Slave NACK");
          end
        end else begin
          // Release SDA after ACK clock
          slave_sda_low = 1'b0;
          bit_count     = 4'd0;
          rx_shift      = 8'h00;
          ack_active    = 1'b0;

          if (expecting_address) begin
            if (ack_allowed) begin
              expecting_address = 1'b0;
              $display("Address phase complete");

              // Begin slave transmission if this is a read request
              if (read_requested) begin
                if (data_count > 0) begin
                  slave_transmitting = 1'b1;
                  read_index         = 0;
                  tx_bit_count       = 0;
                  tx_shift           = data_buffer[0];
                  slave_sda_low      = ~tx_shift[7];  // Drive MSB
                  $display("Starting slave transmission: 0x%02h", tx_shift);
                end else begin
                  $display("No data available to transmit");
                end
              end
            end else begin
              transaction_active = 1'b0;
              $display("Address rejected");
            end
          end
        end
      end else if (slave_transmitting) begin
        if (!waiting_master_ack) begin
          if (tx_bit_count < 8) begin
            // Shift next bit MSB-first
            slave_sda_low = ~tx_shift[7-tx_bit_count];
          end else begin
            // Release SDA for master ACK/NACK
            slave_sda_low      = 1'b0;
            waiting_master_ack = 1'b1;
          end
        end else begin
          // Continue with next byte if master sent ACK and more data exists
          if (master_ack_received && (read_index + 1) < data_count) begin
            read_index         = read_index + 1;
            tx_shift           = data_buffer[read_index];
            tx_bit_count       = 0;
            waiting_master_ack = 1'b0;
            slave_sda_low      = ~tx_shift[7];  // Drive next byte MSB
            $display("Sending next data byte: 0x%02h", tx_shift);
          end else begin
            slave_sda_low      = 1'b0;
            slave_transmitting = 1'b0;
            waiting_master_ack = 1'b0;
            $display("Slave transmission complete");
          end
        end
      end
    end
  end

  // Initialize DUT inputs
  initial begin
    $display("Testbench started");
    tb_in_clk = 1'b0;
  end

  // Run simulation and generate VCD waveform file
  initial begin
    // Create simulation value change dump output file
    $dumpfile("top_tb.vcd");
    // 0 = Watch all variables here and in all inherited modules (all layers)
    $dumpvars(0, top_tb);

    #(DURATION)  // Wait for duration
    $display(
        "\nFinished"
    );
    $finish;
  end

endmodule
