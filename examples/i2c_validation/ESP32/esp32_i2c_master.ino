// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : esp32_i2c_master.ino
// Project     : FPGA Communications Library
// Example     : I2C Validation - ESP32 I2C Master
// Target      : ESP32
//
// Description:
// Operates an ESP32 microcontroller as an I2C Master. This sketch is
// paired with the FPGA I2C Slave implementation (located in i2c/slave/)
// running on a TinyFPGA BX board.
//
// Operational Flow:
// 1. Initializes I2C master as per configuration (100 kHz, 7-bit addressing).
// 2. Periodically writes a 2-byte word (0xAF0F, MSB-first) to the FPGA slave
//    every 6 seconds (retries after 2 seconds on write error).
// 3. Waits 5 ms, then requests 2 bytes back from the FPGA slave.
// 4. Compares the received word against the transmitted payload (0xAF0F) and
//    prints [MATCH] or [MISMATCH] with hex values to the Serial monitor.
//
// Notes:
// - Both devices operate at 3.3 V logic levels. Ensure common ground is tied.
// - External pull-up resistors (e.g., 4.7 kOhm to 3.3 V) are required on SDA
//   and SCL lines.
// - I2C_SLAVE_ADDR (0x55) must match the 7-bit slave address configured on the
//   FPGA.
//==============================================================================
#include <Wire.h>

// Pin Definitions
#define SDA_PIN 21 // Default ESP32 SDA
#define SCL_PIN 22 // Default ESP32 SCL

// I2C Parameters Configuration
#define I2C_SLAVE_ADDR 0x55 // 7-bit slave address
#define I2C_CLOCK_SPEED_HZ 100000
#define BUFFER_SIZE 2 // 2-byte (16-bit) transfer length

// 16-bit word (16'hAF0F) matching FPGA hardware demo
const uint8_t TX_DATA[BUFFER_SIZE] = {0xAF, 0x0F};

// Receive buffer
uint8_t rx_data[BUFFER_SIZE] = {0, 0};

void setup()
{
  Serial.begin(115200);

  // Initialize I2C in Master mode at 100 kHz
  if (!Wire.begin(SDA_PIN, SCL_PIN, I2C_CLOCK_SPEED_HZ))
  {
    Serial.println("Failed to initialize I2C Master");
    while (1)
      ;
  }

  Serial.println("ESP32 I2C Master Ready");
}

void loop()
{
  // Transaction 1: Master writes 2 bytes to the slave
  Wire.beginTransmission(I2C_SLAVE_ADDR);
  Wire.write(TX_DATA, BUFFER_SIZE);
  uint8_t error = Wire.endTransmission(); // Sends STOP condition

  if (error != 0)
  {
    Serial.printf("I2C Write Error: %d (Slave NACK or bus error)\n", error);
    delay(2000);
    return;
  }

  // Short pause to give the slave time to prepare the TX buffer
  delay(5);

  // Transaction 2: Master requests 2 bytes back from the slave
  uint8_t bytes_received = Wire.requestFrom((uint8_t)I2C_SLAVE_ADDR, (uint8_t)BUFFER_SIZE);

  if (bytes_received == BUFFER_SIZE)
  {
    rx_data[0] = Wire.read();
    rx_data[1] = Wire.read();

    uint16_t sent_word = (TX_DATA[0] << 8) | TX_DATA[1];
    uint16_t received_word = (rx_data[0] << 8) | rx_data[1];

    Serial.printf("Sent: 0x%04X | Received: 0x%04X -> ", sent_word, received_word);
    if (received_word == sent_word)
    {
      Serial.println("[MATCH]");
    }
    else
    {
      Serial.println("[MISMATCH]");
    }
  }
  else
  {
    Serial.printf("I2C Read Error: Expected 2 bytes, got %d\n", bytes_received);
  }

  delay(6000); // Wait 6 seconds before next test cycle
}
