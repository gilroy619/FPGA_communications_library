# SPI Validation

Hardware validation of the reusable [SPI Master](../../spi/master/) and [SPI Slave](../../spi/slave/) Verilog modules between a TinyFPGA BX development board and an ESP32 microcontroller.

Hardware Setup
--------------
Both configurations use the same physical wiring. The TinyFPGA BX and ESP32 use 3.3 V I/O levels, allowing direct connection without logic-level shifters.

### Pin Interconnect

| Signal Name    | TinyFPGA BX Pin | ESP32 GPIO Pin          | Description            |
|----------------|-----------------|-------------------------|------------------------|
| **`spi_cs`**   | `G2`            | `GPIO 15`               | Active-low Chip Select |
| **`sclk`**     | `H1`            | `GPIO 14`               | Serial Clock           |
| **`spi_mosi`** | `J1`            | `GPIO 13`               | Master Out, Slave In   |
| **`spi_miso`** | `H2`            | `GPIO 12`               | Master In, Slave Out   |
| **`GND`**      | `GND`           | `GND`                   | Common Ground          |

The ESP32 GPIO assignments correspond to the supplied test sketches.

Validation Tests
----------------

### 1. SPI Master Test (FPGA Master $\leftrightarrow$ ESP32 Slave)

The TinyFPGA BX acts as the SPI master and initiates full-duplex transfers periodically. The ESP32 operates as the SPI slave.

#### Steps:
1. **Build and upload the FPGA project:**
   From the repository root, run:
   ```bash
   cd spi/master
   apio build
   apio upload
   ```
2. **Flash the ESP32 sketch:**
   - Open [`ESP32/esp32_spi_slave.ino`](./ESP32/esp32_spi_slave.ino) in the Arduino IDE.
   - Select your ESP32 board and COM port.
   - Upload the sketch and open the Serial Monitor at **115200 baud**.
3. **Payloads Exchanged:**
   - FPGA Master transmits: `16'hAF0F` (2 bytes: `0xAF`, `0x0F`) every 5 seconds.
   - ESP32 Slave transmits: `0xAF0F` (pre-loaded into DMA TX buffer).
4. **Expected Results:**
   - **ESP32 Serial Monitor:** Prints `Received from FPGA: 0xAF0F [MATCH]`.
   - **TinyFPGA BX Onboard LED (Pin B3):** Illuminates when the received loopback data matches `16'hAF0F`.

### 2. SPI Slave Test (ESP32 Master $\leftrightarrow$ FPGA Slave)

The ESP32 acts as the SPI master and initiates transfers periodically. The TinyFPGA BX operates as the SPI slave.

#### Steps:
1. **Build and upload the FPGA project:**
   From the repository root, run:
   ```bash
   cd spi/slave
   apio build
   apio upload
   ```
2. **Flash the ESP32 sketch:**
   - Open [`ESP32/esp32_spi_master.ino`](./ESP32/esp32_spi_master.ino) in the Arduino IDE.
   - Select your ESP32 board and COM port.
   - Upload the sketch and open the Serial Monitor at **115200 baud**.
3. **Payloads Exchanged:**
   - ESP32 Master transmits: `0xAF0F` (2 bytes: `0xAF`, `0x0F`) every 4 seconds.
   - FPGA Slave transmits: `16'hAF0F` on MISO.
4. **Expected Results:**
   - **ESP32 Serial Monitor:** Prints `Transmitted: 0xAF0F | Received from FPGA: 0xAF0F [MATCH]`.
   - **TinyFPGA BX Onboard LED (Pin B3):** Illuminates when the received payload on MOSI matches `16'hAF0F`.

Test Results
------------

Hardware communication between the TinyFPGA BX and ESP32 was verified with the following configuration:
- **SPI Modes:** Modes 0, 1, 2, and 3 were verified successfully across master and slave configurations.
- **Clock Frequency:** Tested at 1 MHz SCLK (16 MHz reference clock with `TICK_COUNT = 16`).
- **Transfer Size:** 2-byte (16-bit) full-duplex transfers (`0xAF0F`).
- **Data Integrity:** No bit errors or frame slips were observed during testing.

Hardware Demonstrations
-----------------------

### TinyFPGA BX as Master (Paired with ESP32 Slave)
![SPI Master demo](./images/spi_master_demo.jpeg)

### TinyFPGA BX as Slave (Paired with ESP32 Master)
![SPI Slave demo](./images/spi_slave_demo.jpeg)