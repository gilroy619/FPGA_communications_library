// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gilroy P. Pereira
//==============================================================================
// File        : esp32_spi_master.ino
// Project     : FPGA Communications Library
// Example     : SPI Validation - ESP32 SPI Master
// Target      : ESP32
//
// Description:
// Operates an ESP32 microcontroller as an SPI Master. This sketch is
// paired with the FPGA SPI Slave implementation (located in spi/slave/)
// running on a TinyFPGA BX board.
//
// Operational Flow:
// 1. Initializes SPI master as per configuration.
// 2. Periodically transmits a 2-byte word (0xAF0F, MSB-first) every 4 seconds.
// 3. Receives the simultaneous 2-byte response from the FPGA slave on MISO.
// 4. Compares the received word against the expected payload (0xAF0F) and
//    prints [MATCH] or [MISMATCH] with hex values to the Serial monitor.
//
// Notes:
// - Both devices operate at 3.3 V logic levels. Ensure common ground is tied.
// - The SPI mode (0, 1, 2, or 3) must match the SPI_MODE parameter on the FPGA.
//==============================================================================
#include "driver/spi_master.h"
#include <string.h>

// Pin Definitions
#define HSPI_MISO 12
#define HSPI_MOSI 13
#define HSPI_SCLK 14
#define HSPI_CS 15

// SPI Parameters Configuration
#define BUFFER_SIZE 2 // 2-byte (16-bit) transfer length
#define SPI_CLOCK_SPEED_HZ 1000000
#define SPI_MODE 0

// DMA buffers
uint8_t *rx_buffer = NULL;
uint8_t *tx_buffer = NULL;

// 16-bit word (16'hAF0F) matching FPGA hardware demo
const uint16_t TEST_PAYLOAD = 0xAF0F;

// SPI Master handle
spi_device_handle_t spi_handle;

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

  spi_device_interface_config_t dev_config = {
      .mode = SPI_MODE,
      .clock_speed_hz = SPI_CLOCK_SPEED_HZ,
      .spics_io_num = HSPI_CS,
      .queue_size = 1,
      .pre_cb = NULL,
      .post_cb = NULL};

  // Enable pull-ups on SPI input line
  gpio_set_pull_mode((gpio_num_t)HSPI_MISO, GPIO_PULLUP_ONLY);

  esp_err_t ret = spi_bus_initialize(HSPI_HOST, &bus_config, SPI_DMA_CH_AUTO);
  if (ret != ESP_OK)
  {
    Serial.println("SPI Bus Init Failed!");
    while (1)
      ;
  }

  ret = spi_bus_add_device(HSPI_HOST, &dev_config, &spi_handle);
  if (ret != ESP_OK)
  {
    Serial.println("SPI Master Device Add Failed!");
    while (1)
      ;
  }

  Serial.println("ESP32 SPI Master Ready. Sending data...");
}

void loop()
{
  // Pre-load the transmit buffer
  tx_buffer[0] = (uint8_t)((TEST_PAYLOAD >> 8) & 0xFF);
  tx_buffer[1] = (uint8_t)(TEST_PAYLOAD & 0xFF);

  // Clear RX buffer for fresh reading
  memset(rx_buffer, 0, BUFFER_SIZE);

  spi_transaction_t t;
  memset(&t, 0, sizeof(t));
  t.length = BUFFER_SIZE * 8;
  t.tx_buffer = tx_buffer;
  t.rx_buffer = rx_buffer;

  esp_err_t ret = spi_device_transmit(spi_handle, &t);

  if (ret == ESP_OK)
  {
    uint16_t received_word = (rx_buffer[0] << 8) | rx_buffer[1];

    Serial.printf("Received from FPGA: 0x%04X ", received_word);
    if (received_word == TEST_PAYLOAD)
    {
      Serial.println("[MATCH]");
    }
    else
    {
      Serial.println("[MISMATCH]");
    }
  }

  delay(4000);
}