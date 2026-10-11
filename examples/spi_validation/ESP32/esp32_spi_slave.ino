// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : esp32_spi_slave.ino
// Project     : FPGA Communications Library
// Example     : SPI Validation - ESP32 SPI Slave
// Target      : ESP32 (ESP-IDF SPI Slave Driver with DMA)
//
// Description:
// Operates an ESP32 microcontroller as an SPI Slave using the native ESP-IDF
// SPI slave driver with DMA. This sketch is paired with the FPGA SPI Master
// implementation (located in spi/master/) running on a TinyFPGA BX board.
//
// Operational Flow:
// 1. Initializes SPI slave as per configuration.
// 2. Pre-loads the transmit buffer with a 16-bit response (0xAF0F, MSB-first).
// 3. Waits until the FPGA master asserts CS and drives SCLK.
// 4. Compares the received word against the expected payload (0xAF0F) and prints
//    MATCH / MISMATCH along with hex values to the Serial monitor (115200 baud).
//
// Notes:
// - Both devices operate at 3.3 V logic levels. Ensure common ground is tied.
// - The SPI mode (0, 1, 2, or 3) must match the SPI_MODE parameter on the FPGA.
//==============================================================================
#include "driver/spi_slave.h"
#include <string.h>

// Pin definitions
#define HSPI_MISO 12
#define HSPI_MOSI 13
#define HSPI_SCLK 14
#define HSPI_CS 15

// SPI Parameters Configuration
#define BUFFER_SIZE 2 // 2-byte (16-bit) transfer length
#define SPI_MODE 0

// DMA buffers
uint8_t *rx_buffer = NULL;
uint8_t *tx_buffer = NULL;

// Test payloads: FPGA transmits 16'hAF0F; ESP32 responds with 16'hAF0F
const uint16_t TX_RESPONSE_PAYLOAD = 0xAF0F;
const uint16_t EXPECTED_RX_PAYLOAD = 0xAF0F;

void setup()
{
  Serial.begin(115200);

  tx_buffer = (uint8_t *)heap_caps_malloc(BUFFER_SIZE, MALLOC_CAP_DMA);
  rx_buffer = (uint8_t *)heap_caps_malloc(BUFFER_SIZE, MALLOC_CAP_DMA);

  if (tx_buffer == NULL || rx_buffer == NULL)
  {
    Serial.println("Failed to allocate DMA memory!");
    while (1)
      ;
  }

  spi_bus_config_t bus_config = {
      .mosi_io_num = HSPI_MOSI,
      .miso_io_num = HSPI_MISO,
      .sclk_io_num = HSPI_SCLK,
      .quadwp_io_num = -1,
      .quadhd_io_num = -1,
      .max_transfer_sz = BUFFER_SIZE};

  spi_slave_interface_config_t slv_config = {
      .spics_io_num = HSPI_CS,
      .flags = 0,
      .queue_size = 1,
      .mode = SPI_MODE,
      .post_setup_cb = NULL,
      .post_trans_cb = NULL};

  // Enable pull-ups on SPI input lines
  gpio_set_pull_mode((gpio_num_t)HSPI_MOSI, GPIO_PULLUP_ONLY);
  gpio_set_pull_mode((gpio_num_t)HSPI_SCLK, GPIO_PULLUP_ONLY);
  gpio_set_pull_mode((gpio_num_t)HSPI_CS, GPIO_PULLUP_ONLY);

  esp_err_t ret = spi_slave_initialize(HSPI_HOST, &bus_config, &slv_config, SPI_DMA_CH_AUTO);
  if (ret != ESP_OK)
  {
    Serial.println("SPI Slave Init Failed!");
    while (1)
      ;
  }

  Serial.println("ESP32 SPI Slave Ready. Waiting for FPGA...");
}

void loop()
{
  // Pre-load the transmit buffer so the FPGA gets its own data back
  tx_buffer[0] = (uint8_t)((TX_RESPONSE_PAYLOAD >> 8) & 0xFF);
  tx_buffer[1] = (uint8_t)(TX_RESPONSE_PAYLOAD & 0xFF);

  // Clear RX buffer for fresh reading
  memset(rx_buffer, 0, BUFFER_SIZE);

  spi_slave_transaction_t t;
  memset(&t, 0, sizeof(t));
  t.length = BUFFER_SIZE * 8;
  t.tx_buffer = tx_buffer;
  t.rx_buffer = rx_buffer;

  esp_err_t ret = spi_slave_transmit(HSPI_HOST, &t, portMAX_DELAY);

  if (ret == ESP_OK)
  {
    uint16_t received_word = (rx_buffer[0] << 8) | rx_buffer[1];

    Serial.printf("Received from FPGA: 0x%04X ", received_word);
    if (received_word == EXPECTED_RX_PAYLOAD)
    {
      Serial.println("[MATCH]");
    }
    else
    {
      Serial.println("[MISMATCH]");
    }
  }
}