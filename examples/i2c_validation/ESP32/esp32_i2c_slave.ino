// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : esp32_i2c_slave.ino
// Project     : FPGA Communications Library
// Example     : I2C Validation - ESP32 I2C Slave
// Target      : ESP32
//
// Description:
// Operates an ESP32 microcontroller as an I2C Slave using the Arduino Wire
// library. This sketch is paired with the FPGA I2C Master implementation
// (located in i2c/master/) running on a TinyFPGA BX board.
//
// Operational Flow:
// 1. Registers I2C receive/request callbacks and initializes I2C slave as per
//    configuration (7-bit address 0x55, 100 kHz).
// 2. On Transaction 1 (master write), receives 2 bytes from the FPGA master
//    and preloads them into the ESP32 TX FIFO via Wire.slaveWrite().
// 3. On Transaction 2 (master read), echoes the 2 received bytes back to the
//    FPGA master.
// 4. Prints the received hex bytes to the Serial monitor (115200 baud).
//
// Notes:
// - Both devices operate at 3.3 V logic levels. Ensure common ground is tied.
// - External pull-up resistors (e.g., 4.7 kOhm to 3.3 V) are required on SDA
//   and SCL lines.
// - I2C_SLAVE_ADDR (0x55) must match the target slave address configured on
//   the FPGA master.
//==============================================================================
#include <Wire.h>

// Pin Definitions
#define SDA_PIN 21 // Default ESP32 SDA
#define SCL_PIN 22 // Default ESP32 SCL

// I2C Parameters Configuration
#define I2C_SLAVE_ADDR 0x55 // 7-bit slave address
#define I2C_CLOCK_SPEED_HZ 100000
#define BUFFER_SIZE 2 // 2-byte (16-bit) transfer length

// Receive buffer and status flag shared with I2C callbacks
volatile uint8_t rx_buffer[BUFFER_SIZE] = {0, 0};
volatile bool new_data_available = false;

// Transaction 1: Master writes 2 data bytes to ESP32
void on_receive(int len)
{
  int i = 0;
  while (Wire.available() && i < BUFFER_SIZE)
  {
    rx_buffer[i++] = Wire.read();
  }

  // Flush any extra unexpected bytes
  while (Wire.available())
  {
    Wire.read();
  }

  if (i == BUFFER_SIZE)
  {
    // Preload the ESP32 TX FIFO buffer so it is ready for Transaction 2
    Wire.slaveWrite((uint8_t *)rx_buffer, BUFFER_SIZE);
    new_data_available = true;
  }
}

// Transaction 2: Master requests 2 bytes from ESP32
void on_request()
{
  // Fallback write for compatibility; data is already preloaded via slaveWrite()
  Wire.write((uint8_t *)rx_buffer, BUFFER_SIZE);
}

void setup()
{
  Serial.begin(115200);

  // Register callbacks BEFORE calling Wire.begin()
  Wire.onReceive(on_receive);
  Wire.onRequest(on_request);

  // Initialize I2C in slave mode
  if (!Wire.begin((uint8_t)I2C_SLAVE_ADDR, SDA_PIN, SCL_PIN, I2C_CLOCK_SPEED_HZ))
  {
    Serial.println("Failed to initialize I2C Slave");
    while (1)
      ;
  }

  Serial.println("ESP32 I2C Slave Ready");
}

void loop()
{
  if (new_data_available)
  {
    new_data_available = false;
    Serial.printf("Received & queued for echo: 0x%02X, 0x%02X\n", rx_buffer[0], rx_buffer[1]);
  }
}
