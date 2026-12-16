# I2C Validation

Hardware validation of the reusable [I2C Master](../../i2c/master/) and [I2C Slave](../../i2c/slave/) Verilog modules through communication between a TinyFPGA BX development board and an ESP32 microcontroller.

Hardware Setup
--------------
Both configurations use the same physical wiring. The TinyFPGA BX and ESP32 use 3.3 V I/O levels, allowing direct connection without logic-level shifters. Because I2C is an open-drain bus, external pull-up resistors (typically **4.7 kΩ** to 3.3 V) are required on both `i2c_scl` and `i2c_sda`.

### Pin Interconnect

| Signal Name   | TinyFPGA BX Pin | ESP32 GPIO Pin | Description                             |
|---------------|-----------------|----------------|-----------------------------------------|
| **`i2c_scl`** | `H1`            | `GPIO 22`      | Serial Clock (4.7 kΩ pull-up to 3.3 V)  |
| **`i2c_sda`** | `J1`            | `GPIO 21`      | Serial Data (4.7 kΩ pull-up to 3.3 V)   |
| **`GND`**     | `GND`           | `GND`          | Common Ground                           |

The ESP32 GPIO assignments correspond to the supplied test sketches.

Validation Tests
----------------

### 1. I2C Master Test (FPGA Master $\leftrightarrow$ ESP32 Slave)

The TinyFPGA BX acts as the I2C master and periodically runs a write-then-read sequence at 7-bit address `0x55`. The ESP32 operates as the I2C slave and echoes back the received bytes.

#### Steps:
1. **Build and upload the FPGA project:**
   From the repository root, run:
   ```bash
   cd i2c/master
   apio build
   apio upload
   ```
2. **Flash the ESP32 sketch:**
   - Open [`ESP32/esp32_i2c_slave.ino`](./ESP32/esp32_i2c_slave.ino) in the Arduino IDE.
   - Select your ESP32 board and COM port.
   - Upload the sketch and open the Serial Monitor at **115200 baud**.
3. **Payloads Exchanged:**
   - **Write Transaction:** FPGA Master writes `16'hAF0F` (2 bytes: `0xAF`, `0x0F`) to address `0x55` every 5 seconds.
   - **Read Transaction:** FPGA Master immediately requests 2 bytes back, and the ESP32 Slave echoes the received bytes (`0xAF`, `0x0F`) using `Wire.slaveWrite()`.
4. **Expected Results:**
   - **ESP32 Serial Monitor:** Prints `Received & queued for echo: 0xAF, 0x0F`.
   - **TinyFPGA BX Onboard LED (Pin B3):** Illuminates for 1 second (1s ON / 4s OFF) when the received payload matches `16'hAF0F`.

### 2. I2C Slave Test (ESP32 Master $\leftrightarrow$ FPGA Slave)

The ESP32 acts as the I2C master and periodically writes a 2-byte word and reads it back. The TinyFPGA BX operates as the I2C slave at 7-bit address `0x55`.

#### Steps:
1. **Build and upload the FPGA project:**
   From the repository root, run:
   ```bash
   cd i2c/slave
   apio build
   apio upload
   ```
2. **Flash the ESP32 sketch:**
   - Open [`ESP32/esp32_i2c_master.ino`](./ESP32/esp32_i2c_master.ino) in the Arduino IDE.
   - Select your ESP32 board and COM port.
   - Upload the sketch and open the Serial Monitor at **115200 baud**.
3. **Payloads Exchanged:**
   - **Write Transaction:** ESP32 Master writes `0xAF0F` (2 bytes: `0xAF`, `0x0F`) to address `0x55` every 6 seconds.
   - **Read Transaction:** After a 5 ms pause, the ESP32 Master initiates a separate read transaction to retrieve the 2-byte payload (`16'hAF0F`) stored by the FPGA Slave.
4. **Expected Results:**
   - **ESP32 Serial Monitor:** Prints `Sent: 0xAF0F | Received: 0xAF0F -> [MATCH]`.
   - **TinyFPGA BX Onboard LED (Pin B3):** Illuminates for 1 second upon each successful write/read transfer.

Test Results
------------

Hardware communication between the TinyFPGA BX and ESP32 was verified with the following configuration:
- **I2C Speed Mode:** Standard Mode (Sm, 100 kHz; 16 MHz reference clock with `SPEED_MODE = 0` on the FPGA master).
- **Addressing:** 7-bit slave address `0x55`.
- **Transfer Size:** 2-byte (16-bit) half-duplex write and read transfers (`0xAF0F`).
- **Data Integrity:** No data mismatches, unexpected NACKs, or bus lockups were observed during testing.

Hardware Demonstrations
-----------------------

### TinyFPGA BX as Master (Paired with ESP32 Slave)
![I2C Master demo](./images/i2c_master_demo.jpeg)

### TinyFPGA BX as Slave (Paired with ESP32 Master)
![I2C Slave demo](./images/i2c_slave_demo.jpeg)
